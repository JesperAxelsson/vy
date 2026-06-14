(defpackage vy
  (:use #:cl)
  (:export #:start-app)
  ;; (:local-nicknames (#:gtk #:gtk4))
  )



;; (defun start-app ()
  ;; "Starts the app"
  ;; (if *app-running* 
      ;; (log:error "The application is already running")
      ;; (progn 
        ;; (format t "~&Asking the main thread to spawn the window...~%")
        ;; (trivial-main-thread:with-body-in-main-thread (:blocking nil)
          ;; (run-window-loop)))))

