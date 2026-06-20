(in-package #:vy.utils)


(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; Puttin types here until I have a better place for them
  (deftype logical-id () '(unsigned-byte 48))
  (deftype physical-id () 'fixnum)
  
  ;; The maximum 24-bit integer acts as our "Null Pointer"
  (declaim (type physical-id +null-id+)
           (type logical-id +null-index+))
  (defconstant +null-index+ #xFFFFFF)
  (defconstant +null-id+  #xFFFFFFFF)

  (defun create-sym-name (format &rest symbols)
    (let ((names (mapcar #'string symbols)))
      (intern (apply #'format nil (string-upcase format) names)))))


