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
;; The tiers are:
;; - Components - CLOS - Has one root widget but can have more if needed
;; - Widgets    - SoA  - Has one root primitive but can store more in primitives-refs p-list
;; - Primitives - SoA
;;
;; The two base component are vy-component and vy-container
;;
;; State of implementation
;; - Rendering with Cairo
;; - Basic flexbox layout
;; - Basic layout system
;;    - Some basic events can live with the widget
;;    - More complex behavior that depend on state lives with components
;; - Logical Tree (CLOS components): Storing use intent, heirarchy and state
;; - Physical Tree (DOD widgets):
;; - Input & Hit-testing: Widget calls it's component
;; - Event Bubbling: Components bubbles up its events to its parent
;; - Dirty tracking in both widget and primitive
;;
;; TODO Phase 2:
;; - Text rendering & Shaping - Done
;; - Clipping and scissoring - Done
;; - Scrolling - Done
;; - Focus & keyboard handling
;; - Z-ordering & overlays, we already have basic support for z-ordering
;; - Improved layout with padding and margins
;;
;; TODO: Phase 3:
;; - Reactivity
;; - Theming & Styling
;; - Animations & transitions
;; - Resource management
;;
;; Final Engine Loop
;;
;; Your Final Engine Loop
;; With this Hybrid Dual-State architecture locked in, your engine's main loop becomes incredibly clean and predictable:
;; Input Phase: Process mouse/keyboard against the current DOD Scissor Boxes.
;; Logic Phase: Update your external State Manager. Fire callbacks that might mutate CLOS properties (colors/text) or CLOS topology (adding/removing children).
;; Sync Phase (Conditional): * If topology changed: Wipe DOD arrays, run a full sync-to-dod from the CLOS root.
;; If only properties changed: Directly update the specific DOD array slots and mark dirty-p.
;; Layout Phase (Conditional): If anything is marked dirty, run measure-tree and arrange-tree.
;; Render Phase: Blast the clip-xs and clip-ys to the screen.

;; ==============================================================================
;; The Goal and 3-Tier Architecture
;; ==============================================================================
;; Our overarching goal is to merge the blistering, zero-allocation speed of
;; a C-style native GUI (like FLTK) with the declarative developer experience
;; of modern frameworks (like Vue and Flutter). We achieve this through a strictly
;; decoupled 3-tier architecture.
;;
;; 1. Components (CLOS): "Fat", stateful, persistent objects that manage UI
;;    lifecycles, handle complex user intent (like text buffers), and survive
;;    live-code hot-reloads. They own the *Logical* state.
;; 2. Widgets (SoA): The Data-Oriented Sandbox. They handle Flexbox math and
;;    spatial geometry. Widgets create and own their own data payloads in isolated
;;    memory. They own the *Spatial* state.
;; 3. Primitives (SoA): The flat memory arena for GPU rendering instructions.
;;
;; The absolute rule of this engine is the Strict Firewall: CLOS components must
;; never touch DOD memory (like %metadata) directly. They only push data across
;; the boundary using explicit Widget APIs (e.g., `sync-text-widget`).
;;
;; ==============================================================================
;; State of Implementation
;; ==============================================================================
;; - Rendering with Cairo
;; - Flexbox layout & clipping/scissoring
;; - Event Bubbling: Components bubble events up the logical tree.
;; - The Commit Phase: Robust explicit state synchronization via template pattern.
;; - Bulletproof Hot-Reloading: Topology rebuilds happen inside the tick loop
;;   and are shielded by error handlers, preventing crashes on malformed code.
;;
;; TODO Phase 2 (Current Focus):
;; - Declarative DSL Macro (`defcomponent`) to replace `make-instance` boilerplate
;; - Scrolling, Focus & keyboard handling (WIP)
;; - Virtual Lists (Enabled by our zero-allocation Commit Phase architecture)
;; - Z-ordering & overlays
;;
;; TODO Phase 3:
;; - Theming & Styling
;; - Animations & transitions
;; - Resource management
;;
;; ==============================================================================
;; The Engine Loop (The Commit Phase Architecture)
;; ==============================================================================
;; 1. Hot-Reload Check: If the layout pointer changed, wipe DOD/CLOS arrays
;;    (except the registry) and safely rebuild the topology.
;; 2. Input Phase: Process mouse/keyboard, delegating to the CLOS tree.
;;    Event handlers mutate Lisp state and flag components dirty (`mark-dirty`).
;; 3. Commit Phase (`sync-all-widgets`): Traverse the CLOS tree. Dirty components
;;    call public Widget APIs to overwrite DOD payloads. Zero garbage allocation.
;; 4. Layout Phase (Conditional): If DOD flags are dirty, run `measure-tree` and
;;    `arrange-tree`.
;; 5. Render Phase: Blast primitives and clip-rects to the GPU.
;; ==============================================================================


;; To get types:
;; Tool A: The declaim ftype (The Global Contract)
;; Tool B: The the Operator (The Inline Guarantee)
;; We should use serapeteum!

;; Slow down loop
(declaim (optimize (debug 3) (speed 1) (safety 3)))

;; For release
;; (declaim (optimize (speed 3) (debug 0) (safety 0)))

;; Has constants and small utility functions as well as type definitions
(uiop:define-package #:vy.utils
  (:use #:cl #:alexandria #:trivia)
  (:export #:create-sym-name
           #:*monospace-ratio*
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

           ;; Layout Size
           #:+size-byte+
           #:+size-fixed-w+
           #:+size-fixed-h+
           #:+size-fixed-both+

           ;; Layout Utils
           #:make-layout-mask
           #:unpack-layout-mask

           ;; Interaction
           #:state-mask
           #:+state-hover+
           #:+state-pressed+
           #:+state-focused+

           ;; Stopwatch
           #:*stopwatch-enabled*
           #:with-stopwatch
           ))


;; Payloads and meta data
(uiop:define-package #:vy.payloads
  (:use #:cl #:alexandria #:trivia)
  (:export #:text-payload
           #:make-text-payload
           #:text-payload-text
           #:text-payload-font-size
           #:text-payload-bold
           #:text-payload-italic
           #:text-payload-underline
           #:text-payload-cursor-pos

           #:toggle-payload
           #:make-toggle-payload
           #:toggle-payload-is-on
           )
  )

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
           #:reset-slot-map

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
           #:reset-render-context
           #:with-rc
           ))

(uiop:define-package #:vy.renderer
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.render-context #:vy.utils #:vy.payloads)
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
           #:scroll-widget
           #:reset-widget-context
           #:reverse-lookup

           ;; Registry
           #:register-widget-callback
           #:get-widget-callback

           ;; with-widget macro...
           #:with-widget
           #:%type
           #:%x
           #:%y
           #:%w
           #:%h
           #:%req-x
           #:%req-y
           #:%req-w
           #:%req-h
           #:%clip-x
           #:%clip-y
           #:%clip-w
           #:%clip-h

           #:%gap
           #:%layout-mask
           #:%flex-grow
           #:%pad-t
           #:%pad-b
           #:%pad-r
           #:%pad-l

           #:%primitive-ref
           #:%first-primitive-id
           #:%dirty
           #:%metadata
           #:%state
           #:%component-id
           #:%parent-id
           #:%first-child-id
           #:%last-child-id
           #:%next-sibling-id
           #:%prev-sibling-id

           #:add-state
           #:remove-state
           #:toggle-state
           #:has-state-p

           #:set-direction
           #:set-justify
           #:set-align

           #:add-size-flag
           #:remove-size-flag
           #:has-size-flag-p

           #:set-padding
           ))

;; Actual widget implementations
(uiop:define-package #:vy.widget
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.soa #:vy.utils #:vy.render-context
        #:vy.widget-context #:vy.payloads
        )
  (:export #:create-solid-widget
           #:create-toggle-widget
           #:create-container-widget
           #:create-text-widget
           #:create-text-input-widget
           #:sync-text-widget
           #:sync-text-input-widget
           #:sync-toggle-widget
           ))


;; Measure and arranging, using a simple flex box algorithm
(uiop:define-package #:vy.layout
  (:use #:cl #:alexandria #:trivia #:vy.slot-map #:vy.widget-context #:vy.widget #:vy.utils
        #:vy.render-context ;; For testing
        )
  (:export #:measure-tree
           #:arrange-tree
           #:transform-and-clip-tree
           ))

(uiop:define-package #:vy.component
  (:use #:cl #:alexandria #:trivia
        #:vy.widget
        #:vy.widget-context
        #:vy.slot-map
        #:vy.utils
        #:vy.payloads)
  (:export #:*component-registry*
           #:component-registry
           #:*state-cache*
           #:snapshot-state
           #:hydrate-state
           #:lookup-component
           #:handle-ui-event
           #:mark-dirty
           #:root-widget

           ;; Compnent macro
           #:defcomponent

           ;; Lifetime events
           #:mount
           #:build
           #:sync
           #:sync-all-widgets

           ;; Components
           #:window-root
           #:row
           #:col
           #:button
           #:label
           #:toggle-switch
           #:text-input

           ;; Text buffer
           #:text-buffer
           #:insert-char
           #:delete-backward
           #:delete-forward
           #:move-cursor
           #:clear-selection
           ))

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
           #:start-engine
           #:engine-focus)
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
           #:*root-widget*))

(trivial-package-local-nicknames:add-package-local-nickname :glfw  :org.shirakumo.fraf.glfw :vy.core)
(trivial-package-local-nicknames:add-package-local-nickname :bt    :bordeaux-threads        :vy.core)
(trivial-package-local-nicknames:add-package-local-nickname :gl    :cl-opengl               :vy.core)
(trivial-package-local-nicknames:add-package-local-nickname :cairo :cl-cairo2               :vy.core)
