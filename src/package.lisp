
;; Slow down loop
(declaim (optimize (debug 3) (speed 1) (safety 3)))

;; For release
;; (declaim (optimize (speed 3) (debug 0) (safety 0)))

(uiop:define-package #:vy.utils
  (:use #:cl #:alexandria #:trivia)
  (:export :create-sym-name)
  )

(uiop:define-package #:vy.slot-map
  (:use #:cl)
  (:export #:slot-map
           #:make-slot-map
           #:init-slot-map
           #:make-initialized-slot-map
           #:slot-allocate
           #:slot-deallocate
           #:slot-lookup
           #:slot-move
           ))

(uiop:define-package #:vy.soa
  (:use #:cl #:alexandria #:trivia #:vy.utils)
  (:export :define-soa)
  )


(uiop:define-package #:vy.render-context
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.soa #:vy.utils)
  (:export #:*render-context*
           #:render-context
           #:allocate-primitive
           #:deallocate-primitive
           #:sort-draw-list
           #:add-primitive
           #:clear-all-primitives
           #:pick-primitives
           ))

(uiop:define-package #:vy.renderer
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.render-context)
  (:export #:renderer
           #:render
           #:resize
           #:cleanup
           #:clear-canvas
           #:draw-rect
           #:draw-text
           #:renderer-logical-width
           #:renderer-logical-height
           #:renderer-physical-width
           #:renderer-physical-height

           ;; Implementation
           #:cairo-renderer))


(uiop:define-package #:vy.widget
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.render-context #:vy.soa)
  (:export #:*widget-context*
           #:allocate-widget 
           #:add-child)
  )


(uiop:define-package #:vy.core
  (:use #:cl #:alexandria #:trivia #:vy.renderer)
  (:export #:start-app))

(trivial-package-local-nicknames:add-package-local-nickname
 :glfw  :org.shirakumo.fraf.glfw :vy.core)

(trivial-package-local-nicknames:add-package-local-nickname
 :bt    :bordeaux-threads        :vy.core)

(trivial-package-local-nicknames:add-package-local-nickname
 :gl    :cl-opengl               :vy.core)

(trivial-package-local-nicknames:add-package-local-nickname
 :cairo :cl-cairo2               :vy.core)