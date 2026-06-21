(in-package #:vy.core)

;; === Vars ===

(defvar *app-running* nil)

(defvar *root-widget* +null-id+)


(defun update-ui-layout (window-width window-height)
  (log:info "Update ui! ~Ax~A ~%" (float window-width) (float window-height))
  (measure-tree *root-widget*)
  (arrange-tree *root-widget* 0.0 0.0 (float window-width) (float window-height))
  )

;; === Main loop ===

(defparameter *stopwatch-enabled* nil)

(defmacro with-stopwatch (name &body body)
  (with-gensyms (start end)
    `(if *stopwatch-enabled* 
         (let ((,start (get-internal-real-time)))
           (multiple-value-prog1 (progn ,@body)
             (let* ((,end (get-internal-real-time))
                    (ms (* 1000.0 (/ (float (- ,end ,start)) internal-time-units-per-second))))
               (log:info "~A took ~,2F ms" ,name ms))))
         (multiple-value-prog1 (progn ,@body)))))

(defun render-frame (window renderer)
  (let ((log-w (glfw:width window))
        (log-h (glfw:height window)))

    (match (glfw:framebuffer-size window)
      ((list phys-w phys-h)
                       
       ;; (log:info "Val: ~Ax~A ~Ax~A ~A" log-w log-h phys-w phys-h (glfw:content-scale window))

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

(defun run-window-loop ()
  "Run the window loop, must run on the main thread for mac os."
  
  (log:info "Starting app")

  (glfw:init)

  (log:info "Init done")

  (let ((window (make-instance 'vy-window :width 800 :height 600 :title "Vy app"))
        (renderer (make-instance 'vy.renderer::cairo-renderer :width 800 :height 600))
        (frame-start (get-internal-real-time))
        (target-frame-time (float (/ 1.0 60.0))))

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
                
                   (setf frame-start (get-internal-real-time))

                   ;; Only rerender when needed
                   (when (ui-needs-redraw window)
                     
                     (let ((render-start (get-internal-real-time)))
                       (update-ui-layout (renderer-logical-width  renderer)
                                         (renderer-logical-height renderer))


                       (sync-widgets-to-renderer)
                       
                       (render-frame window renderer)

                       (let* ((render-end (get-internal-real-time))
                              (render-ms (* 1000.0 (/ (float (- render-end render-start)) 
                                                      internal-time-units-per-second))))
                         (log:info "PURE RENDER TIME: ~A ms" render-ms)))
                     )
                     
                   ;; Wait for events
                   (glfw:poll-events :timeout t)
                
                   ;; Sleep a bit so we don't spin the cpu
                   (let* ((frame-time (float (- (get-internal-real-time) frame-start)))
                          (sleep-time (- target-frame-time
                                         (/ frame-time
                                            internal-time-units-per-second))))
                     
                     
                     ;; (log:info "Sleep ~A ~A ~A" sleep-time (/ frame-time internal-time-units-per-second) target-frame-time)

                     (when (plusp sleep-time) 
                       (sleep sleep-time)))
                
                ))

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
        
        (setf *widget-context* (create-widget-context)
              *render-context* (create-render-context))
              
          
        ;: Initialize the ui engine
        (setf *root-widget* (create-solid-widget 0.0 0.0 1800.0 600.0 (pack-color 255 128 128 255)
                                                 :direction +dir-row+
                                                 :flex-grow 1.0))
        ;; (make-layout-mask *root-widget* +dir-absolute+)
        
        ;; (create-solid-widget    0.0 1400.0 200.0 200.0 #x00FF00FF :parent *root-widget* :flex-grow 1.0)
        (create-solid-widget    0.0    0.0 200.0 200.0 #xFF0000FF :parent *root-widget*)
        (create-solid-widget 1800.0 1400.0 200.0 200.0 #x00FFFFFF :parent *root-widget*)
        ;; (create-solid-widget 900.0   700.0 400.0 400.0 #xFFFF00FF :parent *root-widget*)
        (create-solid-widget 1000.0  800.0 200.0 200.0 #xFF00FFFF :parent *root-widget*
                             :direction +dir-col+
                             :flex-grow 1.0)
          
        (format t "Created ~A widgets ~%" (vy.widget::wc-count *widget-context*))


        (format t "~&Asking the main thread to spawn the window...~%")
        (trivial-main-thread:with-body-in-main-thread (:blocking nil)
          (run-window-loop))
        ;; (run-window-loop)
        )))

(defun test-widgets ()
(let* (
       (parent-1 (create-solid-widget    0.0    0.0 100.0 101.0 #xFF0000FF :direction +dir-row+))
       (parent-2 (create-solid-widget 1800.0    0.0 200.0 201.0 #x00FF00FF :parent parent-1))
       (parent-3 (create-solid-widget    0.0 1400.0 300.0 301.0 #x00FF00FF :parent parent-1))
       ;; ( parent-4 (create-solid-widget 1800.0 1400.0 200.0 200.0 #x00FFFFFF))
       ;; ( parent-5 (create-solid-widget 900.0   700.0 400.0 400.0 #xFFFF00FF))
       ;; ( parent-6 (create-solid-widget 1000.0  800.0 200.0 200.0 #xFF00FFFF))
       )
  ;; (declare (ignore parent-2))
    
  ;; (create-solid-widget    0.0 1400.0 300.0 300.0 #x00FF00FF :parent parent-1)
  (format t "Id 1 ~A~%" (format-id parent-1))
  (format t "Id 2 ~A child ~A~%" (format-id parent-2) (format-id parent-1))
  (format t "Id 3 ~A child ~A~%" (format-id parent-3) (format-id parent-1))

  parent-1))


(defun clear-ui ()
  "Wipes all widgets from the screen except the root canvas"
  (with-wc (id-map dirty-p first-child-ids) *widget-context*
    (when-let ((r-idx (slot-lookup id-map *root-widget*)))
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

