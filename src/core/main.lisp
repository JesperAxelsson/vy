(in-package #:vy.core)

;; === Vars ===

(defun start-app ()
  "Starts the app"

  (start-engine 800 600 "Banan Vy" 
                :on-init (lambda (root)
                           ;; (create-solid-widget    0.0 1400.0 200.0 200.0 #x00FF00FF :parent root :flex-grow 1.0)
                           (create-solid-widget    0.0    0.0 200.0 200.0 #xFF0000FF :parent root)
                           (create-solid-widget 1800.0 1400.0 200.0 200.0 #x00FFFFFF :parent root)
                           ;; (create-solid-widget 900.0   700.0 400.0 400.0 #xFFFF00FF :parent root)
                           (create-solid-widget 1000.0  800.0 200.0 200.0 #xFF00FFFF :parent root
                                                :direction +dir-col+
                                                :flex-grow 1.0)

                           )
                :use-main-thread nil)
        
          
  (format t "Created ~A widgets ~%" (vy.widget::wc-count *widget-context*))

  )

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

