(in-package #:vy.component)

(defclass button (vy-component)
  ((state         :initform :none      :accessor btn-state)
   (width         :initform 50.0f0     :accessor btn-width)
   (height        :initform 20.0f0     :accessor btn-height)
   (color         :initform #x00FF00FF :accessor btn-color)
   (hover-color   :initform #xFF0000FF :accessor btn-hover-color)
   (pressed-color :initform #x0000FFFF :accessor btn-pressed-color)
   ))

(defmethod build ((comp button) parent-widget &key)
  (let ((color (match (btn-state comp)
                 (:hover   (btn-hover-color   comp))
                 (:pressed (btn-pressed-color comp))
                 (_        (btn-color         comp)))))
    (setf (root-widget comp) (create-solid-widget 0.0 0.0
                                                  (btn-width  comp)
                                                  (btn-height comp)
                                                  color 
                                                  :parent parent-widget))))