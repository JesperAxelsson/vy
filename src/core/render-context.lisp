(in-package #:vy.render-context)

(defvar *render-context* nil)

(defclass render-context ()
  ((capacity          :initform 256 :accessor context-capacity)
   (count             :initform   0 :accessor context-count)
   (next-logical-id   :initform   0 :accessor context-next-logical-id)
   (dirty-z-p         :initform nil :accessor context-dirty-z-p)
   (logical-free-list :initform nil :accessor context-logical-free-list)
     
   ;; Hot arrays
   (xs       :type (simple-array single-float (*)) :accessor xs)
   (ys       :type (simple-array single-float (*)) :accessor ys)
   (ws       :type (simple-array single-float (*)) :accessor ws)
   (hs       :type (simple-array single-float (*)) :accessor hs)
   ;; Colors packed as 32-bit integers (A-R-G-B)
   (colors   :type (simple-array (unsigned-byte 32) (*)) :accessor colors)
   
   (draw-list           :type (simple-array non-negative-fixnum (*)) :accessor draw-list)
   (z-levels            :type (simple-array fixnum (*))              :accessor z-levels)

   (logical-to-physical :type (simple-array non-negative-fixnum (*)) :accessor logical-to-physical)
   (physical-to-logical :type (simple-array non-negative-fixnum (*)) :accessor physical-to-logical)
   
   ;; Graph of primitives
   ;; (first-ids :type (simple-array non-negative-fixnum (*)) :accessor first-ids)
   ;; (next-ids  :type (simple-array non-negative-fixnum (*)) :accessor next-ids)
   ))

(defmethod initialize-instance :after ((ctx render-context) &key)
  ;; (format t "~&Init render context~&")
  (let ((cap (context-capacity ctx)))
    (setf (xs ctx)     (make-array cap :element-type 'single-float       :initial-element 0.0))
    (setf (ys ctx)     (make-array cap :element-type 'single-float       :initial-element 0.0))
    (setf (ws ctx)     (make-array cap :element-type 'single-float       :initial-element 0.0))
    (setf (hs ctx)     (make-array cap :element-type 'single-float       :initial-element 0.0))
    (setf (colors ctx) (make-array cap :element-type '(unsigned-byte 32) :initial-element 0))
    
    (setf (draw-list ctx)           (make-array cap :element-type 'non-negative-fixnum :initial-element 0))
    (setf (z-levels  ctx)           (make-array cap :element-type 'fixnum              :initial-element 0))

    (setf (logical-to-physical ctx) (make-array cap :element-type 'non-negative-fixnum :initial-element 0))
    (setf (physical-to-logical ctx) (make-array cap :element-type 'non-negative-fixnum :initial-element 0))
    
    ;; (setf (first-ids ctx) (make-array cap :element-type 'non-negative-fixnum :initial-element 0))
    ;; (setf (next-ids  ctx) (make-array cap :element-type 'non-negative-fixnum :initial-element 0))
    ))


(defun ensure-capacity (&optional (ctx *render-context*))
  ;; (format t "Count: ~A Capacity: ~A ~%" (context-count ctx) (context-capacity ctx))

  (when (or (= (context-count ctx) (context-capacity ctx))
            (>= (context-next-logical-id ctx) (context-capacity ctx)))
    (let* ((old-cap (context-capacity ctx))
           (new-cap (* old-cap 2))
            
           (new-xs (make-array new-cap :element-type 'single-float :initial-element 0.0))
           (new-ys (make-array new-cap :element-type 'single-float :initial-element 0.0))
           (new-ws (make-array new-cap :element-type 'single-float :initial-element 0.0))
           (new-hs (make-array new-cap :element-type 'single-float :initial-element 0.0))
           (new-colors (make-array new-cap :element-type '(unsigned-byte 32) :initial-element 0))
         
           (new-draw-list           (make-array new-cap :element-type 'non-negative-fixnum :initial-element 0))
           (new-z-levels            (make-array new-cap :element-type 'fixnum              :initial-element 0))

           (new-logical-to-physical (make-array new-cap :element-type 'non-negative-fixnum :initial-element 0))
           (new-physical-to-logical (make-array new-cap :element-type 'non-negative-fixnum :initial-element 0))
           
           ;; (new-first-ids (make-array new-cap :element-type 'non-negative-fixnum :initial-element 0))
           ;; (new-next-ids  (make-array new-cap :element-type 'non-negative-fixnum :initial-element 0))
           )
  
      ;; (log:info "Resizing SoA Render Context from ~A to ~A" old-cap new-cap)

      (replace new-xs     (xs ctx))
      (replace new-ys     (ys ctx))
      (replace new-ws     (ws ctx))
      (replace new-hs     (hs ctx))
      (replace new-colors (colors ctx))
    
      (replace new-draw-list           (draw-list ctx))
      (replace new-z-levels            (z-levels  ctx))

      (replace new-logical-to-physical (logical-to-physical ctx))
      (replace new-physical-to-logical (physical-to-logical ctx))

      ;; (replace new-first-ids           (first-ids ctx))
      ;; (replace new-next-ids            (next-ids  ctx))

      (setf (context-capacity ctx) new-cap)

      (setf (xs ctx) new-xs
            (ys ctx) new-ys
            (ws ctx) new-ws
            (hs ctx) new-hs
            (colors ctx) new-colors
          
            (draw-list ctx) new-draw-list
            (z-levels ctx)  new-z-levels

            (logical-to-physical ctx) new-logical-to-physical
            (physical-to-logical ctx) new-physical-to-logical

            ;; (first-ids ctx) new-first-ids
            ;; (next-ids  ctx) new-next-ids
            ))))

(defun allocate-primitive (&optional (ctx *render-context*))
  (ensure-capacity ctx)
  (with-slots (next-logical-id count logical-to-physical physical-to-logical draw-list dirty-z-p logical-free-list) 
      ctx
    (let ((id (if (null logical-free-list)
                  (prog1 next-logical-id (incf next-logical-id)) ;; Increment and return
                  (pop logical-free-list))))

      ;; TODO: If we allocate and destroy a lot of id's the next-logical-id 
      ;;       index might outgrow our allocated array.
      (setf (aref logical-to-physical id) count)
      (setf (aref physical-to-logical count) id)

      (setf (aref draw-list count) count)
      (setf dirty-z-p t)
      
      (incf count)

      id)))


(defun deallocate-primitive (id &optional (ctx *render-context*))
  (with-slots (xs ys ws hs colors 
                  count logical-to-physical physical-to-logical dirty-z-p logical-free-list
                  first-ids next-ids
                  z-levels)
      ctx
    
    (let* ((survivor-p-id  (1- count))
           (survivor-l-id  (aref physical-to-logical survivor-p-id))
           (victim-l-id    id)
           (victim-p-id    (aref logical-to-physical id))
           )
      ;; Add to free-list
      (push victim-l-id logical-free-list)
      
      ;; Copy old values to new place in list
      (setf (aref xs victim-p-id) (aref xs survivor-p-id))
      (setf (aref ys victim-p-id) (aref ys survivor-p-id))
      (setf (aref ws victim-p-id) (aref ws survivor-p-id))
      (setf (aref hs victim-p-id) (aref hs survivor-p-id))
      (setf (aref colors victim-p-id) (aref colors survivor-p-id))

      ;; Swap place in arrays
      (setf (aref logical-to-physical survivor-l-id) victim-p-id)
      (setf (aref physical-to-logical victim-p-id) survivor-l-id)
      (setf (aref z-levels victim-p-id) (aref z-levels survivor-p-id))
      
      ;; (setf (aref first-ids victim-p-id) (aref first-ids survivor-p-id))
      ;; (setf (aref next-ids victim-p-id)  (aref next-ids survivor-p-id))

      ;; Decrement count
      (decf count)
      
      (setf dirty-z-p t)
      )))

(defun sort-draw-list (&optional (ctx *render-context*))
  (with-slots (xs ys ws hs colors 
                  draw-list count dirty-z-p z-levels)
      ctx
    (when dirty-z-p
      (let ((window (make-array count :displaced-to draw-list :element-type 'non-negative-fixnum)))
        (stable-sort window (lambda (a b) (< (aref z-levels a)
                                             (aref z-levels b))))
     
        (setf dirty-z-p nil)))))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun %create-sym-name (format &rest symbols)
    (let ((names (mapcar #'string symbols)))
      (intern (apply #'format nil (string-upcase format) names)))))

(defmacro define-soa (name &key scalars arrays) 
  (let* ((struct-constructor (%create-sym-name "make-~A" name))

         (create-fn     (%create-sym-name "create-~A" name))
         (swap-fn       (%create-sym-name "swap-~A" name))
         (ensure-cap-fn (%create-sym-name "~A-ensure-capacity" name))

         (count-accessor    (%create-sym-name "~A-count" name))
         (capacity-accessor (%create-sym-name "~A-count" name))
         )
         
    `(progn 
       ;; Define struct
       (defstruct ,name 
         (capacity 0 :type non-negative-fixnum)
         (count    0 :type non-negative-fixnum)
         ,@(loop for (s-name s-type s-init) in scalars
                 collect `(,s-name ,s-init :type ,s-type))
         ,@(loop for (a-name a-type) in arrays
                 collect `(,a-name nil :type (simple-array ,a-type (*)))))

       ;; Create function
       (defun ,create-fn (&optional (capacity 256)
                                    ,@(loop for (s-name s-type s-init) in scalars 
                                            collect (list s-name s-init)))
         (,struct-constructor  
          :capacity capacity
          :count    0 
          ;; Init scalars with keys and defaults
          ,@(loop for (s-name s-type s-init) in scalars
                  append (list (make-keyword s-name) 
                               s-name))
          ;; Allocate arrays
          ,@(loop for (a-name a-type a-init) in arrays
                  append (list (make-keyword a-name) 
                               `(make-array capacity :element-type ',a-type :initial-element ,a-init)))))

       ;; Resize
       (defun ,ensure-cap-fn (ctx)
         (let ((cap (,capacity-accessor ctx)))
           (when (>= (,count-accessor ctx) cap)
             (let* ((old-cap (if (<= cap 0) 16 cap))
                    (new-cap (* old-cap 2))
                    ,@(loop for (a-name a-type a-init) in arrays
                            collect (list (%create-sym-name "new-~A" a-name) 
                                          `(make-array new-cap :element-type ',a-type :initial-element ,a-init))))

               ;; Old to new arrays
               ;; (replace )
               ,@(loop for (a-name a-type a-init) in arrays
                       collect `(replace ,(%create-sym-name "new-~A" a-name)
                                         (,a-name ctx)))
             
               ;; Update with new capacity
               (setf (,capacity-accessor ctx) new-cap)

               ;; Update pointers
               (setf 
                ,@(loop for (a-name a-type a-init) in arrays
                        append `((,a-name ctx) ,(%create-sym-name "new-~A" a-name)))
                )
             
               ))))
       
       ;; Swap-fn
       (defun ,swap-fn (ctx index)
         (let ((last-idx (1- (,count-accessor ctx))))
           ,@(loop for (a-name a-type a-init) in arrays
                   for accessor = (%create-sym-name "~A-~A" name a-name)
                   collect `(setf (aref (,accessor ctx) index)
                                  (aref (,accessor ctx) last-idx)))
           (decf (,count-accessor ctx))
           ))
       )))

(define-soa widget-context 
  :scalars ((banana   fixnum 0)
            (free-list list nil))
  :arrays  ((xs       single-float 0.0)
            (colors   (unsigned-byte 32) 0)))


(defmacro %define-primitive-property (prop source) 
  (let ((get-name (%create-sym-name "primitive-~A" prop))
        (new-name (gensym "NEW-")))
    `(progn
       (defun ,get-name (logical-id &optional (ctx *render-context*))
         (aref (,source ctx) 
               (aref (logical-to-physical ctx) logical-id)))
  
       (defun (setf ,get-name) (,new-name logical-id &optional (ctx *render-context*))
         (setf (aref (,source ctx)
                     (aref (logical-to-physical ctx) logical-id))
               ,new-name)
         ,new-name))))

  
(%define-primitive-property x xs)
(%define-primitive-property y ys)
(%define-primitive-property w ws)
(%define-primitive-property h hs)
(%define-primitive-property color colors)
(%define-primitive-property z z-levels)


(declaim (inline pack-color))
(defun pack-color (r g b a)
  "Packs 4 8-bit color channles into a single 32-bit unsigned integer."
  (declare (type (unsigned-byte 8) r g b a)
           (optimize (speed 3) (safety 0)))
  (logior (ash r 24)
          (ash g 16)
          (ash b  8)
          a))


(defun add-primitive (x y w h &optional (color nil) (ctx *render-context*))
  (let ((*render-context* ctx)
        (id (allocate-primitive)))
    
    (setf (primitive-x id) x)
    (setf (primitive-y id) y)
    (setf (primitive-h id) h)
    (setf (primitive-w id) w)

    (if color
        (setf (primitive-color id) color)
        (setf (primitive-color id) (pack-color 255 255 255 255)))
    id)
  )


(defun clear-all-primitives (&optional (ctx *render-context*))
  (setf (context-count ctx) 0)
  (setf (context-next-logical-id ctx) 0))

(defun test-primitive (count width height)
  (clear-all-primitives)
  (let ((sx (/ width  (+ count count)))
        (sy (/ height (+ count count)))
        )
    (loop for y from 0 to count
          do (loop for i from 0 to count
                   do (add-primitive (float (* i sx)) 
                                     (float (* y sy)) 
                                     (float (/ sx 2)) 
                                     (float (/ sy 2))
                                     (pack-color 255 0 0 255))))))


(defun pick-primitive (mx my &optional (ctx *render-context*))
  "Pick first primitive at pos (mx, my) in Z order."
  (with-slots (xs ys hs ws count
                  z-levels draw-list physical-to-logical)
      ctx
    (loop for i from (1- count) downto 0
          for ix = (aref draw-list i)
          for x  = (aref xs ix)
          for y  = (aref ys ix)
          for w  = (aref ws ix)
          for h  = (aref hs ix)

          do (when (and (<= x mx (+ x w))
                        (<= y my (+ y h)))
               (return (aref physical-to-logical ix))))))
