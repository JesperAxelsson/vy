(in-package #:vy.component)

(defclass text-input (vy-component)
  ((buffer     :initform (make-instance 'text-buffer) :accessor input-buffer)
   (payload    :initform (make-text-payload)          :accessor payload)
   ;; (font-size  :initform 16.0                         :accessor font-size  :initarg :font-size)
   (color      :initform #xFFFFFFFF                   :accessor color      :initarg :color)
   ))

(defmethod initialize-instance :after ((comp text-input) 
                                       &key 
                                       (text      "")
                                       (font-size 16.0)
                                       )
  (setf (text (input-buffer comp)) text)

  (let ((p (payload comp)))
    (setf (text-payload-text      p) (princ-to-string text)
          (text-payload-font-size p) (float font-size))
    ))

(defmethod build ((comp text-input) parent-widget)
  "Allocates the widget and the text primitive to draw the buffer."
  (let ((wid (create-text-input-widget (payload comp)
                                       :parent       parent-widget
                                       :component-id (component-id comp)
                                       ;; :font-size    (font-size comp)
                                       :text-color   (color comp)
                                       ;; :text         (text (input-buffer comp))
                                       )))
    (setf (root-widget comp) wid)

    (with-widget wid
      (set-padding 5.0))
    
    wid)
  )


(defmethod handle-ui-event ((comp text-input) (event (eql :mouse-down)) &key &allow-other-keys)
  ;; (with-widget (root-widget comp)
  ;; (add-state +state-pressed+))
  
  ;; (mark-dirty comp)
  ;; (log:info "Mouse down ~A" (component-id comp))
  
  t)

(defmethod handle-ui-event ((comp text-input) (event (eql :key-down)) &key key modifiers &allow-other-keys)
  ;; (with-widget (root-widget comp))
  
  (let ((buf (input-buffer comp))
        (dirty nil))
    
    (case key
      (:left      (move-cursor buf -1)  (setf dirty t))
      (:right     (move-cursor buf  1)  (setf dirty t))
      (:backspace (delete-backward buf) (setf dirty t))
      (:delete    (delete-forward  buf) (setf dirty t))
      (otherwise
       (let ((name (symbol-name key)))
         (when (= (length name) 1)
           (let ((char (char name 0)))
             (unless (member :shift modifiers)
               (setf char (char-downcase char)))
    
             (insert-char buf char)
             (setf dirty t)))))
      )
  
    (when dirty
      (let ((p (payload comp)))
        ;; Sync text buffer and text-payload
        (setf (text-payload-text p)       (text buf)
              (text-payload-cursor-pos p) (cursor-pos buf)))
      (mark-dirty comp)))
  ;; (log:info "Mouse down ~A" (component-id comp))
  
  )
