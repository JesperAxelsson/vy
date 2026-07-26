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
;; - Rendering: Cairo rendering with standard OpenGL texture swapping.
;; - Layout: Flexbox layout, paddings, and clipping/scissoring.
;; - Interaction: Event Bubbling from physical tree up the logical CLOS tree.
;; - Engine Loop: Robust Commit Phase with explicit state synchronization via template pattern.
;; - Developer Experience: Bulletproof Hot-Reloading (topology rebuilds happen inside 
;;   the tick loop and are shielded by error handlers) and a Declarative DSL 
;;   Macro (`defcomponent`).
;; - Interactions: Scrolling, basic Focus, Text Buffers, and Keyboard handling.
;; - Graphics: Z-ordering and overlays via sorted draw lists.
;;
;; ==============================================================================
;; TODO Phase 2 (Current Focus):
;; ==============================================================================
;; - Virtual Lists: Enabled by our zero-allocation Commit Phase architecture.
;; - Multi-line editing: Expanding the current text buffer beyond single-line inputs.
;; - Granular Reactivity: Automating state updates to replace manual `mark-dirty` calls.
;; ==============================================================================
;; TODO Phase 2.1: DSL & Reactivity Overhaul 
;; ==============================================================================
;; We are moving away from imperative manual wiring toward a fully declarative,
;; reactive DSL. The following architectural shifts are required:
;;
;; 1. The Declarative Render Tree (Eliminate Manual Wiring)
;;    - Refactor `build` methods to return declarative DSL macro trees rather
;;      than imperatively calling `make-instance`, `mount`, and `build` on children.
;;    - The framework core must handle logical mounting and physical widget
;;      allocation behind the scenes based on the DSL output.
;;
;; 2. Automated DOD Syncing (Enforce the Strict Firewall)
;;    - Eliminate manual `sync` methods for standard components.
;;    - Expand the `defcomponent` macro to track CLOS-to-Widget property bindings.
;;    - The framework will automatically bridge dirty CLOS state to the correct
;;      Widget API (e.g., `sync-container-widget`), guaranteeing zero direct
;;      DOD memory manipulation from the CLOS layer.
;;
;; 3. Derived State & Direct Bindings (Eliminate State Boilerplate)
;;    - Implement reactive references or computed properties.
;;    - Parent components should not need dummy variables (like `bg-is-blue`)
;;      just to pass state between children.
;;    - The DSL must support binding expressions directly to child state or
;;      events (e.g., passing a state-mutating callback directly in the template).
;; ==============================================================================

;; The Logical Roadmap (Order of Operations)

;; To get to that clean, declarative state, here is the exact order you should build things:
;; Step 1: The Declarative DSL (The Foundation)

;; You need to overhaul defcomponent and the build pipeline.

;; Goal: A component's build method should return a nested tree of component definitions, rather than manually allocating physical widgets.

;; Why it's first: This dictates how developers write UI. You cannot build data-binding or reactivity until you know exactly what the syntax looks like. The engine needs to take this logical tree and automatically map it to the widget-context.

;; Step 2: Automated DOD Syncing (The Bridge)

;; Once the logical tree builds itself, you need to automate the data flow across the firewall.

;; Goal: The framework should automatically sync standard properties (width, height, color) from the CLOS component to the DOD Widget API.

;; Why it's second: If the DSL generates a tree, but you still have to write manual sync methods for every component to push pixels to Cairo, the DSL is useless. The engine must handle the data push.

;; Step 3: Reactivity & Event Routing (The Engine)

;; With a clean DSL and an automatic bridge to the DOD layer, you can finally tackle state.

;; Goal: Implement the hybrid MOP to auto-trigger mark-dirty, and finalize how events (like :on-change) bubble up or trigger closures.

;; Why it's last: At this point, triggering a state change just works. The MOP flags it dirty, the DSL structure is already evaluated, and the automated sync pushes the new color to the GPU.
;;
;; ==============================================================================
;; TODO Phase 3, nice to haves:
;; ==============================================================================
;; - Theming & Styling
;; - Animations & transitions
;; - Resource & Asset management (Fonts, Images)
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
           #:*parent-widget*
           #:*current-widget*
           #:*current-component-id*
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
