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


;; === Renderer ===

(defclass renderer ()
  ((clear-color :initform '(0.39 0.58 0.93 1.0) :accessor renderer-clear-color)))

(defgeneric render (renderer window)
  (:documentation "Render one frame"))

(defgeneric cleanup (renderer)
  (:documentation "Clean up class resources"))

(defgeneric clear-canvas (renderer color)
  (:documentation "Clear canvas with color"))

(defgeneric draw-rect (renderer x y width height color)
  (:documentation "Draw a rectangle with size"))

(defgeneric draw-text (renderer x y text font-size color)
  (:documentation "Draw text at position"))

;; --- Cairo Renderer ---

(defclass cairo-renderer (renderer)
  (
   (name :initform "cairo" :accessor cr-name)
   (context :initform nil   :accessor cr-context)
   (surface :initform nil   :accessor cr-surface)
   ))

(defmethod initialize-instance :after ((renderer cairo-renderer) &key width height)
  (log:info "Init renderer ~A ~Ax~A" (cr-name renderer) width height)
  (setf (cr-surface renderer) (cairo:create-image-surface :argb32 width height))
  (setf (cr-context renderer)  (cairo:create-context (cr-surface renderer)))
  )

(defmethod render ((renderer cairo-renderer) window)
  (log:info "Start cairo render!")
  (clear-canvas renderer '(0.39 0.58 0.93 1.0))
  (draw-rect renderer 20 20 200 20 '(1.0 0 0 1.0))
  )

(defmethod cleanup (renderer)
  (when (cr-context renderer)
    (cairo:destroy (cr-context renderer)))
  (when (cr-surface renderer)
    (cairo:destroy (cr-surface renderer))))

(defmethod clear-canvas ((renderer cairo-renderer) color)
  (log:info "Clear canvas ~A~&" (cr-context renderer)))

(defmethod draw-rect ((renderer cairo-renderer) x y width height color)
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
                     (log:info "Start swap")
                     ;; (render window renderer)
                     (gl:clear :color-buffer)
                     (render renderer window)
                     (glfw:swap-buffers window)


                     (setf (ui-needs-redraw window) nil))
          
                   ;; Wait for events
                   (glfw:poll-events :timeout t)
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
        (format t "~&Asking the main thread to spawn the window...~%")
        (trivial-main-thread:with-body-in-main-thread (:blocking nil)
          (run-window-loop)))))
