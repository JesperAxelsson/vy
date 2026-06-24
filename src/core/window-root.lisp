(in-package #:vy.component)

(defclass window-root (vy-container) ())

(defmethod build ((comp window-root) parent-widget)
  ;; (declare (ignore parent-widget))
  (assert (null-id-p parent-widget) ()
          "Window root widget should be +null-id+")
  
  (setf (root-widget comp)
        (create-container-widget (component-width comp)
                                 (component-height comp)
                                 :parent +null-id+
                                 :component-id (component-id comp)))
  (root-widget comp))

