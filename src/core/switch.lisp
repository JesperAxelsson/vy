(in-package #:vy.component)

(defclass toggle-switch (vy-component)
  ((state      :initform nil        :accessor switch-state)
   (width      :initform 60.0f0     :accessor switch-width)
   (height     :initform 30.0f0     :accessor switch-height)
   (on-color   :initform #x00FF00FF :accessor switch-on-color)
   (off-color  :initform #x555555FF :accessor switch-off-color)
   (knob-color :initform #xFFFFFFFF :accessor switch-knob-color)
   ))

(defmethod build ((comp toggle-switch) parent-widget &key)
  (let ((current-bg-color (if (switch-state comp)
                              (switch-on-color comp)
                              (switch-off-color comp)
                              )))
    (setf (root-widget comp) 
          (create-toggle-widget (switch-width      comp)
                                (switch-height     comp)
                                current-bg-color
                                (switch-knob-color comp)
                                (switch-state      comp)
                                :parent parent-widget
                                :component-id (component-id comp)))
    (root-widget comp)
    ))


(defmethod handle-ui-event ((comp toggle-switch) (event (eql :mouse-down)))
  (setf (switch-state comp)
        (not (switch-state comp)))
  (mark-dirty comp)
  
  (sync-switch-visuals comp)

  (log:info "Switch mouse down ~A" (component-id comp))
  
  ;; Bubble!
  (when (parent comp)
    (handle-ui-event (parent comp) event)))



(defun sync-switch-visuals (comp)
  (let ((current-bg-color (if (switch-state comp)
                              (switch-on-color comp)
                              (switch-off-color comp))))
          
    (vy.widget::update-toggle-visuals (root-widget comp)
                                      (switch-state comp)
                                      (switch-width comp)
                                      current-bg-color)))