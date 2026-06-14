(in-package :vy.core)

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
   ))

(defmethod initialize-instance :after ((renderer cairo-renderer) &key width height)
  (log:info "Init renderer ~A ~Ax~A" (cr-name renderer) width height)
  (setf (cr-surface renderer) (cairo:create-image-surface :argb32 width height))
  (setf (cr-context renderer) (cairo:create-context (cr-surface renderer)))
  )

(defmethod resize :after ((renderer cairo-renderer) log-w log-h phys-w phys-h)
  (log:info "Resizing Cairo Surface to ~Ax~A" phys-w phys-h)
    
  (when (cr-context renderer) (cairo:destroy (cr-context renderer)))
  (when (cr-surface renderer) (cairo:destroy (cr-surface renderer)))

  (setf (cr-surface renderer) (cairo:create-image-surface :argb32 phys-w phys-h))
  (setf (cr-context renderer) (cairo:create-context (cr-surface renderer)))
  )

(defmethod cleanup (renderer)
  (when (cr-context renderer) (cairo:destroy (cr-context renderer)))
  (when (cr-surface renderer) (cairo:destroy (cr-surface renderer))))


(defmethod render ((renderer cairo-renderer) window)
  (let ((w (renderer-physical-width renderer))
        (h (renderer-physical-height renderer))
        (cairo:*context* (cr-context renderer)))

    (log:info "Start cairo render! ~Ax~A Scale ~Ax~A" w h
              (renderer-scale-x renderer)(renderer-scale-y renderer))

    ;; === Cairo Drawing === 
    
    ;; Setup
    (with-cairo-state
      (cairo:set-operator :clear)
      (cairo:paint))
    
    (with-cairo-state
      ;; (cairo:scale scale-x scale-y)
      (cairo:set-source-rgba 1.0 1.0 1.0 1.0)
      (cairo:rectangle 50 100 200 150)
      (cairo:fill-path)
      )


    ;; (cairo:set-source-rgba 1.0 1.0 1.0 1.0)
    ;; (cairo:rectangle 50 100 200 150)
    ;; (cairo:fill-path)
  
    ;; UI
    ;; (clear-canvas renderer '(0.39 0.58 0.93 1.0))
    
    (with-cairo-state
      (cairo:scale (renderer-scale-x renderer) 
                   (renderer-scale-y renderer))

      (draw-rect renderer 10 240 2000 200 '(1.0 0.3 1.0 1.0))
      (draw-rect renderer (- w 102) (- h 102) 100 100 '(1.0 1.0 1.0 1.0))
      (draw-rect renderer (- w 102) 2 100 100 '(1.0 1.0 1.0 1.0))
      (draw-rect renderer 2 (- h 102) 100 100 '(1.0 1.0 1.0 1.0))
      (draw-rect renderer 2 2 100 100 '(1.0 1.0 1.0 1.0))
      )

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

  ;; (log:info "Draw rect ~A sized ~Ax~A at (~A, ~A)~&" (cr-context renderer) width height x y)
  )

(defmethod draw-text ((renderer cairo-renderer) x y text font-size color)
  (log:info "Draw text ~A text: ~A at (~A, ~A)~&" (cr-context renderer) text x y))


