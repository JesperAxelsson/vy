(in-package #:vy.utils)


(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; Puttin types here until I have a better place for them
  (deftype logical-id () '(unsigned-byte 48))
  (deftype physical-id () 'fixnum)
  (deftype layout-mask () '(unsigned-byte 16))

  
  ;; The maximum 24-bit integer acts as our "Null Pointer"
  (declaim (type physical-id +null-id+)
           (type logical-id +null-index+))
  (defconstant +null-index+ #xFFFFFF)
  (defconstant +null-id+  #xFFFFFFFF)

  (declaim (inline null-id-p  null-index-p
                   valid-id-p valid-index-p))
  
  (defun null-id-p (id)
    "Returns T if the ID is the null sentinel."
    (= id +null-id+))

  (defun null-index-p (id)
    "Returns T if the index is the null sentinel."
    (= id +null-index+))

  (defun valid-id-p (id)
    "Returns the ID itself if valid, or NIL if it is the null sentinel."
    (when (/= id +null-id+) id))

  (defun valid-index-p (index)
    "Returns the index itself if valid, or NIL if it is the null sentinel."
    (when (/= index +null-index+) index))

  (defun create-sym-name (format &rest symbols)
    (let ((names (mapcar #'string symbols)))
      (intern (apply #'format nil (string-upcase format) names)))))


