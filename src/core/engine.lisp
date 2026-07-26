(in-package #:vy.engine)


;; === Vars ===

(defclass vy-engine ()
  ((window         :initform nil       :accessor engine-window   :initarg :window)
   (renderer       :initform nil       :accessor engine-renderer :initarg :renderer)
   (running-p      :initform t         :accessor engine-running-p)
   (root-component :initform nil       :accessor engine-root-component)

   (hover-widget   :initform +null-id+ :accessor engine-hover)
   (focused-widget :initform nil       :accessor engine-focus)
   (state-widget   :initform nil       :accessor engine-state)

   ;; User ui callback in two parts to support hotreloading
   (init-fn-sym    :initform nil       :accessor engine-init-fn-sym :initarg :init-fn-sym)
   (init-fn-ptr    :initform nil       :accessor engine-init-fn-ptr :initarg :init-fn-ptr)
   ))

(defvar *engine* nil)


;; === Implementation ===



(defun update-ui-layout (root window-width window-height)
  ;; (log:info "Update ui! ~Ax~A ~%" (float window-width) (float window-height))
  (measure-tree root)
  (arrange-tree root 0.0 0.0 (float window-width) (float window-height))
  (transform-and-clip-tree root
                           0.0 0.0
                           0.0 0.0
                           (float window-width) (float window-height))

  )

(defun render-engine-frame (window renderer)
  "Handles resize detection and visual rendering."
  (let ((log-w (glfw:width  window))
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

       (with-stopwatch "Draw"
         (vy.render-context:sort-draw-list)
         (gl:clear :color-buffer)
         (render renderer))

       (with-stopwatch "Swap"
         (glfw:swap-buffers window))

       (setf (ui-needs-redraw window) nil))
      (_ (log:error "Framebuffer size returned an unexpected format!")))))

(defun lookup-component-by-widget (widget-id)
  (when (and (not (null widget-id)) (not  (null-id-p widget-id)))
    (with-widget widget-id
      (when-let* ((comp-id (valid-id-p %component-id)))
        (lookup-component *component-registry* comp-id)
        ))))

(defun process-mouse-hover (engine mouse-x mouse-y)
  (let* ((root-comp (engine-root-component engine))
         (new-id (if root-comp
                     (hit-test-tree (root-widget root-comp) mouse-x mouse-y)
                     +null-id+))
         (old-id (engine-hover engine)))

    (unless (eql new-id old-id)
      ;; First old mouse leave event
      (when-let ((comp (lookup-component-by-widget old-id)))
        (handle-ui-event comp :mouse-leave))

      ;; Then the new mouse enter event
      (when-let ((comp (lookup-component-by-widget new-id)))
        (handle-ui-event comp :mouse-enter)))

    (setf (engine-hover engine) new-id)))


(defun engine-tick (engine)
  "Executes one complete frame of the pipeline"
  ;; Hot reloading!
  (when-let ((fn-sym (engine-init-fn-sym engine)))
    (let ((current-ptr (fdefinition fn-sym)))
      (when (not (eq current-ptr (engine-init-fn-ptr engine)))
        (log:info "Loading new ui layout ~A!" fn-sym)

        ;; Update engine pointer
        (setf (engine-init-fn-ptr engine) current-ptr)
        (load-app engine current-ptr)
        )))

  (let* ((win   (engine-window   engine))
         (ren   (engine-renderer engine))
         (mx (mouse-x      win))
         (my (mouse-y      win))
         (md (mouse-down-p win))
         (state (engine-state    engine))
         (new-hover (process-mouse-hover engine mx my))
         (scroll-x (mouse-scroll-x win))
         (scroll-y (mouse-scroll-y win))
         )

    (when-let* ((root-component (engine-root-component engine))
                (root-widget    (root-widget           root-component)))

      ;; UI stuff

      ;; Mouse events
      (when (and state (not md))
        (when-let ((comp (lookup-component-by-widget new-hover)))
          (handle-ui-event comp :mouse-up)))

      (when (and (not state) md)
        ;; Remove focused flag from old widget
        (let ((old-focus (engine-focus engine)))
          (when (valid-id-p old-focus)
            (with-widget old-focus
              (log:info "Clear focus ~A" old-focus)
              (remove-state +state-focused+))))

        ;; Steal focus!
        (setf (engine-focus engine) new-hover)

        ;; Add focused flag to widget
        (when (valid-id-p new-hover)
          (with-widget new-hover
            (log:info "Get focus ~A" new-hover)
            (add-state +state-focused+)))

        (when-let ((comp (lookup-component-by-widget new-hover)))
          (handle-ui-event comp :mouse-down)))

      ;; (log:info "Scroll before: ~A x ~A" scroll-y (not (zerop scroll-y)))

      ;; Scroll handling
      (when (or (not (zerop scroll-x)) (not (zerop scroll-y)))
        (when-let ((comp (lookup-component-by-widget new-hover)))
          (handle-ui-event comp :scroll :dx scroll-x :dy scroll-y)))

      ;; Route Keyboard Events
      (when-let ((keys (reverse (key-events win)))
                 (comp (lookup-component-by-widget (engine-focus engine))))
        (dolist (key-evt keys)
          (destructuring-bind (key mods) key-evt
            (handle-ui-event comp :key-down :key key :modifiers mods))))

      ;; Reset state
      (setf (key-events win) nil)
      (setf (engine-state engine) md)
      (setf (mouse-scroll-x win) 0.0
            (mouse-scroll-y win) 0.0)

      ;; Layout and drawing

      (when (ui-needs-redraw win)
        (setf (ui-needs-redraw win) nil)

        (when-let* ((render-start (get-internal-real-time)))
          (progn
            ;; Component commit
            (sync-all-widgets root-component)

            ;; Layout Pass
            (update-ui-layout root-widget
                              (renderer-logical-width  ren)
                              (renderer-logical-height ren))

            ;; Sync to renderer
            (sync-widgets-to-renderer)
            (render-engine-frame win ren)

            (let* ((render-end (get-internal-real-time))
                   (render-ms (* 1000.0 (/ (float (- render-end render-start))))))
              (log:trace "PURE RENDER TIME: ~,2F ms" render-ms))))
        ))))



(defun run-window-loop (engine)
  "Run the window loop, must run on the main thread for mac os."

  (let ((window (engine-window engine))
        (renderer (engine-renderer engine))
        (frame-start (get-internal-real-time))
        (target-frame-time (float (/ 1.0 60.0))))

    ;; (log:info "Renderer and window setup")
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

                   (restart-case
                       (handler-bind ((error (lambda (e)
                                               (invoke-debugger e))))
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
                               (sleep sleep-time)))))

                     (skip-frame ()
                       :report "Vy: Skip this frame and keep the UI loop running"
                       (log:warn "Frame skipped via restart."))
                     (abort-engine ()
                       :report "Vy: Stop the engine and cleanly shutdown GLFW"
                       (setf (engine-running-p engine) nil)))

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
       ))))


(defun start-engine (width height title &key on-init (use-main-thread t))
  "Bootstraps the engine, arenas and window then hands off the to the main thread to keep the repl responsive."
  (if *engine* (log:error "The engine is already running!")
      (progn
        (flet ((engine-bootstrap-and-run ()
                 (log:info "Starting Engine...")

                 ;; Init GLFW
                 (glfw:init)

                 (unwind-protect-case ()
                     (progn
                       (setf *widget-context* (create-widget-context)
                             *render-context* (create-render-context)
                             *component-registry* (make-instance 'component-registry)
                             )

                       (let ((window   (make-instance 'vy-window :width width :height height :title title))
                             (renderer (make-instance 'vy.renderer::cairo-renderer :width width :height height))
                             )

                         (setf *engine* (make-instance 'vy-engine :window window :renderer renderer))
                         (setf (engine-init-fn-sym *engine*) on-init)

                         ;; Run the main loop
                         (run-window-loop *engine*)
                         ))


                   (:normal
                    (log:info "Window is exiting gracefully"))

                   (:abort
                    (log:error "Vy Window crash detected!"))

                   (:always
                    ;; Cleanup
                    (log:info "Engine shutting down...")
                    (glfw:shutdown)
                    (setf *engine* nil))
                   )
                 ))


          (if use-main-thread
              (trivial-main-thread:with-body-in-main-thread (:blocking nil)
                (engine-bootstrap-and-run))
              (engine-bootstrap-and-run)))
        )))


(defun load-app (engine app-builder-fn)
  "Loads view from function"

  (clrhash *state-cache*)
  (when-let ((old-app (engine-root-component engine)))
    (snapshot-state old-app))

  ;; Wipe the DOD memory
  (vy.render-context:reset-render-context *render-context*)
  (vy.widget-context:reset-widget-context *widget-context*)

  ;; Wipe the Engine interaction state
  (setf (engine-hover engine) +null-id+
        (engine-focus engine) +null-id+)

  (let ((app (funcall app-builder-fn)))
    (hydrate-state app)
    (build app +null-id+)

    (setf (engine-root-component engine) app)
    (setf (ui-needs-redraw (engine-window engine)) t)))

(defun force-cleanup ()
  (log:info "Forcefully shutting down GLFW...")
  (ignore-errors (glfw:shutdown))
  (setf *engine* nil))

;; (force-cleanup)
