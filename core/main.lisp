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

(defclass renderer ()
  ((clear-color :initform '(0.39 0.58 0.93 1.0) :accessor renderer-clear-color)))

(defclass cairo-renderer (renderer)
  ((context :initform "cairo" :accessor cairo-context)))

;; ---

(defgeneric clear-canvas (renderer color)
  (:documentation "Clear canvas with color"))

(defgeneric draw-rect (renderer x y width height color)
  (:documentation "Draw a rectangle with size"))

(defgeneric draw-text (renderer x y text font-size color)
  (:documentation "Draw text at position"))

;; ---

(defmethod clear-canvas ((renderer cairo-renderer) color)
  (log:info "Clear canvas ~A~&" (cairo-context renderer)))

(defmethod draw-rect ((renderer cairo-renderer) x y width height color)
  (log:info "Draw rect ~A sized ~Ax~A at (~A, ~A)~&" (cairo-context renderer) width height x y))

(defmethod draw-text ((renderer cairo-renderer) x y text font-size color)
  (log:info "Draw text ~A text: ~A at (~A, ~A)~&" (cairo-context renderer) text x y))



;; === Main loop ===

(defun render (window renderer)
  "Render one frame"
  (gl:clear :color-buffer)
  (clear-canvas renderer '(0.39 0.58 0.93 1.0))
  (draw-rect renderer 20 20 200 20 '(1.0 0 0 1.0))
  (glfw:swap-buffers window)
  )

(defun run-window-loop ()
  "Run the window loop, must run on the main thread for mac os."
  (glfw:init)

  (let ((window (make-instance 'vy-window :width 800 :height 600 :title "Vy app"))
        (renderer (make-instance 'cairo-renderer)))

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
               (log:info "Start swap")
               (render window renderer)
               (setf (ui-needs-redraw window) nil))
          
             ;; Wait for events
             (glfw:poll-events :timeout t)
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