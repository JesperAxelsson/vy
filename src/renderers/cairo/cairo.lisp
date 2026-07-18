(in-package #:vy.renderer)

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
   (texture :initform nil     :accessor cr-texture)
   (pbo     :initform nil     :accessor cr-pbo)

   ))

(defmethod initialize-instance :after ((renderer cairo-renderer) &key width height)
  (declare (ignore width height))
  ;; (log:info "Init renderer ~A ~Ax~A" (cr-name renderer) width height)
  
  ;; (setf (cr-surface renderer) (cairo:create-image-surface :argb32 width height))
  ;; (setf (cr-context renderer) (cairo:create-context (cr-surface renderer)))
  )

(defmethod resize :after ((renderer cairo-renderer) log-w log-h phys-w phys-h)
  ;; (log:info "Resizing Cairo Surface to ~Ax~A" phys-w phys-h)
    
  ;; (when (cr-context renderer) (cairo:destroy (cr-context renderer)))
  ;; (when (cr-surface renderer) (cairo:destroy (cr-surface renderer)))

  ;; (setf (cr-surface renderer) (cairo:create-image-surface :argb32 phys-w phys-h))
  ;; (setf (cr-context renderer) (cairo:create-context (cr-surface renderer)))
  
  ;; 1. Generate IDs if missing
  (unless (cr-texture renderer)
    (setf (cr-texture renderer) (first (gl:gen-textures 1))))
  (unless (cr-pbo renderer)
    (setf (cr-pbo renderer) (first (gl:gen-buffers 1))))

  (gl:bind-buffer :pixel-unpack-buffer 0)
  
  ;; 2. Allocate the empty VRAM Texture
  (gl:bind-texture  :texture-2d (cr-texture renderer))
  (gl:tex-parameter :texture-2d :texture-min-filter :linear)
  (gl:tex-parameter :texture-2d :texture-mag-filter :linear)
  (gl:tex-image-2d  :texture-2d 0 :rgba8 phys-w phys-h 0 :bgra :unsigned-int-8-8-8-8-rev (cffi:null-pointer))

  ;; 3. Allocate the PBO (The DMA bridge)
  (gl:bind-buffer  :pixel-unpack-buffer (cr-pbo renderer))
  ;; :stream-draw tells the driver: "We will write to this every frame, and read it once "
  (%gl:buffer-data :pixel-unpack-buffer (* phys-w phys-h 4) (cffi:null-pointer) :stream-draw)
  (gl:bind-buffer  :pixel-unpack-buffer 0) 

  )

(defmethod cleanup (renderer)
  ;; (when (cr-context renderer) (cairo:destroy (cr-context renderer)))
  ;; (when (cr-surface renderer) (cairo:destroy (cr-surface renderer)))
  )


(defmethod render ((renderer cairo-renderer))
  (let ((w (renderer-physical-width renderer))
        (h (renderer-physical-height renderer))
        (stride (* (renderer-physical-width renderer) 4))
        )

    ;; (log:info "Start cairo render! ~Ax~A Scale ~Ax~A" w h

    (gl:bind-buffer :pixel-unpack-buffer (cr-pbo renderer))
    (let ((mapped-ptr (gl:map-buffer :pixel-unpack-buffer :write-only)))
    
      ;; === Cairo Drawing === 
      (let* ((surface (cairo:create-image-surface-for-data mapped-ptr :argb32 w h stride))
             (cairo:*context* (cairo:create-context surface))
             )
      
        ;; Setup
        (with-cairo-state
          (cairo:set-operator :clear)
          (cairo:paint))

        ;; UI
        (clear-canvas renderer '(0.39 0.58 0.93 1.0))
    
        (with-cairo-state
          (cairo:scale (renderer-scale-x renderer) 
                       (renderer-scale-y renderer))

          ;; (cairo:scale 1.0
                       ;; 1.0)
          ;; (log:info "Scale ~A ~A" (renderer-scale-x renderer) (renderer-scale-y renderer))
          ;; (log:info "=== Start draw ===")

          (with-rc (count xs ys ws hs 
                          clip-xs clip-ys clip-ws clip-hs                          
                          types payloads
                          colors draw-list)
              *render-context*
            (loop for i from 0 below count
                  for ix = (aref draw-list i) 
                  do (let ((type    (aref types ix))
                           (payload (aref payloads ix))
                           
                           (x (aref xs ix))
                           (y (aref ys ix))
                           (w (aref ws ix))
                           (h (aref hs ix))
                           
                           (cx (aref clip-xs ix))
                           (cy (aref clip-ys ix))
                           (cw (aref clip-ws ix))
                           (ch (aref clip-hs ix))

                           (color (aref colors ix)))
                              
                       (when (and (> w 0) (> h 0))
                         (with-cairo-state
                           ;; Set scissor box
                           (cairo:rectangle cx cy cw ch)
                           (cairo:clip)
                           
                           (case type
                             (:rect
                              (draw-rect renderer x y w h color))
                             (:text 
                              (draw-text renderer x y w h payload color)))
                           
                           ))))
          
            ;; (log:info "=== End draw ===")
            )

          ;; Flush
          (cairo:surface-flush surface)
        
          ;; Cleanup
          (cairo:destroy cairo:*context*)
          (cairo:destroy surface)
          )
        )
      
      ;; Unbind PBO
      (gl:unmap-buffer :pixel-unpack-buffer))

    ;; === OpenGL Texture Init === 

    
    ;; === Upload pixels to GPU

    (gl:enable :texture-2d)
    (gl:bind-texture :texture-2d (cr-texture renderer))
    (gl:tex-sub-image-2d :texture-2d 0 0 0 w h :bgra :unsigned-int-8-8-8-8-rev (cffi:null-pointer))
  
    ;; Reset pixel store state so we don't break standard OpenGL textures later
    (gl:pixel-store :unpack-row-length 0)
    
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
    (gl:end))

  (gl:disable :texture-2d))

(defmethod clear-canvas ((renderer cairo-renderer) color)
  (declare (ignore color))
  ;; (log:info "Clear canvas ~A~&" (renderer-name renderer))
  )

(defmethod draw-rect ((renderer cairo-renderer) x y width height color)
  ;; (log:info "Color ~A" color)
  (let (
        (r (/ (ldb (byte 8 24) color) 255.0))
        (g (/ (ldb (byte 8 16) color) 255.0))
        (b (/ (ldb (byte 8  8) color) 255.0))
        (a (/ (ldb (byte 8  0) color) 255.0))
        )
    (with-cairo-state
      (cairo:set-source-rgba r g b a)
      (cairo:rectangle x y width height)
      (cairo:fill-path)))
  )

(defmethod draw-text ((renderer cairo-renderer) x y w h text-payload color)
  (let* ((text      (getf text-payload :text      ""))
         (font-size (getf text-payload :font-size 16.0))
         (bold      (getf text-payload :bold      nil))
         (italic    (getf text-payload :italic    nil))
         ;; (underline (getf payload :underline nil))

         (slant  (if italic :italic :normal))
         (weight (if bold    :bold   :normal))
        
         (r (/ (ldb (byte 8 24) color) 255.0))
         (g (/ (ldb (byte 8 16) color) 255.0))
         (b (/ (ldb (byte 8  8) color) 255.0))
         (a (/ (ldb (byte 8  0) color) 255.0))
         )
    (with-cairo-state 
      (cairo:set-source-rgba r g b a)
      ;; (cairo:select-font-face "monospace" :normal :normal)
      ;; (cairo:select-font-face "Berkeley Mono" :normal :normal)
      ;; (cairo:select-font-face "TX-02" :normal :normal)
      (cairo:select-font-face "Inconsolata" slant weight)
      (cairo:set-font-size font-size)

      ;; Cairo draws from the text *baseline* (the line letters sit on).
      ;; If we draw at exactly `y`, the text renders above our bounding box.
      ;; Shifting down by 80% of the font size pushes it perfectly inside the box.
      ;; (cairo:move-to x (+ y (* font-size 0.8)))

      (let* ((char-w (* font-size 0.65))
             (line-h font-size)
             (chars-per-line (max 1 (floor w char-w)))
             (len (length text)))
      
        (loop for i from 0 below len by chars-per-line
              for line-num from 0
              do (let* ((end (min len (+ i chars-per-line)))
                        (line-str (subseq text i end))
                        (line-y (+ y (* line-num line-h) (* line-h 0.8))))
                   (cairo:move-to (ffloor x) (ffloor line-y))
                   (cairo:show-text line-str)))
        )
      )
    ))


