(in-package #:vy.examples)


(defun setup ()
  (let ((app-root
          (window-root (:width 800.0 :height 600.0)
            (row ()
              (col (:bg-color #x334f33f2
                    :width  120.0
                    :height 100.0)
                (text-input)
                (toggle-switch)
                (toggle-switch)
                (button (:width  160.0 :height 60.0)
                  (label (:text "Press the 107")))

                (label (:text "This is bananas and what else is there"
                        :font-size 20.0))
                (toggle-switch)
                (toggle-switch)
                (toggle-switch)
                (toggle-switch))
              (label (:text "Fluke right"))
              (label (:text "Hello Row"))))))
    (mount app-root nil)))


(defun start-app (&optional (use-main-thread nil))
  "Starts the app"

  (start-engine 800 600 "Banan Vy"
                :on-init 'setup
                :use-main-thread use-main-thread)

  ;; (format t "Created ~A widgets ~%" (vy.widget-context::wc-count *widget-context*))
  )

(export 'start-app)
