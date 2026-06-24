;; The Goal and 3-Tier Architecture
;; Our overarching goal is to merge the blistering, zero-allocation speed of 
;; a C-style native GUI (like FLTK) with the declarative developer experience 
;; of modern frameworks (like Vue and Flutter). We achieve this through a strictly 
;; decoupled 3-tier architecture. At the foundation is the Data-Oriented Backend, 
;; a flat memory arena that strictly handles Flexbox math, hit-testing, and GPU 
;; rendering. Above that sits a layer of "Fat" CLOS Components—stateful, persistent 
;; objects that manage UI lifecycles, memory recycling for virtual lists, and safely 
;; survive live-code hot-reloads. Tying it all together is a Declarative DSL Macro 
;; that allows developers to write clean, nested UI templates which seamlessly compile 
;; down into blazing-fast DOD array instructions.

;; State and Concurrency
;; To completely eliminate the classic "main thread freeze," the framework relies on a 
;; Two-Lane Event System. Transient visual interactions (like hovers, toggles, and local 
;; UI signals) run synchronously on the UI thread using generic CLOS methods in a "props 
;; down, events up" flow. Meanwhile, heavy application logic (like disk I/O) is routed
;; through an asynchronous Actor-model message queue to a background thread. This background 
;; thread updates a reactive domain store, safely pushing state mutations back to the UI loop. 
;; This guarantees the 60 FPS layout engine is never blocked by application logic, while
;; keeping the developer experience clean and intuitive.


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
           #:+justify-center+  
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
  (:use #:cl #:alexandria #:vy.utils)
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
           
           #:define-property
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
           #:next-primitive
           #:primitive-idx
           #:link-primitive
           #:sync-head-primitive
           #:sync-linked-primitive
           #:sync-primitive
           #:primitive-mark-dirty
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
(uiop:define-package #:vy.widget-context
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.soa #:vy.utils #:vy.render-context)
  (:export #:*widget-context*
           #:create-widget-context
           #:allocate-widget 
           #:widget-remove 
           #:widget-add-child
           #:sync-widgets-to-renderer
           #:with-wc
           #:do-children
           #:do-children-reverse
           #:hit-test-tree
           #:point-in-rect
           #:register-widget-callback 
           ))

;; Actual widget implementations
(uiop:define-package #:vy.widget
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.soa #:vy.utils #:vy.render-context
        #:vy.widget-context
        )
  (:export #:create-solid-widget
           #:create-toggle-widget
           #:create-container-widget
           ))


;; Measure and arranging, using a simple flex box algorithm
(uiop:define-package #:vy.layout
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.widget-context #:vy.widget #:vy.utils
        #:vy.render-context ;; For testing
        )
  (:export #:measure-tree
           #:arrange-tree
           ))

(uiop:define-package #:vy.component
  (:use #:cl #:alexandria #:trivia 
        #:vy.widget         
        #:vy.widget-context
        #:vy.slot-map 
        #:vy.utils)
  (:export #:*component-registry*
           #:component-registry
           #:lookup-component
           #:handle-ui-event
           #:mark-dirty
           #:root-widget

           ;; Lifetime events
           #:mount
           #:build

           ;; Components
           #:window-root
           #:row
           #:button
           #:toggle-switch
           ))

;; Dump site of the other stuff
(uiop:define-package #:vy.engine
  (:use #:cl #:alexandria #:trivia 
        #:vy.renderer 
        #:vy.render-context 
        #:vy.widget
        #:vy.widget-context
        #:vy.layout
        #:vy.utils
        #:vy.slot-map ;; Just for format-id, should move it to a better place
        #:vy.component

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
        #:vy.renderer 
        #:vy.render-context 
        #:vy.widget ;; Really needed?
        #:vy.widget-context
        #:vy.layout ;; Really needed?
        #:vy.component
        #:vy.utils
        #:vy.slot-map ;; Just for format-id, should move it to a better place
        #:vy.engine
        )
  (:export #:start-app
           #:clear-ui
           #:*root-widget*))

(trivial-package-local-nicknames:add-package-local-nickname :glfw  :org.shirakumo.fraf.glfw :vy.core)
(trivial-package-local-nicknames:add-package-local-nickname :bt    :bordeaux-threads        :vy.core)
(trivial-package-local-nicknames:add-package-local-nickname :gl    :cl-opengl               :vy.core)
(trivial-package-local-nicknames:add-package-local-nickname :cairo :cl-cairo2               :vy.core)

