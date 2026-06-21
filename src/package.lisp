;; To get types:
;; Tool A: The declaim ftype (The Global Contract)
;; Tool B: The the Operator (The Inline Guarantee)

;; Slow down loop
(declaim (optimize (debug 3) (speed 1) (safety 3)))

;; For release
;; (declaim (optimize (speed 3) (debug 0) (safety 0)))

;; Has constants and small utility functions as well as type definitions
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

           ;; Interaction
           #:state-mask
           #:+state-hover+  
           #:+state-pressed+
           #:+state-focused+

           #:*stopwatch-enabled*
           #:with-stopwatch
           ))

;; Keeps track of logical<->physical ids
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

;; Structure Of Array Macro
(uiop:define-package #:vy.soa
  (:use #:cl #:alexandria #:trivia #:vy.utils)
  (:export :define-soa)
  )


;; Has all the primitive rectangles and texts etc that should be rendered.
;; Uses slot-map for ID and SoA macro.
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


;; Keeps track of all the widgets. Has a reference to the first primitive
;; Uses slot-map for ID and SoA macro.
(uiop:define-package #:vy.widget
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.render-context #:vy.soa #:vy.utils)
  (:export #:*widget-context*
           #:create-widget-context
           #:allocate-widget 
           #:widget-remove 
           #:widget-add-child
           #:sync-widgets-to-renderer
           #:create-solid-widget
           #:with-wc
           #:do-children
           #:do-children-reverse
           #:hit-test-tree
           )
  )


;; Measure and arranging, using a simple flex box algorithm
(uiop:define-package #:vy.layout
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.widget #:vy.utils
        #:vy.render-context ;; For testing
        )
  (:export #:measure-tree
           #:arrange-tree
           ))

;; Dump site of the other stuff
(uiop:define-package #:vy.engine
  (:use #:cl #:alexandria #:trivia 
        #:vy.renderer #:vy.render-context #:vy.widget #:vy.layout
        #:vy.utils
        #:vy.slot-map ;; Just for format-id, should move it to a better place
        )
  (:export #:*engine*
           #:start-engine)
  )

(trivial-package-local-nicknames:add-package-local-nickname :glfw  :org.shirakumo.fraf.glfw :vy.engine)
(trivial-package-local-nicknames:add-package-local-nickname :bt    :bordeaux-threads        :vy.engine)
(trivial-package-local-nicknames:add-package-local-nickname :gl    :cl-opengl               :vy.engine)


;; Dump site of the other stuff
(uiop:define-package #:vy.core
  (:use #:cl #:alexandria #:trivia 
        #:vy.renderer #:vy.render-context #:vy.widget #:vy.layout
        #:vy.utils
        #:vy.slot-map ;; Just for format-id, should move it to a better place
        #:vy.engine
        )
  (:export #:start-app
           #:test-widgets
           #:clear-ui
           #:*root-widget*))

(trivial-package-local-nicknames:add-package-local-nickname :glfw  :org.shirakumo.fraf.glfw :vy.core)
(trivial-package-local-nicknames:add-package-local-nickname :bt    :bordeaux-threads        :vy.core)
(trivial-package-local-nicknames:add-package-local-nickname :gl    :cl-opengl               :vy.core)
(trivial-package-local-nicknames:add-package-local-nickname :cairo :cl-cairo2               :vy.core)

