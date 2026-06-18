(uiop:define-package #:vy.utils
  (:use #:cl #:alexandria #:trivia)
  (:export :create-sym-name)
  )

(uiop:define-package #:vy.slot-map
  (:use #:cl)
  (:export #:make-slot-map
           #:init-slot-map
           #:slot-allocate
           #:slot-deallocate
           #:slot-lookup
           ))

(uiop:define-package #:vy.soa
  (:use #:cl #:alexandria #:trivia #:vy.utils)
  (:export :define-soa)
  )


(uiop:define-package #:vy.render-context
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.soa #:vy.utils)
  (:export #:render-context
           #:allocate-primitive
           #:deallocate-primitive
           #:sort-draw-list
           #:add-primitive
           #:clear-all-primitives
           #:pick-primitives
           ))

(uiop:define-package #:vy.widget
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.render-context)
  )


(uiop:define-package #:vy.core
  (:use #:cl #:alexandria #:trivia)
  (:export #:start-app))

(trivial-package-local-nicknames:add-package-local-nickname
 :glfw  :org.shirakumo.fraf.glfw :vy.core)

(trivial-package-local-nicknames:add-package-local-nickname
 :bt    :bordeaux-threads        :vy.core)

(trivial-package-local-nicknames:add-package-local-nickname
 :gl    :cl-opengl               :vy.core)

(trivial-package-local-nicknames:add-package-local-nickname
 :cairo :cl-cairo2               :vy.core)