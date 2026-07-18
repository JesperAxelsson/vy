(in-package #:vy.component)

(defclass label (vy-component)
  ((text  :initarg :text  :initform ""         :accessor lbl-text )
   (color :initarg :color :initform #xFFFFFFFF :accessor lbl-color)
   ))

(defmethod build ((comp label) parent-widget)
  (let ((text-id (create-text-widget (lbl-text comp)
                                     :parent parent-widget
                                     :component-id (component-id comp)
                                     :color (lbl-color comp))))
    (setf (root-widget comp) text-id)
    text-id))