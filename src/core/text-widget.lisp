(in-package #:vy.widget)

(defun create-text-widget (text &key (parent       +null-id+)
                                     (component-id +null-id+)
                                     (color        #xFFFFFFFF))
  (assert (not (null parent)) () "parent should not be null")

  (let* ((w-id (allocate-widget :parent parent
                                :component-id component-id))
         
         (safe-text (if text (princ-to-string text) ""))
         (w (* (length safe-text) *mono-char-width*))
         (h *mono-char-height*))

    (with-wc (id-map types xs ys ws hs req-ws req-hs
                     layout-masks first-primitive-ids dirty-p)
        *widget-context*
      (let ((w-idx (slot-lookup id-map w-id)))
        (setf (aref types w-idx) :text)
        
        (setf (aref xs w-idx) 0.0
              (aref ys w-idx) 0.0
              (aref ws w-idx) w
              (aref hs w-idx) h

              ;; Store requested size
              (aref req-ws w-idx)     w
              (aref req-hs w-idx)     h)

        (let ((mask (make-layout-mask +dir-row+ +justify-start+ +align-start+) ))
          (update-layout-mask mask +size-byte+ (logior +size-fixed-w+ +size-fixed-h+))
          (setf (aref layout-masks w-idx) mask))

        ;; Add underlaying primitive
        (let ((prim-id (allocate-primitive 0.0 0.0 w h 
                                           color 0
                                           :type :text
                                           :payload safe-text)))
          (setf (aref first-primitive-ids w-idx) prim-id))

        w-id
        ))
    ))