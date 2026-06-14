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
  (log:info "Window resize: ~Ax~A" width height)
  (setf (ui-needs-redraw window) t)
  )


;; === Renderer ===

(defclass renderer ()
  ((clear-color :initform '(0.39 0.58 0.93 1.0) :accessor renderer-clear-color))

  )

(defgeneric render (renderer window scale-x scale-y)
  (:documentation "Render one frame"))

(defgeneric resize (renderer new-width new-height)
  (:documentation "Resize renderer size"))

(defgeneric cleanup (renderer)
  (:documentation "Clean up class resources"))

(defgeneric clear-canvas (renderer color)
  (:documentation "Clear canvas with color"))

(defgeneric draw-rect (renderer x y width height color)
  (:documentation "Draw a rectangle with size"))

(defgeneric draw-text (renderer x y text font-size color)
  (:documentation "Draw text at position"))

;; --- Cairo Renderer ---

(defmacro with-cairo-state (&body body)
  "Executes BODY within cairo:save / cairo:restore block."
  `(progn 
     (cairo:save)
     (unwind-protect
          (progn ,@body)
       (cairo:restore))))

(defclass cairo-renderer (renderer)
  (
   (name    :initform "cairo" :accessor cr-name)
   (context :initform nil     :accessor cr-context)
   (surface :initform nil     :accessor cr-surface)
   (texture :initform nil     :accessor cr-texture)
   (width   :initform 800     :accessor cr-width)
   (height  :initform 600     :accessor cr-height)

   ))

(defmethod initialize-instance :after ((renderer cairo-renderer) &key width height)
  (log:info "Init renderer ~A ~Ax~A" (cr-name renderer) width height)
  (setf (cr-width renderer)   width)
  (setf (cr-height renderer)  height)
  (setf (cr-surface renderer) (cairo:create-image-surface :argb32 width height))
  (setf (cr-context renderer) (cairo:create-context (cr-surface renderer)))
  )

(defmethod resize ((renderer cairo-renderer) new-width new-height)
  (when (or (/= new-width  (cr-width renderer))
            (/= new-height (cr-height renderer)))
    (log:info "Resizing Cairo Surface to ~Ax~A" new-width new-height)
    
    (when (cr-context renderer) (cairo:destroy (cr-context renderer)))
    (when (cr-surface renderer) (cairo:destroy (cr-surface renderer)))

    (setf (cr-width  renderer) new-width)
    (setf (cr-height renderer) new-height)

    (setf (cr-surface renderer) (cairo:create-image-surface :argb32 new-width new-height))
    (setf (cr-context renderer) (cairo:create-context (cr-surface renderer)))
    ))

(defmethod cleanup (renderer)
  (when (cr-context renderer) (cairo:destroy (cr-context renderer)))
  (when (cr-surface renderer) (cairo:destroy (cr-surface renderer))))


(defmethod render ((renderer cairo-renderer) window scale-x scale-y)

  (let ((w (cr-width renderer))
        (h (cr-height renderer))
        (cairo:*context* (cr-context renderer)))

    (log:info "Start cairo render! ~Ax~A" w h)

    ;; === Cairo Drawing === 
    
    ;; Setup
    (with-cairo-state
      (cairo:set-operator :clear)
      (cairo:paint))
    
    (with-cairo-state
      (cairo:scale scale-x scale-y)
      (cairo:set-source-rgba 1.0 1.0 1.0 1.0)
      (cairo:rectangle 50 100 200 150)
      (cairo:fill-path)
      )


    ;; (cairo:set-source-rgba 1.0 1.0 1.0 1.0)
    ;; (cairo:rectangle 50 100 200 150)
    ;; (cairo:fill-path)
  
    ;; UI
    ;; (clear-canvas renderer '(0.39 0.58 0.93 1.0))
    (draw-rect renderer 40 240 200 200 '(1.0 1.0 1.0 1.0))
    (draw-rect renderer (- w 102) (- h 102) 100 100 '(1.0 1.0 1.0 1.0))
    (draw-rect renderer (- w 102) 2 100 100 '(1.0 1.0 1.0 1.0))
    (draw-rect renderer 2 (- h 102) 100 100 '(1.0 1.0 1.0 1.0))
    (draw-rect renderer 2 2 100 100 '(1.0 1.0 1.0 1.0))





    ;; Flush
    (cairo:surface-flush (cr-surface renderer))

    ;; === OpenGL Texture Init === 

    (unless (cr-texture renderer)
      (setf (cr-texture renderer) (first (gl:gen-textures 1)))
      (gl:bind-texture :texture-2d (cr-texture renderer))
      (gl:tex-parameter :texture-2d :texture-min-filter :linear)
      (gl:tex-parameter :texture-2d :texture-mag-filter :linear))
    
    ;; === Upload pixels to GPU

    (gl:enable :texture-2d)
    (gl:bind-texture :texture-2d (cr-texture renderer))

    (let ((data-ptr (cairo:image-surface-get-data (cr-surface renderer))))
      (gl:tex-image-2d :texture-2d 0 :rgba w h 0 :bgra :unsigned-byte data-ptr)

  
      ;; === Draw to screen ===

      (gl:matrix-mode :projection)
      (gl:load-identity)
      (gl:ortho 0 w h 0 -1 1)
      (gl:matrix-mode :modelview)
      (gl:load-identity)

      (gl:begin :quads)
      (gl:tex-coord 0 0) (gl:vertex 0 0)
      (gl:tex-coord 1 0) (gl:vertex w 0)
      (gl:tex-coord 1 1) (gl:vertex w h)
      (gl:tex-coord 0 1) (gl:vertex 0 h)
      (gl:end)

      (gl:disable :texture-2d))
    ))

(defmethod clear-canvas ((renderer cairo-renderer) color)
  (log:info "Clear canvas ~A~&" (cr-context renderer)))

(defmethod draw-rect ((renderer cairo-renderer) x y width height color)
  (with-cairo-state
    (cairo:set-source-rgba 1.0 1.0 1.0 1.0)
    (cairo:rectangle x y width height)
    (cairo:fill-path))

  (log:info "Draw rect ~A sized ~Ax~A at (~A, ~A)~&" (cr-context renderer) width height x y))

(defmethod draw-text ((renderer cairo-renderer) x y text font-size color)
  (log:info "Draw text ~A text: ~A at (~A, ~A)~&" (cr-context renderer) text x y))



;; === Main loop ===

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
          
                   ;; Wait for events
                   (glfw:poll-events :timeout t))
          )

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
