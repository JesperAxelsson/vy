(in-package #:vy.component)

(defcomponent label (vy-component)
  ((text      :initarg :text      :initform ""         :accessor text )
   (color     :initarg :color     :initform #xFFFFFFFF :accessor color)
   (font-size :initarg :font-size :initform 16.0       :accessor font-size)
   (bold      :initarg :bold      :initform nil        :accessor bold)
   (italic    :initarg :italic    :initform nil        :accessor italic)
   (underline :initarg :underline :initform nil        :accessor underline)
   ))


(defmethod build ((comp label) parent-widget)
  (let ((text-id (create-text-widget :parent       parent-widget
                                     :component-id (component-id comp)
                                     :color        (color comp)
                                     )))
    (setf (root-widget comp) text-id)
    text-id))

(defmethod sync ((comp label))
  (when (needs-sync-p comp)
    (when-let ((w-id (valid-id-p (root-widget comp))))
      (sync-text-widget w-id (text comp)  (font-size comp)))
    (setf (needs-sync-p comp) nil)))