(in-package #:vy.component)

(defclass row (vy-container)
  ((bg-color :initarg :bg-color :initform nil   :accessor row-bg-color)
   ))


(defmethod build ((comp row) parent-widget)
  ;; Allocate widget
  (log:info "Build row")
  (setf (root-widget comp)
        (create-container-widget (component-width  comp) 
                                 (component-height comp)
                                 :direction +dir-row+
                                 :bg-color (row-bg-color comp)
                                 :parent parent-widget
                                 :component-id (component-id   comp)))
  (root-widget comp)
  )

(defclass col (vy-container)
  ((bg-color :initarg :bg-color :initform nil   :accessor col-bg-color)
   ))


(defmethod build ((comp col) parent-widget)
  (log:info "Build col")

  ;; Allocate widget
  (setf (root-widget comp)
        (create-container-widget (component-width  comp) 
                                 (component-height comp)
                                 :direction +dir-col+
                                 :bg-color (col-bg-color comp)
                                 :scrollable t
                                 :parent parent-widget
                                 :component-id (component-id comp)))
  (root-widget comp)
  )

(defmethod handle-ui-event ((comp col) (event (eql :scroll)) &key dx dy)
  (declare (ignore dx))

  (scroll-widget (root-widget comp) dy)
  (mark-dirty comp)
  t)

