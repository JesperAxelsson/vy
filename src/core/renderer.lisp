(in-package :vy.core)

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

