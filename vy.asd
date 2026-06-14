(defsystem #:vy
  :version "0.0.1"
  :author "Jesper Axelsson"
  :license ""
  :depends-on (#:vy/core)
  :description "Testing ui development"
  :components ((:file "package"))
  :in-order-to ((test-op (test-op "vy/tests"))))


(defsystem #:vy/core
  :version "0.0.1"
  :author "Jesper Axelsson"
  :license "Core data layer and business logic"
  :serial t
  :depends-on (#:alexandria
               #:trivia
               #:glfw
               #:cl-opengl
               #:cl-cairo2
               #:bordeaux-threads
               #:trivial-main-thread
               ;; #:lparallel
               #:log4cl)
  :components ((:module "core"
                :serial t
                :components
                ((:file "package")
                 (:file "main")))
               )
  :description "")


(defsystem #:vy/tests
  :author ""
  :license ""
  :depends-on ("vy/core"
               "fiveam")
  :serial t
  :components ((:module "tests"
                :serial t
                :components
                ((:file "main")
                 )))
  :description "Test system for vy"
  :perform (test-op (op c) 
                    (symbol-call :fiveam :run! (uiop:find-symbol* :vy-suite :vy.tests))))
  

