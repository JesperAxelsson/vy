(in-package #:vy.component)

(defcomponent window-root (vy-container) ())

(defmethod build ((comp window-root))
  (create-container-widget (width comp)
                           (height comp)
                           ))
