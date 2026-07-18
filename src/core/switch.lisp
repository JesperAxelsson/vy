(in-package #:vy.component)

(defclass toggle-switch (vy-component)
  ((state      :initform nil        :accessor switch-state)
   (on-color   :initform #x00FF00FF :accessor switch-on-color)
   (off-color  :initform #x555555FF :accessor switch-off-color)
   (knob-color :initform #xFFFFFFFF :accessor switch-knob-color)
   ))

(defmethod build ((comp toggle-switch) parent-widget)
  (let ((w (or (component-width  comp) 60.0))
        (h (or (component-height comp) 30.0))
        (current-bg-color (if (switch-state comp)
                              (switch-on-color comp)
                              (switch-off-color comp)
                              )))
    (setf (root-widget comp) 
          (create-toggle-widget w h
                                current-bg-color
                                (switch-knob-color comp)
                                (switch-state      comp)
                                :parent parent-widget
                                :component-id (component-id comp)))
    (root-widget comp)
    ))


(defmethod handle-ui-event ((comp toggle-switch) (event (eql :mouse-down)) &key &allow-other-keys)
  ;; Toggle set state
  (setf (switch-state comp) (not (switch-state comp)))

  (log:info "Switch mouse down ~A" (component-id comp))

  (with-wc (id-map metadata dirty-p)
      *widget-context*
    (let* ((w-id (root-widget comp))
           (w-idx (slot-lookup id-map w-id))
           )
      
      (setf (getf (aref metadata w-idx) :is-on) (switch-state comp))
      (setf (aref dirty-p w-idx) t)
      ))
  
  ;; Bubble?!
  ;; (when (parent comp)
    ;; (handle-ui-event (parent comp) event))
  )
