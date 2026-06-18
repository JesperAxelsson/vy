(in-package #:vy.core)

(defclass vy-window (glfw:window)
  ((ui-needs-redraw :initform t :accessor ui-needs-redraw)))

;; === GLFW Events ===

(defmethod glfw:mouse-entered ((window vy-window) entered)
  (setf (ui-needs-redraw window) t))


(defmethod glfw:mouse-moved ((window vy-window) xpos ypos)
  (setf (ui-needs-redraw window) t))

(defmethod glfw:mouse-button-changed ((window vy-window) button action modifiers)
  (setf (ui-needs-redraw window) t))

(defmethod glfw:key-changed ((window vy-window) key scancode action modifiers)
  (setf (ui-needs-redraw window) t))

(defmethod glfw:window-resized ((window vy-window) width height)
  (log:info "Window resize: ~Ax~A" width height)
  (setf (ui-needs-redraw window) t)
  )

