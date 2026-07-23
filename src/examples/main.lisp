(in-package #:vy.core)

;; === Vars ===

(defun setup ()
  (log:info "Running setup")
  (let* ((btn     (make-instance 'button :width 160.0 :height 60.0
                                 :children (list (make-instance 'label :text "Press 107"))))
         (switch  (make-instance 'toggle-switch ))
         (switch2 (make-instance 'toggle-switch ))
         (switch3 (make-instance 'toggle-switch ))
         (label   (make-instance 'label :text "This is bananas and what else is there" :font-size 20.0))
         (btn2    (make-instance 'button 
                                 :color #x884588FF
                                 :children (list (make-instance 'label :text "Mah Button"))))
         (input   (make-instance 'text-input))
         (panel   (make-instance 'col
                                 :bg-color #x334F33f2 
                                 :width  120.0
                                 :height 100.0
                                 :children (list input switch btn label switch2 btn2 switch3)))
         (app-root (make-instance 'window-root
                                  :width 800.0
                                  :height 600.0
                                  :children (list panel))))
    (mount app-root nil))
  )

(defun start-app (&optional (use-main-thread nil))
  "Starts the app"

  (start-engine 800 600 "Banan Vy" 
                :on-init 'setup
                :use-main-thread use-main-thread)
          
  ;; (format t "Created ~A widgets ~%" (vy.widget-context::wc-count *widget-context*))
  )
