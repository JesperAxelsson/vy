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
                             (:file "core/widget-context"    :depends-on ("core/render-context"))
                             (:file "core/toggle-widget"     :depends-on ("core/widget-context"))
                             (:file "core/button-widget"     :depends-on ("core/widget-context"))
                             (:file "core/container-widget"  :depends-on ("core/widget-context"))
                             (:file "core/text-widget"       :depends-on ("core/widget-context"))
                             (:file "core/text-input-widget" :depends-on ("core/widget-context"))


                             (:file "core/renderer")
                             
                             ;; Systems
                             (:file "core/layout")
                             
                             ;; ?
                             (:file "core/window")

                             (:file "core/engine")
                             
                             (:file "core/component-registry")
                             (:file "core/component")

                             ;; Temp, should not be here!
                             (:file "core/window-root")
                             (:file "core/text-buffer")
                             (:file "core/container")
                             (:file "core/button")
                             (:file "core/switch")
                             (:file "components/label")
                             (:file "components/text-input")

                             (:file "core/main")

                             (:file "renderers/cairo/cairo")
                              )))
  :description "Core data layer and business logic")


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
  

