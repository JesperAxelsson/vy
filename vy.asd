(defsystem #:vy
  :version "0.0.1"
  :author "Jesper Axelsson"
  :license ""
  :depends-on (#:vy/core #:trivial-package-local-nicknames)
  :description "Testing ui development"
  :components ((:file "package"))
  :in-order-to ((test-op (test-op "vy/tests"))))


(defsystem #:vy/core
  :version "0.0.1"
  :author "Jesper Axelsson"
  :license ""
  :serial t
  :depends-on (#:alexandria
               #:trivia
               #:glfw
               #:cl-opengl
               #:cl-cairo2
               #:bordeaux-threads
               #:trivial-main-thread
               ;; #:lparallel
               #:log4cl
               #:trivial-package-local-nicknames
               )
  :components ((:module "src"
                :serial t
                :components ((:file "package")
                             
                             (:file "core/util")
                             (:file "core/payloads")
                             (:file "core/slot-map")
                             (:file "core/soa")

                             (:file "core/render-context")
                             (:file "core/widget-registry")
                             (:file "core/widget-context"       :depends-on ("core/render-context"))
                             
                             ;; Widgets
                             (:file "widgets/toggle-widget"     :depends-on ("core/widget-context"))
                             (:file "widgets/button-widget"     :depends-on ("core/widget-context"))
                             (:file "widgets/container-widget"  :depends-on ("core/widget-context"))
                             (:file "widgets/text-widget"       :depends-on ("core/widget-context"))
                             (:file "widgets/text-input-widget" :depends-on ("core/widget-context"))


                             (:file "core/renderer")
                             
                             ;; Systems
                             (:file "core/layout")
                             
                             ;; ?
                             (:file "core/window")

                             (:file "core/engine")
                             
                             (:file "core/component-registry")
                             (:file "core/component")

                             ;; Components
                             (:file "core/text-buffer")
                             (:file "components/window-root")
                             (:file "components/container")
                             (:file "components/button")
                             (:file "components/switch")
                             (:file "components/label")
                             (:file "components/text-input")

                             (:file "renderers/cairo/cairo")
                             )))
  :description "Core data layer and business logic")

(defsystem #:vy/examples
  :description "Example application"
  :author "Jesper Axelsson"
  :license ""
  :depends-on (#:vy/core) 
  :serial t
  :components ((:module "examples"
                :serial t
                :components ((:file "package")
                             (:file "main"))))
  )

(defsystem #:vy/tests
  :author "Jesper Axelsson"
  :license ""
  :depends-on ("vy/core"
               "fiveam")
  :serial t
  :components ((:module "tests"
                :serial t
                :components
                ((:file "main")
                 (:file "test-layout")
                 (:file "test-render-context")
                 (:file "test-widget")

                 )))
  :description "Test system for vy"
  :perform (test-op (op c) 
                    (symbol-call :fiveam :run! (uiop:find-symbol* :vy-suite :vy.tests))))
  

