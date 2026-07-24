(in-package #:vy.component)

;; === Component Macro ===
(defmacro defcomponent (name superclasses slots &rest options)
  "Defines a CLOS class and a matching DSL marco for UI construction."
  (let* ((local-keys (loop for  slot in slots
                           for  initarg = (getf (cdr slot) :initarg)
                           when initarg
                           collect (intern (symbol-name initarg))))
         (base-keys '(width height))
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

       (export ',name)
       )))


;; === Component ===

(defvar *id-gen* 1)
(defun generate-id ()
  (incf *id-gen*)
  *id-gen*)

(defclass vy-component ()
  ((id           :initform (generate-id) :accessor component-id)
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

(defgeneric mount (component parent-comp)
  (:documentation "Recursively mount a component"))


(defgeneric build (component parent-widget)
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

(defmethod mount ((comp vy-component) parent-comp)
  ;; (log:info "Mounting: ~A" comp)
  (setf (parent comp) parent-comp)
  comp)

(defmethod mount ((comp vy-container) parent-comp)
  (call-next-method)
  ;; (log:info "Mounting children: ~A" comp)

  (loop for child in (children comp)
        do (mount child comp))

  comp)

(defmethod build :after ((comp vy-container) parent-widget)
  (declare (ignore parent-widget))
  (let ((parent-widget (root-widget comp)))
    (loop for child in (children comp)
          do (build child parent-widget))))


(defmethod sync ((comp vy-component))
  "Default implementation does nothing"
  nil)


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
