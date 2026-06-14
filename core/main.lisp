(in-package :vy.core)

(defvar *app-running* nil)

(defun run-window-loop ()
  "Run the window loop, must run on the main thread for mac os."
  (glfw:init)

  (let ((window (make-instance 'glfw:window :width 800 :height 600 :title "Vy app")))
    (setf *app-running* t)

    ;; Event loop
    (loop until (glfw:should-close-p window)
          do
             (glfw:swap-buffers window)
             (glfw:poll-events))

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