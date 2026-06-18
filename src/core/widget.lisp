(in-package #:vy.widget)

(defvar *root-widget* nil)

(defclass widget ()
  ((id      :initform nil      :accessor widget-id)
   (context :initarg  :context :accessor widget-context)))


(defmethod initialize-instance :after ((w widget) &key context)
  (setf (widget-id w) (allocate-primitive context)))