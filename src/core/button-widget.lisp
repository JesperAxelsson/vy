(in-package #:vy.widget)

(defun create-solid-widget (x y w h color
                            &key parent 
                                 (component-id +null-id+)
                                 (gap 10.0)
                                 (flex-grow 0.0)
                                 (direction +dir-absolute+)
                                 (justify   +justify-start+)
                                 (align     +align-start+))
  (let* ((widget-id (allocate-widget :parent (or parent +null-id+)
                                     :component-id component-id))
         (prim-id (allocate-primitive :x x
                                      :y y
                                      :w w
                                      :h h
                                      :color color 
                                      :z-level 1
                                      ;; :type :rectangle :color 
                                      )))
    (with-wc (id-map first-primitive-ids dirty-p
                     xs ys ws hs
                     req-ws req-hs gaps
                     flex-grows layout-masks
                     component-ids)
        *widget-context*
      (let ((w-idx (slot-lookup id-map widget-id)))

        ;; Store position 
        (setf (aref xs w-idx) x)
        (setf (aref ys w-idx) y)
        (setf (aref ws w-idx) w)
        (setf (aref hs w-idx) h)

        ;; Store requested size
        (setf (aref req-ws w-idx)     w)
        (setf (aref req-hs w-idx)     h)
        (setf (aref gaps w-idx)       gap) 
        (setf (aref flex-grows w-idx) flex-grow)
        (setf (aref layout-masks w-idx)  (make-layout-mask direction justify align)) ;;  eh, add later
        ;; (format t "Req w: ~A h: ~A ~%" (aref req-ws w-idx)
        ;; (aref req-hs w-idx))
        

        ;; Store meta info
        (setf (aref first-primitive-ids w-idx) prim-id)

        widget-id
        ))))
