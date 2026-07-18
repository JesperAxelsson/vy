(in-package #:vy.core)

;; === Vars ===

(defun setup ()
  (let* ((btn     (make-instance 'button))
         (btn2    (make-instance 'button))
         (switch  (make-instance 'toggle-switch ))
         (switch2 (make-instance 'toggle-switch ))
         (panel   (make-instance 'col
                                 :bg-color #x334F33f2 
                                 :width  200.0
                                 :height 100.0
                                 :children (list switch btn switch2 btn2)))
         (app-root (make-instance 'window-root
                                  :width 800.0
                                  :height 600.0
                                  :children (list panel))))
    (mount app-root nil)
    )
  )

(defun start-app (&optional (use-main-thread nil))
  "Starts the app"

  (start-engine 800 600 "Banan Vy" 
                :on-init (lambda ()
                           (let ((app (setup)))
                             (build app +null-id+)
                             (root-widget app)))
                
                :use-main-thread use-main-thread)
        
          
  ;; (format t "Created ~A widgets ~%" (vy.widget-context::wc-count *widget-context*))

  )
