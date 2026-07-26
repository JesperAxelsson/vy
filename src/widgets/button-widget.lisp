(in-package #:vy.widget)

(defun create-solid-widget (x y w h color
                            &key (parent       *parent-widget*) 
                                 (component-id *current-component-id*)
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
    (with-widget widget-id

            ;; Store position 
            (setf %x x)
            (setf %y y)
            (setf %w w)
            (setf %h h)

            ;; Store requested size
            (setf %req-w       w)
            (setf %req-h       h)
            (setf %gap         gap) 
            (setf %flex-grow   flex-grow)
            (setf %layout-mask (make-layout-mask direction justify align)) ;;  eh, add later
            ;; (format t "Req w: ~A h: ~A ~%" (aref req-ws w-idx)
            ;; (aref req-hs w-idx))
        
            ;; Store meta info
            (setf %first-primitive-id prim-id)

            widget-id
            )))
