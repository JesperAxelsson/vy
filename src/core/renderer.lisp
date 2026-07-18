(in-package #:vy.renderer)

;; === Renderer ===

(defclass renderer ()
  ((name            :initform "generic"             :accessor renderer-name)
   (clear-color     :initform '(0.39 0.58 0.93 1.0) :accessor renderer-clear-color)
   (logical-width   :initform 800                   :accessor renderer-logical-width)
   (logical-height  :initform 600                   :accessor renderer-logical-height)
   (physical-width  :initform 800                   :accessor renderer-physical-width)
   (physical-height :initform 600                   :accessor renderer-physical-height)
   (scale-x         :initform 1.0                   :accessor renderer-scale-x)
   (scale-y         :initform 1.0                   :accessor renderer-scale-y)
   ))

(defgeneric render (renderer)
  (:documentation "Render one frame"))

(defgeneric resize (renderer log-w log-h phys-w phys-h)
  (:documentation "Resize renderer size"))

(defgeneric cleanup (renderer)
  (:documentation "Clean up class resources"))

(defgeneric clear-canvas (renderer color)
  (:documentation "Clear canvas with color"))

(defgeneric draw-rect (renderer x y width height color)
  (:documentation "Draw a rectangle with size"))

(defgeneric draw-text (renderer x y width height text-payload color)
  (:documentation "Draw text at position"))


;; Base implementations

(defmethod resize ((renderer renderer) log-w log-h phys-w phys-h)
  ;; (log:info "Resizing Renderer Surface to ~Ax~A" phys-w phys-h)
    
  (setf (renderer-logical-width  renderer)  log-w)
  (setf (renderer-logical-height renderer)  log-h)

  (setf (renderer-physical-width  renderer) phys-w)
  (setf (renderer-physical-height renderer) phys-h)
    
  (setf (renderer-scale-x renderer) (float (/ phys-w log-w)))
  (setf (renderer-scale-y renderer) (float (/ phys-h log-h)))
  )

