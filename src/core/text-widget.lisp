(in-package #:vy.widget)



(defun create-text-widget (payload
                           &key (parent       +null-id+)
                                (component-id +null-id+)
                                (color        #xFFFFFFFF))
  (declare (type text-payload payload))

  (assert (not (null parent)) () "parent should not be null")

  (let* ((w-id (allocate-widget :parent parent
                                :component-id component-id
                                :type :text)))

    (with-widget w-id
      (setf %metadata payload)
      (setf %layout-mask  (make-layout-mask +dir-row+ +justify-start+ +align-start+ +size-fixed-both+))

      ;; Add underlaying primitive
      (let ((prim-id (allocate-primitive :color   color
                                         :z-level 0
                                         :type    :text
                                         :payload payload)))
        (setf %first-primitive-id prim-id)))

    w-id
    ))


(register-widget-callback
 :text :measure
 (lambda (idx meta max-w max-h)
   (declare (ignore max-h)
            (type text-payload meta))


   (let* ((text            (text-payload-text      meta))
          (font-size       (text-payload-font-size meta))
          (font-width      (* font-size *monospace-ratio*))
          (len             (length text))
          (unconstrained-w (* len font-width))

          (w (if max-w (min (float max-w) unconstrained-w) unconstrained-w))

          (chars-per-line (if max-w (max 1 (floor w font-width))
                              len))
          (lines          (ceiling len chars-per-line))
          (h              (* lines font-size)))

     (with-wc (req-ws req-hs) *widget-context*
       (setf (aref req-ws idx) w
             (aref req-hs idx) h))
     )))
