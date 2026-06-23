(in-package #:vy.core)

;; === Vars ===

(defun start-app (&optional (use-main-thread nil))
  "Starts the app"

  (start-engine 800 600 "Banan Vy" 
                :on-init (lambda (root)
                           (let* ((btn     (make-instance 'button))
                                  (switch  (make-instance 'toggle-switch ))
                                  (switch2 (make-instance 'toggle-switch ))
                                  (panel   (make-instance 'container
                                                          :bg-color #x333333FF 
                                                          :width  400.0
                                                          :height 300.0
                                                          :children (list switch btn switch2))))
                             (build panel root)
                             ))
                :use-main-thread use-main-thread)
        
          
  (format t "Created ~A widgets ~%" (vy.widget-context::wc-count *widget-context*))

  )
