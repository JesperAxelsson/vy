(in-package #:vy.component)

(defcomponent text-input (vy-component)
  ((buffer     :initform (make-instance 'text-buffer) :accessor input-buffer)
   (payload    :initform (make-text-payload)          :accessor payload)
   (font-size  :initform 16.0                         :accessor font-size  :initarg :font-size)
   (color      :initform #xFFFFFFFF                   :accessor color      :initarg :color)
   ))

(defmethod initialize-instance :after ((comp text-input) 
                                       &key 
                                       (text ""))
  (setf (text (input-buffer comp)) text))

(defmethod text ((comp text-input))
  (text (input-buffer comp)))

(defmethod (setf text) (val (comp text-input))
  (setf (text (input-buffer comp)) val)
  (mark-dirty comp))


(defmethod build ((comp text-input) parent-widget)
  "Allocates the widget and the text primitive to draw the buffer."
  (let ((wid (create-text-input-widget :parent       parent-widget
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


(defmethod sync ((comp text-input))
  (when-let ((w-id (valid-id-p   (root-widget comp)))
             (buf  (input-buffer comp)))
    (sync-text-input-widget w-id (text buf) (font-size comp) (cursor-pos buf))))


(defmethod handle-ui-event ((comp text-input) (event (eql :mouse-down)) &key &allow-other-keys)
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
      (mark-dirty comp))))
