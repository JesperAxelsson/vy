(in-package #:vy.render-context)

(defvar *render-context* nil)

(define-soa render-context
  :prefix "RC"
  :scalars ((dirty-z-p boolean  nil)
            (id-map    slot-map (make-initialized-slot-map)))
  :arrays (;; Hot arrays
           (xs        single-float     0.0)
           (ys        single-float     0.0)
           (ws        single-float     0.0)
           (hs        single-float     0.0)
           ;; Colors packed as 32-bit integers (A-R-G-B)
           (colors    (unsigned-byte 32) 0)

           ;; Draw ordering
           (draw-list   non-negative-fixnum  0)
           (z-levels    fixnum               0)
           
           ;; Reverse lookup of Physical index to logical id
           ;; TODO: Ask if this should not be in the slot map?
           ;;       It should not, lets fix when we are done with widget
           (logical-ids fixnum               0)
           ))


(defun allocate-primitive (x y w h color z-level &optional (ctx *render-context*))
  (rc-ensure-capacity ctx)

  (let* ((p-idx (rc-count ctx))
         (id-map (rc-id-map ctx))
         (new-logical-id (slot-allocate id-map p-idx)))

    ;; Fill in the raw geometry data
    (setf (aref (rc-xs ctx) p-idx) x)
    (setf (aref (rc-ys ctx) p-idx) y)
    (setf (aref (rc-ws ctx) p-idx) w)
    (setf (aref (rc-hs ctx) p-idx) h)
    (setf (aref (rc-colors ctx) p-idx) color)
    (setf (aref (rc-z-levels ctx) p-idx) z-level)
 

    (setf (aref (rc-logical-ids ctx) p-idx) new-logical-id)
    (setf (aref (rc-draw-list ctx)   p-idx) p-idx)
    
    (setf (rc-dirty-z-p ctx) t)
    
    ;; Commit our new primitive
    (incf (rc-count ctx))
         
    new-logical-id
    ))


(defun deallocate-primitive (logical-id &optional (ctx *render-context*))
  "Deletes a primitive safely."
  (when-let ((p-idx (slot-lookup (rc-id-map ctx) logical-id)))
    (let* ((last-idx (1- (rc-count ctx)))
           (is-last-item-p (= p-idx last-idx)))
      
      ;; Free the slot
      (slot-deallocate (rc-id-map ctx) logical-id)

      ;; Fix the reverse-link before we swap
      (unless is-last-item-p
        (let ((last-logical-id (aref (rc-logical-ids ctx) last-idx)))
          (slot-move (rc-id-map ctx)
                     last-logical-id p-idx)
          ))

      (rc-swap ctx p-idx)
      
      (setf (rc-dirty-z-p ctx) t))))

(defun sort-draw-list (&optional (ctx *render-context*))
  (when (rc-dirty-z-p ctx)
    (let ((window (make-array (rc-count ctx) :displaced-to (rc-draw-list ctx) :element-type 'non-negative-fixnum)))
      (stable-sort window (lambda (a b) (< (aref (rc-z-levels ctx) a)
                                           (aref (rc-z-levels ctx) b))))
     
      (setf (rc-dirty-z-p ctx) nil))))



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

