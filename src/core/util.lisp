(in-package #:vy.utils)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun create-sym-name (format &rest symbols)
    (let ((names (mapcar #'string symbols)))
      (intern (apply #'format nil (string-upcase format) names)))))


