(in-package #:vy.component)

(defclass row (vy-container)
  ((bg-color :initarg :bg-color :initform nil   :accessor row-bg-color)
   ))


(defmethod build ((comp row) parent-widget)
  ;; Allocate widget
  (setf (root-widget comp)
        (create-container-widget (component-width  comp) 
                                 (component-height comp)
                                 :bg-color (row-bg-color comp)
                                 :parent parent-widget
                                 :component-id (component-id   comp)))
  (root-widget comp)
  )
