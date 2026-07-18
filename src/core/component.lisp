(in-package #:vy.component)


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
   (width        :initform nil           :accessor component-width  :initarg :width)
   (height       :initform nil           :accessor component-height :initarg :height)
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

(defmethod mark-dirty ((comp vy-component))
  (setf (widget-dirty-p (root-widget comp)) t))


;; --- Handle ui events ---

(defmethod handle-ui-event ((comp vy-component) (event (eql :mouse-enter)) &rest args &key &allow-other-keys)
  (setf (widget-state (root-widget comp))
        (logior (widget-state (root-widget comp)) +state-hover+))
  (mark-dirty comp)

  ;; (log:info "Mouse enter! ~A" (component-id comp))
  
  ;; Bubble!
  (when (parent comp)
    (apply #'handle-ui-event (parent comp) event args)))


(defmethod handle-ui-event ((comp vy-component) (event (eql :mouse-leave)) &rest args &key &allow-other-keys)
  ;; TODO: Clear for real and not remove other states!
  (setf (widget-state (root-widget comp)) 0)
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


