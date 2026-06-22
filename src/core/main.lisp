(in-package #:vy.core)

;; === Vars ===

(defun start-app (&optional (use-main-thread nil))
  "Starts the app"

  (start-engine 800 600 "Banan Vy" 
                :on-init (lambda (root)
                           (let ((btn (make-instance 'button )))
                             (build btn root)
                            
                           ;; (create-solid-widget    0.0 1400.0 200.0 200.0 #x00FF00FF :parent root :flex-grow 1.0)
                           ;; (create-solid-widget    0.0    0.0 200.0 200.0 #xFF0000FF :parent root)
                           ;; (create-solid-widget 1800.0 1400.0 200.0 100.0 #x00FFFFFF :parent root
                                                ;; :align +align-center+
                                                ;; :justify +justify-center+)
                           ;; (create-solid-widget 900.0   700.0 400.0 400.0 #xFFFF00FF :parent root)
                           ;; (create-solid-widget 1000.0  800.0 200.0 200.0 #xFF00FFFF :parent root
                                                ;; :direction +dir-col+
                                                ;; :flex-grow 1.0)

                           ))
                :use-main-thread use-main-thread)
        
          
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

