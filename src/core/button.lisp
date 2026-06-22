(in-package #:vy.component)

(defclass button (vy-component)
  ((state         :initform :none      :accessor btn-state)
   (width         :initform 250.0f0     :accessor btn-width)
   (height        :initform 80.0f0     :accessor btn-height)
   (color         :initform #x00FF00FF :accessor btn-color)
   (hover-color   :initform #xFF0000FF :accessor btn-hover-color)
   (pressed-color :initform #x0000FFFF :accessor btn-pressed-color)
   ))

(defmethod build ((comp button) parent-widget &key)
  ;; (log:info "Build with id ~A" (component-id comp))
  (let ((color (match (btn-state comp)
                 (:hover   (btn-hover-color   comp))
                 (:pressed (btn-pressed-color comp))
                 (_        (btn-color         comp)))))
    (setf (root-widget comp) 
          (create-solid-widget 0.0 0.0
                               (btn-width  comp)
                               (btn-height comp)
                               color 
                               :parent parent-widget
                               :component-id (component-id comp)))))

(defmethod handle-ui-event ((comp button) (event (eql :mouse-down)))
  (setf (widget-state (root-widget comp))
        (logior (widget-state (root-widget comp)) +state-hover+))
  (mark-dirty comp)

  (log:info "Mouse down ~A" (component-id comp))
  
  ;; Bubble!
  (when (parent comp)
    (handle-ui-event (parent comp) event)))


(defmethod handle-ui-event ((comp button) (event (eql :mouse-up)))
  (setf (widget-state (root-widget comp))
        (logior (widget-state (root-widget comp)) +state-hover+))
  (mark-dirty comp)

  (log:info "Mouse up ~A" (component-id comp))
  
  ;; Bubble!
  (when (parent comp)
    (handle-ui-event (parent comp) event)))

