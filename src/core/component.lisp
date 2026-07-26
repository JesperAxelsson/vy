(in-package #:vy.component)


;; === The State Cache ===
(defvar *state-cache* (make-hash-table :test 'equal)
  "Stores ephemeral component state during hot-reloads, keyed by component path.")

;; === Component Macro ===
(defmacro defcomponent (name superclasses slots &rest options)
  "Defines a CLOS class and a matching DSL marco for UI construction."
  (let* ((slot-names (loop for slot in slots
                           collect (if (listp slot) (car slot) slot)))
         (local-keys (loop for  slot in slots
                           for  initarg = (getf (cdr slot) :initarg)
                           when initarg
                           collect (intern (symbol-name initarg))))
         (base-keys '(key width height))
         (all-keys  (remove-duplicates (append base-keys local-keys))))
    `(progn
       ;; Define the actual Fat Component class
       (defclass ,name ,superclasses
         ,slots
         ,@options)

       ;; Genereate the DSL builder macro
       (defmacro ,name (&optional ((&rest initargs &key ,@all-keys &allow-other-keys) nil) &body children)
         ;; Ignore all-keys, they are just for tab-completion
         (declare (ignore ,@all-keys))
         (if children
             `(make-instance ',',name ,@initargs :children (list ,@children))
             `(make-instance ',',name ,@initargs)))

       (defmethod snapshot-state ((comp ,name))
         (let ((state-plist nil))
           ,@(loop for s in slot-names
                   for kw = (make-keyword s)
                   collect `(when (slot-boundp comp ',s)
                              (setf (getf state-plist ,kw) (slot-value comp ',s))))
           (setf (gethash (component-path comp) *state-cache*) state-plist))
         (when (next-method-p)
           (call-next-method)))

       (defmethod hydrate-state ((comp ,name))
         (multiple-value-bind (saved exists) (gethash (component-path comp) *state-cache*)
           (declare (ignorable saved))
           (when exists
             ,@(loop for s in slot-names
                     for kw = (make-keyword s)
                     collect `(let ((val (getf saved ,kw :vy-unbound)))
                                (unless (eq ,kw :vy-unboud)
                                  (setf (slot-value comp ',s) val))))))

         (when (next-method-p)
           (call-next-method)))

       (export ',name)
       )))


;; === Component ===

(defvar *id-gen* 1)
(defun generate-id ()
  (incf *id-gen*)
  *id-gen*)

(defclass vy-component ()
  ((id           :initform (generate-id) :accessor component-id)
   (key          :initform nil           :accessor component-key :initarg :key)
   (path         :initform ""            :accessor component-path)
   (root-widget  :initform +null-id+     :accessor root-widget)
   (parent       :initform nil           :accessor parent)

   ;; Nil mean "Auto/Flex"
   (width        :initform nil           :accessor width  :initarg :width)
   (height       :initform nil           :accessor height :initarg :height)
   (needs-sync-p :initform t             :accessor needs-sync-p)
   ))

(defclass vy-container (vy-component)
  ((children     :initform nil           :accessor children :initarg :children))
  )

(defmethod initialize-instance :after ((component vy-component) &key)
  ;; (log:info "Init the think! ~A" *component-registry*)
  (if *component-registry*
      (progn
        (setf (component-id component) (register-component *component-registry* component))
        ;; (log:info "Init component ~A ~A" (format-id (component-id component)) (class-name (class-of component)))
        )
      (error "Attempted to instansiate ~A outside of an active engine context"
             (class-name (class-of component)))))

;; === Generics ===

(defgeneric mount (component parent-comp &optional index-in-parent)
  (:documentation "Recursively mount a component"))

(defgeneric snapshot-state (component)
  (:documentation "Save ephemerial state to *state-cache* keyed by component-path"))

(defgeneric hydrate-state (component)
  (:documentation "Restore ephemerial state to *state-cache* keyed by component-path"))

(defgeneric build (component)
  (:documentation "Recursively build a component"))

(defgeneric sync (component)
  (:documentation "Recursively sync a components widget data"))

(defgeneric sync-all-widgets (component)
  (:documentation "Syncs all components down the tree"))

(defgeneric handle-ui-event (component event &key &allow-other-keys)
  (:documentation "Takes a fat event and handles it,
return t   to stop propagation
return nil to continue  propagation"))


(defgeneric mark-dirty (component)
  (:documentation "Mark components widgets as dirty"))


(defgeneric destroy (component)
  (:documentation "Tears down component and free all children"))


;; === Base implementation ===

(defmethod mount ((comp vy-component) parent-comp &optional (index-in-parent 0))
  ;; (log:info "Mounting: ~A" comp)
  (setf (parent comp) parent-comp)

  ;; Generate the structural path!
  (let ((parent-path (if parent-comp (component-path parent-comp) "root"))
        (local-id    (or (component-key comp)
                         (format nil "~A:~D" (class-name (class-of comp)) index-in-parent))))
    (setf (component-path comp) (format nil "~A/~A" parent-path local-id)))

  comp)

(defmethod mount ((comp vy-container) parent-comp &optional (index-in-parent 0))
  (declare (ignore index-in-parent))
  (call-next-method)
  ;; (log:info "Mounting children: ~A" comp)

  (loop for child in (children comp)
        for i from 0
        do (mount child comp i))

  comp)

(defmethod snapshot-state ((comp vy-component)) nil)
(defmethod hydrate-state ((comp vy-component)) nil)

(defmethod snapshot-state ((comp vy-container))
  (loop for child in (children comp)
        do (snapshot-state child)))

(defmethod hydrate-state ((comp vy-container))
  (loop for child in (children comp)
        do (hydrate-state child)))


;; === Build & helper ===

(defmethod build :around ((comp vy-component))
  "Automatically intercept the widget created by the specific component,
   saves it to the root-widget slot, and returns it."
  (let ((*current-component-id* (component-id comp)))
    (let ((w-id (call-next-method)))
      (setf (root-widget comp) w-id)

      (when (typep comp 'vy-container)
        (let ((*parent-widget* (if (valid-id-p w-id)
                                   w-id
                                   *parent-widget*)))
          (loop for child in (children comp)
                do (build child)))
        )

      w-id)))

;; === Sync ===

(defmethod sync ((comp vy-component))
  "Default implementation does nothing"
  nil)

(defmethod sync :around ((comp vy-component))
  "Default implementation does nothing"
  (when-let ((w-id (valid-id-p (root-widget comp))))
    (let ((*current-widget* w-id))
      (call-next-method))))


(defmethod sync-all-widgets ((comp vy-component))
  "Sync one widget and reset if needed"
  (when (needs-sync-p comp)
    (sync comp)
    (setf (needs-sync-p comp) nil)))

(defmethod sync-all-widgets :after ((comp vy-container))
  "Loop through all components in the tree below"
  (loop for child in (children comp)
        do (sync-all-widgets child)))

(defmethod mark-dirty ((comp vy-component))
  (setf (needs-sync-p comp) t)
  (with-widget (root-widget comp)
    (setf %dirty t)))


;; --- Handle ui events ---

(defmethod handle-ui-event ((comp vy-component) (event (eql :mouse-enter)) &rest args &key &allow-other-keys)
  (with-widget (root-widget comp)
    (add-state +state-hover+))

  (mark-dirty comp)

  ;; (log:info "Mouse enter! ~A" (component-id comp))

  ;; Bubble!
  (when (parent comp)
    (apply #'handle-ui-event (parent comp) event args)))


(defmethod handle-ui-event ((comp vy-component) (event (eql :mouse-leave)) &rest args &key &allow-other-keys)
  ;; TODO: Clear for real and not remove other states!
  (with-widget (root-widget comp)
    (remove-state +state-hover+))

  (mark-dirty comp)

  ;; (log:info "Mouse leave ~A" (component-id comp))

  ;; Bubble!
  (when (parent comp)
    (apply #'handle-ui-event (parent comp) event args)))


(defmethod handle-ui-event ((comp vy-component) event &rest args &key &allow-other-keys)
  (declare (dynamic-extent args))
  ;; Bubble!
  (when (parent comp)
    (apply #'handle-ui-event (parent comp) event args)))


;; --- Detroy ---

(defmethod destroy (comp)
  (dolist (child (children comp))
    (destroy child))

  (when-let ((root (valid-id-p (root-widget comp))))
    (widget-remove root))

  (when *component-registry*
    (deregister-component *component-registry* (component-id comp)))
  )
