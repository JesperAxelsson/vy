(in-package #:vy.component)

(defcomponent row (vy-container)
  ((bg-color :initarg :bg-color :initform nil   :accessor row-bg-color)
   ))


(defmethod build ((comp row))
  (log:info "Build row")
  
  ;; Allocate widget
  (create-container-widget (width  comp) 
                           (height comp)
                           :direction +dir-row+
                           :bg-color (row-bg-color comp)
                           )
  )

(defcomponent col (vy-container)
  ((bg-color :initarg :bg-color :initform nil   :accessor col-bg-color)
   ))


(defmethod build ((comp col))
  (log:info "Build col")

  ;; Allocate widget
  (create-container-widget (width  comp) 
                           (height comp)
                           :direction +dir-col+
                           :bg-color (col-bg-color comp)
                           :scrollable t)
  )

(defmethod handle-ui-event ((comp col) (event (eql :scroll)) &key dx dy)
  (declare (ignore dx))

  (scroll-widget (root-widget comp) dy)
  (mark-dirty comp)
  t)

