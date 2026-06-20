;; To get types:
;; Tool A: The declaim ftype (The Global Contract)
;; Tool B: The the Operator (The Inline Guarantee)

;; Slow down loop
(declaim (optimize (debug 3) (speed 1) (safety 3)))

;; For release
;; (declaim (optimize (speed 3) (debug 0) (safety 0)))

(uiop:define-package #:vy.utils
  (:use #:cl #:alexandria #:trivia)
  (:export #:create-sym-name
           #:logical-id
           #:physical-id
           #:layout-mask
           ;; Null
           #:+null-index+
           #:+null-id+
           #:null-id-p  
           #:null-index-p
           #:valid-id-p 
           #:valid-index-p
           ;; Layout Byte
           #:+dir-byte+
           #:+justify-byte+
           #:+align-byte+
           
           ;; Layout Direction
           #:+dir-absolute+
           #:+dir-row+
           #:+dir-col+

           ;; Layout Justify
           #:+justify-start+  
           #:+justify-end+    
           #:+justify-evenly+ 
           #:+justify-between+

           ;; Layout Align
           #:+align-start+    
           #:+align-center+   
           #:+align-end+      
           #:+align-stretch+  

           ;; Layout Utils
           #:make-layout-mask
           #:update-layout-mask
           #:unpack-layout-mask
           ))

(uiop:define-package #:vy.slot-map
  (:use #:cl #:vy.utils)
  (:export #:slot-map
           #:slot-reverse-lookup
           #:sm-active-count

           #:make-slot-map
           #:init-slot-map
           #:make-initialized-slot-map
           #:slot-allocate
           #:slot-remove-and-swap
           ;; #:slot-deallocate ;; I think only slot-remove-and-swap is needed
           #:slot-lookup

           
           #:format-id
           ))

(uiop:define-package #:vy.soa
  (:use #:cl #:alexandria #:trivia #:vy.utils)
  (:export :define-soa)
  )


(uiop:define-package #:vy.render-context
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.soa #:vy.utils)
  (:export #:*render-context*
           #:render-context
           #:create-render-context
           #:allocate-primitive
           #:deallocate-primitive
           #:update-primitive
           #:sort-draw-list
           #:add-primitive
           #:clear-all-primitives
           #:pick-primitives
           #:pack-color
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
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.render-context #:vy.soa #:vy.utils)
  (:export #:*widget-context*
           #:*root-widget
           #:create-widget-context
           #:allocate-widget 
           #:widget-remove 
           #:widget-add-child
           #:sync-widgets-to-renderer
           #:clear-ui
           #:create-solid-widget
           #:with-wc)
  )

(uiop:define-package #:vy.layout
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.widget #:vy.utils
        #:vy.render-context ;; For testing
        )
  (:export #:measure-tree
           #:arrange-tree
           ))



(uiop:define-package #:vy.core
  (:use #:cl #:alexandria #:trivia 
        #:vy.renderer #:vy.render-context #:vy.widget #:vy.layout
        #:vy.utils
        #:vy.slot-map ;; Just for format-id, should move it to a better place
        )
  (:export #:start-app
           #:test-widgets))

(trivial-package-local-nicknames:add-package-local-nickname :glfw  :org.shirakumo.fraf.glfw :vy.core)
(trivial-package-local-nicknames:add-package-local-nickname :bt    :bordeaux-threads        :vy.core)
(trivial-package-local-nicknames:add-package-local-nickname :gl    :cl-opengl               :vy.core)
(trivial-package-local-nicknames:add-package-local-nickname :cairo :cl-cairo2               :vy.core)

