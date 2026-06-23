(in-package #:vy.widget-context)

;; Known events: (:sync)

(defvar *widget-callbacks* (make-hash-table :test 'eq))

;; (idx x y w h refs meta)
(defun register-widget-callback (type event callback)
  "Registers a lambda for specific widget type and event (e.g., :toggle :sync)
Expected lambda params: (idx x y w h refs meta) "
  (let ((type-map (or (gethash type *widget-callbacks*)
                      (setf (gethash type *widget-callbacks*) 
                            (make-hash-table :test 'eq)))))
    
    (setf (gethash event type-map) callback)))

(defun get-widget-callback (type event)
  "Returns the callback or Nil if none is registered."
  (let ((type-map (gethash type *widget-callbacks*)))
    (when type-map
      (gethash event type-map))))
