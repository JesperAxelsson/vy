(in-package #:vy.component)

(defcomponent label (vy-component)
  ((text      :initarg :text      :initform ""         :accessor text )
   (color     :initarg :color     :initform #xFFFFFFFF :accessor color)
   (font-size :initarg :font-size :initform 16.0       :accessor font-size)
   (bold      :initarg :bold      :initform nil        :accessor bold)
   (italic    :initarg :italic    :initform nil        :accessor italic)
   (underline :initarg :underline :initform nil        :accessor underline)
   ))


(defmethod build ((comp label))
  (create-text-widget :color (color comp)))

(defmethod sync ((comp label))
  (sync-text-widget *current-widget* (text comp)  (font-size comp)))
