(in-package #:vy.component)

(defvar *component-registry* nil 
  "Keeps track of active components")

(defclass component-registry ()
  ((next-id :initform 1                            :accessor registry-next-id)
   (map     :initform (make-hash-table :test 'eql) :accessor registry-map)))


(defun register-component (registry component)
  "Registers the component and assigns an unique Id"
  (let ((id (registry-next-id registry)))
    (setf (gethash id (registry-map registry)) component)
    (incf (registry-next-id registry))
    id)
  )

(defun lookup-component (registry id)
  "Return the component at the id"
  (gethash id (registry-map registry)))

(defun deregister-component (registry id)
  (remhash id (registry-map registry)))