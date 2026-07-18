(in-package #:vy.widget)



(defun create-text-widget (text &key (parent       +null-id+)
                                     (component-id +null-id+)
                                     (color        #xFFFFFFFF)
                                     (font-size    16.0)
                                     (bold         nil)
                                     (italic       nil)
                                     (underline    nil))
  (assert (not (null parent)) () "parent should not be null")

  (let* ((w-id (allocate-widget :parent parent
                                :component-id component-id
                                :type :text))
         (safe-text (if text (princ-to-string text) "")))

    (with-widget w-id
      (let ((payload (list :text      safe-text 
                           :font-size font-size 
                           :bold      bold 
                           :italic    italic 
                           :underline underline))
            )
        (setf %metadata payload)

        (let ((mask (make-layout-mask +dir-row+ +justify-start+ +align-start+) ))
          (update-layout-mask mask +size-byte+ (logior +size-fixed-w+ +size-fixed-h+))
          (setf %layout-mask mask))

        ;; Add underlaying primitive
        (let ((prim-id (allocate-primitive :color color 
                                           :z-level 0
                                           :type :text
                                           :payload payload)))
          (setf %first-primitive-id prim-id))

        w-id
        ))
    ))


(register-widget-callback
 :text :measure
 (lambda (idx meta max-w max-h)
   (declare (ignore max-h))

   
   (let* ((text       (getf meta :text ""))
          (font-size  (getf meta :font-size 16.0))
          (font-width (* font-size 0.65))
          (len  (length text))
          (unconstrained-w (* len font-width))
          
          (w (if max-w (min (float max-w) unconstrained-w) unconstrained-w))
          
          (chars-per-line (if max-w (max 1 (floor w font-width))
                              len))
          (lines          (ceiling len chars-per-line))
          (h              (* lines font-size)))
     
     (with-wc (req-ws req-hs) *widget-context*
       (setf (aref req-ws idx) w
             (aref req-hs idx) h)))))
