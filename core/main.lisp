(in-package :vy.core)

;; === Vars ===

(defvar *app-running* nil)

;; === Window Class ===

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
  (setf (ui-needs-redraw window) t))



;; === Main loop ===

(defun run-window-loop ()
  "Run the window loop, must run on the main thread for mac os."
  (glfw:init)

  (let ((window (make-instance 'vy-window :width 800 :height 600 :title "Vy app")))

    ;; Setup
    (setf *app-running* t)
    (gl:clear-color 0.39 0.58 0.93 1.0)
    (setf (glfw:swap-interval window) 1)


    (log:info "Starting app")

    ;; Event loop
    (loop until (glfw:should-close-p window)
          do
          ;; Only rerender when needed
             (when (ui-needs-redraw window)
               (gl:clear :color-buffer)
               (glfw:swap-buffers window)
               (log:info "render")
               (setf (ui-needs-redraw window) nil))
          
             ;; Wait for events
             (glfw:poll-events :timeout t)
             ;; (org.shirakumo.fraf.glfw.cffi:wait-events)

             ;; (setf ui-needs-redraw t)
             ;; (setf (ui-needs-redraw window) nil))

          )

    ;; Cleanup
    (setf *app-running* nil)
    (glfw:destroy window)
    (glfw:shutdown)))


(defun start-app ()
  "Starts the app"
  (if *app-running* 
      (log:error "The application is already running")
      (progn 
        (format t "~&Asking the main thread to spawn the window...~%")
        (trivial-main-thread:with-body-in-main-thread (:blocking nil)
          (run-window-loop)))))