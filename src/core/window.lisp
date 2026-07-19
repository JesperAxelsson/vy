(in-package #:vy.engine)

(defclass vy-window (glfw:window)
  ((ui-needs-redraw :initform t     :accessor ui-needs-redraw)
   (mouse-x         :initform 0.0f0 :accessor mouse-x)
   (mouse-y         :initform 0.0f0 :accessor mouse-y)
   (mouse-down-p    :initform nil   :accessor mouse-down-p)
   (mouse-scroll-x  :initform 0.0f0 :accessor mouse-scroll-x)
   (mouse-scroll-y  :initform 0.0f0 :accessor mouse-scroll-y)
   (key-events      :initform nil   :accessor key-events)
   ))

;; === GLFW Events ===

(defmethod glfw:mouse-entered ((window vy-window) entered)
  ;; Mouse is leaving
  (when (null entered)
    (setf (mouse-x window) -1.0f0
          (mouse-y window) -1.0f0))
  (setf (ui-needs-redraw window) t))


(defmethod glfw:mouse-moved ((window vy-window) xpos ypos)
  (setf (mouse-x window) (coerce xpos 'single-float)
        (mouse-y window) (coerce ypos 'single-float))

  (setf (ui-needs-redraw window) t))

(defmethod glfw:mouse-button-changed ((window vy-window) button action modifiers)
  (when (eq button :left)
    (setf (mouse-down-p window) (eq action :press)))

  (setf (ui-needs-redraw window) t))

(defmethod glfw:mouse-scrolled ((window vy-window) x-offset y-offset)
  (incf (mouse-scroll-x window) (coerce x-offset 'single-float))
  (incf (mouse-scroll-y window) (coerce y-offset 'single-float))
  (setf (ui-needs-redraw window) t))

(defmethod glfw:key-changed ((window vy-window) key scancode action modifiers)
  (when (or (eq action :press)
            (eq action :repeat))
    (push (list key modifiers) (key-events window)))
  (setf (ui-needs-redraw window) t))

(defmethod glfw:window-resized ((window vy-window) width height)
  ;; (log:info "Window resize: ~Ax~A" width height)
  (setf (ui-needs-redraw window) t))
