(in-package #:vy.engine)


;; === Vars ===

(defclass vy-engine ()
  ((window      :initarg :window    :accessor engine-window)
   (renderer    :initarg :renderer  :accessor engine-renderer)
   (root-widget :initarg +null-id+  :accessor engine-root)
   (running-p   :initarg t          :accessor engine-running-p)
   ))

(defvar *engine* nil)


;; === Implementation ===



(defun update-ui-layout (root window-width window-height)
  (log:info "Update ui! ~Ax~A ~%" (float window-width) (float window-height))
  (measure-tree root)
  (arrange-tree root 0.0 0.0 (float window-width) (float window-height))
  )

(defun render-engine-frame (window renderer)
  "Handles resize detection and visual rendering."
  (let ((log-w (glfw:width window))
        (log-h (glfw:height window)))

    (match (glfw:framebuffer-size window)
      ((list phys-w phys-h)

       ;; Handle resize
       (when (or (/= log-w (renderer-logical-width renderer))
                 (/= log-h (renderer-logical-height renderer))
                 (/= phys-w (renderer-physical-width renderer))
                 (/= phys-h (renderer-physical-height renderer)))


         (with-stopwatch "Window resize"
           (resize renderer log-w log-h phys-w phys-h))
         (gl:viewport 0 0 phys-w phys-h))

       (handler-case
           (with-stopwatch "Draw"
             (vy.render-context:sort-draw-list)
             (gl:clear :color-buffer)
             (render renderer)
             ;; (log:info "GPU: ~A" (gl:get-string :renderer))
             )
         (error (e)
           (log:error "Render got error: ~A" e)))
                     
       (with-stopwatch "Swap"
         (glfw:swap-buffers window))
       
       (setf (ui-needs-redraw window) nil))
      (_ (log:error "Framebuffer size returned an unexpected format!")))))


(defun engine-tick (engine)
  "Executes one complete frame of the pipeline"
  (let* ((win  (engine-window   engine))
         (ren  (engine-renderer engine))
         (root (engine-root     engine))
         ;; (needs-layout (ui-needs-redraw win))
         )
    
    (hit-test-tree root (mouse-x win) (mouse-y win) (mouse-down-p win))

    (when (ui-needs-redraw win)
      (let ((render-start (get-internal-real-time)))
        
        ;; Layout Pass
        (update-ui-layout (engine-root engine)
                          (renderer-logical-width  ren)
                          (renderer-logical-height ren))

        (sync-widgets-to-renderer)

        (render-engine-frame win ren)

        (let* ((render-end (get-internal-real-time))
               (render-ms (* 1000.0 (/ (float (- render-end render-start))))))
          (log:info "PURE RENDER TIME: ~,2F ms" render-ms))
        ))
    ))


(defun run-window-loop (engine)
  "Run the window loop, must run on the main thread for mac os."

  ;; (glfw:init)

  (let ((window (engine-window engine))
        (renderer (engine-renderer engine))
        (frame-start (get-internal-real-time))
        (target-frame-time (float (/ 1.0 60.0))))

    (log:info "Renderer and window setup")
    (unwind-protect-case ()
        (progn 

          (gl:clear-color 0.39 0.58 0.93 1.0)
          (setf (glfw:swap-interval window) 1)

          ;; Mark engine as started
          (setf (engine-running-p engine) t)

          ;; Event loop
          (loop until (or (not (engine-running-p engine))
                          (glfw:should-close-p window))
                do
                   (progn 
                     (setf frame-start (get-internal-real-time))

                     (engine-tick engine)
                
                     ;; Wait for events
                     (glfw:poll-events :timeout t)
                
                     ;; Sleep a bit so we don't spin the cpu
                     (let* ((frame-time (float (- (get-internal-real-time) frame-start)))
                            (sleep-time (- target-frame-time
                                           (/ frame-time internal-time-units-per-second))))
                       
                       (when (plusp sleep-time) 
                         (sleep sleep-time))))
                
                ))

      (:normal
       (log:info "Window is exiting gracefully"))
      
      (:abort
       (log:error "Vy Window crash detected!"))

      (:always
       ;; Cleanup
       (log:info "Engine shutting down...")
       (when renderer
         (cleanup renderer))
       (glfw:destroy window)
       (glfw:shutdown)
       (setf *engine* nil)))))


(defun start-engine (width height title &key on-init (use-main-thread t))
  "Bootstraps the engine, arenas and window then hands off the to the main thread to keep the repl responsive."
  (if *engine* (log:error "The engine is already running!")
      (progn 
        (flet ((engine-bootstrap-and-run ()
                 (log:info "Starting Engine...")
                 
                 ;; Init GLFW
                 (glfw:init)
        
                 (setf *widget-context* (create-widget-context)
                       *render-context* (create-render-context)
                       )
              
                 (let ((window (make-instance 'vy-window :width width :height height :title title))
                       (renderer (make-instance 'vy.renderer::cairo-renderer :width width :height height))
                       (*component-registry* (make-instance 'component-registry))
                       )

                   (setf *engine* (make-instance 'vy-engine :window window :renderer renderer ))

                   (setf (engine-root *engine*)
                         (create-solid-widget 0.0 0.0 (float width) (float height) (pack-color 12 12 12 255)
                                              :direction +dir-row+
                                              :flex-grow 1.0))

                   (when on-init
                     (funcall on-init (engine-root *engine*)))
                   
                   (run-window-loop *engine*)
                   ))) 
          
          (if use-main-thread
              (trivial-main-thread:with-body-in-main-thread (:blocking nil)
                (engine-bootstrap-and-run))
              (engine-bootstrap-and-run)))
        )))



(defun clear-ui (engine)
  "Wipes all widgets from the screen except the root canvas"
  (with-wc (id-map dirty-p first-child-ids) *widget-context*
    (when-let ((r-idx (slot-lookup id-map (engine-root engine))))
      (setf (aref dirty-p r-idx) t)
      (format t "Dood")

      (loop for child-id = (aref first-child-ids r-idx)
            while (/= child-id +null-id+)
            do (widget-remove child-id))
      )))


(defun print-state ()
  (format t "Widgets: ~A | Primitives: ~A~%" 
          (vy.widget::wc-count *widget-context*)
          (vy.render-context::rc-count *render-context*)))

