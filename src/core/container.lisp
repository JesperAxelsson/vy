(in-package #:vy.component)

(defclass container (vy-component)
  ((children :initarg :children :initform nil   :accessor container-children)
   (bg-color :initarg :bg-color :initform nil   :accessor container-bg-color)
   (width    :initarg :width    :initform 300.0 :accessor container-width)
   (height   :initarg :height   :initform 300.0 :accessor container-height)
   ))


(defmethod build ((comp container) parent-widget &key)
  ;; Allocate widget
  (setf (root-widget comp)
        (create-container-widget (container-width  comp) 
                                 (container-height comp)
                                 :parent parent-widget
                                 :bg-color (container-bg-color comp)
                                 :component-id (component-id   comp)))

  ;; Build children
  (loop for child in (container-children comp)
        do (build child (root-widget comp)))

  (root-widget comp)
  )
