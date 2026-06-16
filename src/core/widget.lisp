(in-package :vy.core)


(defclass widget ()
  ((id      :initform nil      :accessor widget-id)
   (context :initarg  :context :accessor widget-context)))


(defmethod initialize-instance :after ((w widget) &key context)
  (setf (widget-id w) (allocate-widget-id context)))