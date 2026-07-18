(in-package #:vy.render-context)

(defvar *render-context* nil)

(define-soa render-context
  :prefix "RC"
  :scalars ((dirty-z-p boolean  nil)
            (id-map    slot-map (make-initialized-slot-map)))
  :arrays (;; Hot arrays
           (types     keyword          :rect)
           (payloads  t                nil)
           
           (xs        single-float     0.0)
           (ys        single-float     0.0)
           (rel-xs    single-float     0.0)
           (rel-ys    single-float     0.0)
           (ws        single-float     0.0)
           (hs        single-float     0.0)

           (clip-xs   single-float     0.0)
           (clip-ys   single-float     0.0)
           (clip-ws   single-float     0.0)
           (clip-hs   single-float     0.0)
           
           ;; Colors packed as 32-bit integers (A-R-G-B)
           (colors    (unsigned-byte 32) 0)

           ;; Draw ordering
           (draw-list non-negative-fixnum 0)
           (z-levels  fixnum              0)

           ;; Primitive link
           (next-primitive-ids logical-id +null-id+)
           ))


(defmacro define-primitive-property (prop source)
  `(define-property *render-context* primitive rc-id-map ,prop ,source))

(define-primitive-property x rc-xs)
(define-primitive-property y rc-ys)
(define-primitive-property w rc-ws)
(define-primitive-property h rc-hs)

(define-primitive-property color rc-colors)


(defun allocate-primitive (x y w h color z-level &key (type :rect) payload (ctx *render-context*))
  (rc-ensure-capacity ctx)

  (let* ((p-idx (rc-count ctx))
         (id-map (rc-id-map ctx))
         (new-logical-id (slot-allocate id-map p-idx)))

    (setf (aref (rc-types    ctx) p-idx) type)
    (setf (aref (rc-payloads ctx) p-idx) payload)
    
    ;; Fill in the raw geometry data
    (setf (aref (rc-xs ctx) p-idx) x)
    (setf (aref (rc-ys ctx) p-idx) y)
    (setf (aref (rc-ws ctx) p-idx) w)
    (setf (aref (rc-hs ctx) p-idx) h)
    (setf (aref (rc-colors ctx) p-idx) color)
    (setf (aref (rc-z-levels ctx) p-idx) z-level)
 
    (setf (aref (rc-draw-list ctx) p-idx) p-idx)
    (setf (rc-dirty-z-p ctx) t)
    
    ;; Commit our new primitive
    (incf (rc-count ctx))
         
    new-logical-id
    ))


(defun deallocate-primitive (logical-id &optional (ctx *render-context*))
  "Deletes a primitive safely."
  (when-let ((p-idx (slot-lookup (rc-id-map ctx) logical-id)))
    ;; Fix the reverse-link before we swap
    (slot-remove-and-swap (rc-id-map ctx) logical-id)
    (rc-swap ctx p-idx)
      
    (setf (rc-dirty-z-p ctx) t)))

(defun sort-draw-list (&optional (ctx *render-context*))
  (when (rc-dirty-z-p ctx)
    (let ((window (make-array (rc-count ctx) :displaced-to (rc-draw-list ctx) :element-type 'non-negative-fixnum)))
      (stable-sort window (lambda (a b) (< (aref (rc-z-levels ctx) a)
                                           (aref (rc-z-levels ctx) b))))
     
      (setf (rc-dirty-z-p ctx) nil))))



(declaim (inline pack-color))
(defun pack-color (r g b a)
  "Packs 4 8-bit color channels into a single 32-bit unsigned integer."
  (declare (type (unsigned-byte 8) r g b a)
           (optimize (speed 3) (safety 0)))
  (logior (ash r 24)
          (ash g 16)
          (ash b  8)
          a))

(defun update-primitive (pid &key x y w h rel-x rel-y color (ctx *render-context*))
  (with-rc (id-map xs ys ws hs rel-xs rel-ys colors dirty-z-p )
      ctx
    (let* ((p-idx (slot-lookup id-map pid)))

      ;; Fill in the raw geometry data
      (when x     (setf (aref xs     p-idx) x))
      (when y     (setf (aref ys     p-idx) y))
      (when w     (setf (aref ws     p-idx) w))
      (when h     (setf (aref hs     p-idx) h))
      (when rel-x (setf (aref rel-xs p-idx) rel-x))
      (when rel-y (setf (aref rel-ys p-idx) rel-y))
      (when color (setf (aref colors p-idx) color))

      (setf dirty-z-p t)
      )))


(defun add-primitive (x y w h &optional (color nil) (ctx *render-context*))
  (let* ((*render-context* ctx)
         (color (or color (pack-color 255 255 255 255)))
         (id (allocate-primitive x y w h color 1)))
    id))


(defun clear-all-primitives (&optional (ctx *render-context*))
  (setf (rc-count ctx) 0)
  )

(defun test-primitive (count width height)
  (clear-all-primitives)
  (let ((sx (/ width  (+ count count)))
        (sy (/ height (+ count count)))
        )
    (loop for y from 0 to count
          do (loop for i from 0 to count
                   do (add-primitive (float (* i (* sx 2))) 
                                     (float (* y (* sy 2))) 
                                     (float  sx  )
                                     (float  sy)
                                     (pack-color 255 0 0 255))))))


(defun pick-primitive (mx my &optional (ctx *render-context*))
  "Pick first primitive at pos (mx, my) in Z order."
  (with-slots (xs ys hs ws count
                  z-levels draw-list id-map)
      ctx
    (loop for i from (1- count) downto 0
          for ix = (aref draw-list i)
          for x  = (aref xs ix)
          for y  = (aref ys ix)
          for w  = (aref ws ix)
          for h  = (aref hs ix)

          do (when (and (<= x mx (+ x w))
                        (<= y my (+ y h)))
               (return (aref id-map ix))))))

;; (defun first-primitive (lid  &optional (ctx *render-context*))
;; "Look up next primitive id or nil/null"
;; (aref (rc-first-primitive-ids ctx) lid)
;; )


(defun primitive-idx (lid  &optional (ctx *render-context*))
  "Look up primitive index by id"
  (slot-lookup (rc-id-map ctx) lid)
  )

(defun link-primitive (parent-lid child-lid  &optional (ctx *render-context*))
  "Look up next primitive id or null"
  (with-rc (id-map next-primitive-ids)
      ctx
    (let ((p-idx (primitive-idx parent-lid)))
      (setf (aref next-primitive-ids p-idx) child-lid)))
  )



(defun sync-head-primitive (lid new-x new-y new-w new-h cx cy cw ch &optional (ctx *render-context*))
  "Look up next primitive id or null"
  (with-rc (id-map xs ys ws hs rel-xs rel-ys 
                   clip-xs clip-ys clip-ws clip-hs)
      ctx
    (let ((idx (slot-lookup id-map lid)))
      ;; Absolute Screen Pos = Widget Pos + Primitive Relative Offset
      (setf (aref xs idx) (+ new-x (aref rel-xs idx)))
      (setf (aref ys idx) (+ new-y (aref rel-ys idx)))
      (setf (aref ws idx) new-w)
      (setf (aref hs idx) new-h)
      (setf (aref clip-xs idx) cx)
      (setf (aref clip-ys idx) cy)
      (setf (aref clip-ws idx) cw)
      (setf (aref clip-hs idx) ch)
      )))


(defun sync-linked-primitive (lid new-x new-y cx cy cw ch &optional (ctx *render-context*))
  "Look up next primitive id or null"
  (with-rc (id-map xs ys rel-xs rel-ys
                   clip-xs clip-ys clip-ws clip-hs)
      ctx
    (let ((idx (slot-lookup id-map lid)))
      ;; Absolute Screen Pos = Widget Pos + Primitive Relative Offset
      (setf (aref xs idx) (+ new-x (aref rel-xs idx)))
      (setf (aref ys idx) (+ new-y (aref rel-ys idx)))
      (setf (aref clip-xs idx) cx)
      (setf (aref clip-ys idx) cy)
      (setf (aref clip-ws idx) cw)
      (setf (aref clip-hs idx) ch)
      ))
  )

(defun sync-primitive (lid new-x new-y new-w new-h cx cy cw ch &optional (ctx *render-context*))
  (when (valid-id-p lid)
    (sync-head-primitive lid new-x new-y new-w new-h cx cy cw ch ctx)
  
    (loop for prim-id = (next-primitive lid)
          then (next-primitive prim-id)
          while (valid-id-p prim-id)
          do (sync-linked-primitive prim-id new-x new-y cx cy cw ch ctx))))



(defun next-primitive (lid  &optional (ctx *render-context*))
  "Look up next primitive id or null"
  (aref (rc-next-primitive-ids ctx) (primitive-idx lid))
  )


(defun primitive-mark-dirty (&optional (ctx *render-context*))
  (setf (rc-dirty-z-p ctx) t)
  )

(defun reset-render-context (&optional (ctx *render-context*))
  (setf (rc-count ctx)     0
        (rc-dirty-z-p ctx) nil)
  (vy.slot-map:reset-slot-map (rc-id-map ctx)))