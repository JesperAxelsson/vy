(in-package #:vy.component)

(defcomponent button (vy-container)
  ((state                                 :initform :none      :accessor state)
   (color         :initarg :color         :initform #x00FF00FF :accessor color)
   (hover-color   :initarg :hover-color   :initform #xFF0000FF :accessor hover-color)
   (pressed-color :initarg :pressed-color :initform #x0000FFFF :accessor pressed-color)
   ))

(defmethod build ((comp button))
  (let ((w (width  comp))
        (h (height comp))
        (color (match (state comp)
                 (:hover   (hover-color   comp))
                 (:pressed (pressed-color comp))
                 (_        (color         comp)))))
    
    (create-container-widget w h
                             :bg-color     color 
                             :direction    +dir-row+
                             :justify      +justify-center+
                             :align        +align-center+)))

(defmethod handle-ui-event ((comp button) (event (eql :mouse-down)) &key &allow-other-keys)
  (with-widget (root-widget comp)
    (add-state +state-pressed+))
  
  (mark-dirty comp)

  (log:info "Mouse down ~A" (component-id comp))
  
  ;; Bubble!
  (when (parent comp)
    (handle-ui-event (parent comp) event)))


(defmethod handle-ui-event ((comp button) (event (eql :mouse-up)) &key &allow-other-keys)
  (with-widget (root-widget comp)
    (remove-state +state-pressed+))
  
  (mark-dirty comp)

  ;; (log:info "Mouse up ~A" (component-id comp))
  
  ;; Bubble!
  (when (parent comp)
    (handle-ui-event (parent comp) event)))

