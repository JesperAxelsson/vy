(in-package #:vy.component)

(defclass toggle-switch (vy-component)
  (;;(state      :initform nil        :accessor state)
   (payload    :initform (make-toggle-payload) :accessor payload)
   (on-color   :initform #x00FF00FF :accessor on-color)
   (off-color  :initform #x555555FF :accessor off-color)
   (knob-color :initform #xFFFFFFFF :accessor knob-color)
   ))

(defmethod state ((comp toggle-switch))
  (toggle-payload-is-on (payload comp)))

(defmethod (setf state) (val (comp toggle-switch))
  (setf (toggle-payload-is-on (payload comp)) val))

(defmethod build ((comp toggle-switch) parent-widget)
  (let ((w (or (width  comp) 60.0))
        (h (or (height comp) 30.0))
        (current-bg-color (if (state comp)
                              (on-color comp)
                              (off-color comp)
                              )))
    (setf (root-widget comp) 
          (create-toggle-widget w h
                                current-bg-color
                                (knob-color comp)
                                (payload    comp)
                                ;; (state      comp)
                                :parent parent-widget
                                :component-id (component-id comp)))
    (root-widget comp)))


(defmethod handle-ui-event ((comp toggle-switch) (event (eql :mouse-down)) &key &allow-other-keys)
  ;; Toggle set state
  (setf (state comp) (not (state comp)))

  (log:info "Switch mouse down ~A" (component-id comp))

  ;; (with-widget (root-widget comp)
      ;; (setf (getf %metadata :is-on) (state comp))
      ;; (setf %dirty t)
      ;; )
  
  (mark-dirty comp)
  t)

