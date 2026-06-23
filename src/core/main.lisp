(in-package #:vy.core)

;; === Vars ===

(defun start-app (&optional (use-main-thread nil))
  "Starts the app"

  (start-engine 800 600 "Banan Vy" 
                :on-init (lambda (root)
                           (let (
                                 ;; (btn (make-instance 'button ))
                                 (switch (make-instance 'toggle-switch ))

                                 )
                             ;; (build btn root)
                             (build switch root)

                             ))
                :use-main-thread use-main-thread)
        
          
  (format t "Created ~A widgets ~%" (vy.widget-context::wc-count *widget-context*))

  )
