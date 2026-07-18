(in-package #:vy.component)

(defclass button (vy-container)
  ((state                                 :initform :none      :accessor btn-state)
   (color         :initarg :color         :initform #x00FF00FF :accessor btn-color)
   (hover-color   :initarg :hover-color   :initform #xFF0000FF :accessor btn-hover-color)
   (pressed-color :initarg :pressed-color :initform #x0000FFFF :accessor btn-pressed-color)
   ))

(defmethod build ((comp button) parent-widget)
  ;; (log:info "Build with id ~A" (component-id comp))
  (assert (not (null-id-p parent-widget)))
  
  (let ((w (component-width  comp))
        (h (component-height comp))
        (color (match (btn-state comp)
                 (:hover   (btn-hover-color   comp))
                 (:pressed (btn-pressed-color comp))
                 (_        (btn-color         comp)))))
    
    (setf (root-widget comp) 
          (create-container-widget w h
                                   :bg-color color 
                                   :parent parent-widget
                                   :component-id (component-id comp)
                                   :direction +dir-row+
                                   :justify +justify-center+
                                   :align +align-center+))))

(defmethod handle-ui-event ((comp button) (event (eql :mouse-down)) &key &allow-other-keys)
  (setf (widget-state (root-widget comp))
        (logior (widget-state (root-widget comp)) +state-hover+))
  (mark-dirty comp)

  (log:info "Mouse down ~A" (component-id comp))
  
  ;; Bubble!
  (when (parent comp)
    (handle-ui-event (parent comp) event)))


(defmethod handle-ui-event ((comp button) (event (eql :mouse-up)) &key &allow-other-keys)
  (setf (widget-state (root-widget comp))
        (logior (widget-state (root-widget comp)) +state-hover+))
  (mark-dirty comp)

  ;; (log:info "Mouse up ~A" (component-id comp))
  
  ;; Bubble!
  (when (parent comp)
    (handle-ui-event (parent comp) event)))

