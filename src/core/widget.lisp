(in-package #:vy.widget)

(defvar *widget-context* nil)

(define-soa widget-context
  :prefix ws
  
  )

;; (defmacro %define-primitive-property (prop source) 
;; (let ((get-name (create-sym-name "primitive-~A" prop))
;; (new-name (gensym "NEW-")))
;; `(progn
;; (defun ,get-name (logical-id &optional (ctx *render-context*))
;; (aref (,source ctx) 
;; (aref (logical-to-physical ctx) logical-id)))
  
;; (defun (setf ,get-name) (,new-name logical-id &optional (ctx *render-context*))
;; (setf (aref (,source ctx)
;; (aref (logical-to-physical ctx) logical-id))
;; ,new-name)
;; ,new-name))))

  
;; (%define-primitive-property x xs)
;; (%define-primitive-property y ys)
;; (%define-primitive-property w ws)
;; (%define-primitive-property h hs)
;; (%define-primitive-property color colors)
;; (%define-primitive-property z z-levels)




(defclass widget ()
  ((id      :initform nil      :accessor widget-id)
   (context :initarg  :context :accessor widget-context)))


(defmethod initialize-instance :after ((w widget) &key context)
  (setf (widget-id w) (allocate-primitive context)))