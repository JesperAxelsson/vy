(in-package #:vy.component)

(defclass label (vy-component)
  (;;(text      :initarg :text      :initform ""         :accessor text )
   (color     :initarg :color     :initform #xFFFFFFFF          :accessor color)
   (payload   :initarg :payload   :initform (make-text-payload) :accessor payload)
   ;; (font-size :initarg :font-size :initform 16.0       :accessor font-size)
   ;; (bold      :initarg :bold      :initform nil        :accessor bold)
   ;; (italic    :initarg :italic    :initform nil        :accessor italic)
   ;; (underline :initarg :underline :initform nil        :accessor underline)
   ))


(defmethod initialize-instance :after ((comp label) &key 
                                                    (text "")
                                                    (font-size 16.0)
                                                    bold
                                                    italic
                                                    underline)
  (let ((p (payload comp)))
    (setf (text-payload-text      p) (princ-to-string text)
          (text-payload-font-size p) (float font-size)
          (text-payload-bold      p) bold
          (text-payload-italic    p) italic
          (text-payload-underline p) underline)
    )
  )


(defmethod build ((comp label) parent-widget)
  (let ((text-id (create-text-widget (payload comp)
                                     :parent       parent-widget
                                     :component-id (component-id comp)
                                     :color        (color comp)
                                     )))
    (setf (root-widget comp) text-id)
    text-id))