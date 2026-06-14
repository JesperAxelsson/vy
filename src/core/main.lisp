(in-package :vy.core)

;; === Vars ===

(defvar *app-running* nil)

;; === Main loop ===

(defun render-frame (window renderer)
  (let ((log-w (glfw:width window))
        (log-h (glfw:height window)))

    (match (glfw:framebuffer-size window)
      ((list fb-w fb-h)
       (let ((scale-x (float (/ fb-w log-w)))
             (scale-y (float (/ fb-h log-h))))
                       
         (log:info "Val: ~Ax~A ~A" scale-x scale-y (glfw:content-scale window))

         ;; Handle resize
         (resize renderer fb-w fb-h)
         (gl:viewport 0 0 fb-w fb-h)
                       
         (gl:clear :color-buffer)

         (handler-case
             (render renderer window scale-x scale-y)
           (error (e)
             (log:error "Render got error: ~A" e)))
                     
         (glfw:swap-buffers window)
         (setf (ui-needs-redraw window) nil)))
      (_ (log:error "Framebuffer size returned an unexpected format!")))))

(defun run-window-loop ()
  "Run the window loop, must run on the main thread for mac os."
  
  (log:info "Starting app")

  (glfw:init)

  (log:info "Init done")

  (let ((window (make-instance 'vy-window :width 800 :height 600 :title "Vy app"))
        (renderer (make-instance 'cairo-renderer :width 800 :height 600)))

    (log:info "Renderer and window setup")
    (unwind-protect-case ()
        (progn 
          ;; Setup
          (setf *app-running* t)
          (gl:clear-color 0.39 0.58 0.93 1.0)
          (setf (glfw:swap-interval window) 1)

          ;; Event loop
          (loop until (glfw:should-close-p window)
                do
                ;; Only rerender when needed
                   (when (ui-needs-redraw window)
                     (render-frame window renderer))
          
                   ;; Wait for events
                   (glfw:poll-events :timeout t)))

      (:normal
       (log:info "Window is exiting gracefully"))
      
      (:abort
       (log:error "Vy Window crash detected!"))
      
      (:always
       ;; Cleanup
       (when renderer
         (cleanup renderer))
       (glfw:destroy window)
       (glfw:shutdown)
       (setf *app-running* nil)))))


(defun start-app ()
  "Starts the app"
  (if *app-running* 
      (log:error "The application is already running")
      (progn 
        (format t "~&Asking the main thread to spawn the window...~%")
        (trivial-main-thread:with-body-in-main-thread (:blocking nil)
          (run-window-loop)))))
