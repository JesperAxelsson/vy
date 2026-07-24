(in-package #:vy.component)

(defcomponent toggle-switch (vy-component)
  ((state      :initform nil        :accessor state)
   (on-color   :initform #x00FF00FF :accessor on-color)
   (off-color  :initform #x555555FF :accessor off-color)
   (knob-color :initform #xFFFFFFFF :accessor knob-color)
   ))


(defmethod build ((comp toggle-switch) parent-widget)
  (let ((w (or (width  comp) 60.0))
        (h (or (height comp) 30.0))
        (current-bg-color (off-color comp)))
    (setf (root-widget comp) 
          (create-toggle-widget w h
                                current-bg-color
                                (knob-color comp)
                                :parent parent-widget
                                :component-id (component-id comp)))
    (root-widget comp)))


(defmethod handle-ui-event ((comp toggle-switch) (event (eql :mouse-down)) &key &allow-other-keys)
  ;; Toggle set state
  (setf (state comp) (not (state comp)))
  (mark-dirty comp)
  t)

(defmethod sync ((comp toggle-switch))
  (when-let ((w-id (valid-id-p (root-widget comp))))
    (sync-toggle-widget w-id (state comp) (on-color comp) (off-color comp))))