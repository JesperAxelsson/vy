(in-package #:vy.component)


;; === Component ===


(defclass vy-component ()
  ((id           :initform 0         :accessor component-id)
   (root-widget  :initform +null-id+ :accessor root-widget)
   (parent       :initform nil       :accessor parent)
   (children     :initform nil       :accessor children)
   ))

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

(defgeneric build (vy-component parent-widget &key)
  (:documentation "Recursively build a component"))


(defgeneric handle-ui-event (vy-component event)
  (:documentation "Takes a fat event and handles it,
return t   to stop propagation
return nil to continue  propagation"))


(defgeneric mark-dirty (vy-component)
  (:documentation "Mark components widgets as dirty"))


(defgeneric destroy (vy-component)
  (:documentation "Tears down component and free all children"))


;; === Base implementation === 

(defmethod mark-dirty ((comp vy-component))
  (setf (widget-dirty-p (root-widget comp)) t))


;; --- Handle ui events ---

(defmethod handle-ui-event ((comp vy-component) (event (eql :mouse-enter)))
  (setf (widget-state (root-widget comp))
        (logior (widget-state (root-widget comp)) +state-hover+))
  (mark-dirty comp)

  (log:info "Mouse enter! ~A" (component-id comp))
  
  ;; Bubble!
  (when (parent comp)
    (handle-ui-event (parent comp) event)))


(defmethod handle-ui-event ((comp vy-component) (event (eql :mouse-leave)))
  ;; TODO: Clear for real and not remove other states!
  (setf (widget-state (root-widget comp)) 0)
  (mark-dirty comp)
  
  (log:info "Mouse leave ~A" (component-id comp))

  ;; Bubble!
  (when (parent comp)
    (handle-ui-event (parent comp) event)))


(defmethod handle-ui-event ((comp vy-component) event)
  ;; Bubble!
  (when (parent comp)
    (handle-ui-event (parent comp) event)))


;; --- Detroy ---

(defmethod destroy (comp)
  (dolist (child (children comp))
    (destroy child))
  
  (when-let ((root (valid-id-p (root-widget comp))))
    (widget-remove root))

  (when *component-registry*
    (deregister-component *component-registry* (component-id comp)))
  )


