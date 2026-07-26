(in-package #:vy.widget)


(defun create-toggle-widget (w h bg-color knob-color
                             &key (parent       *parent-widget*)
                                  (component-id *current-component-id*))
  (let* ((w-id  (allocate-widget :parent parent 
                                 :component-id component-id
                                 :type :toggle))
         (bg-prim   (allocate-primitive :color bg-color   :z-level 1))
         (knob-prim (allocate-primitive :color knob-color :z-level 2))
         (payload   (make-toggle-payload))
         )

    ;; Link the primitives together
    (link-primitive bg-prim knob-prim)

    (with-widget w-id
      ;; Core widget data for layout
      (setf %w       w
            %h       h
            %req-w   w
            %req-h   h
            %first-primitive-id bg-prim)
      
      ;; Add meta data
      (setf %primitive-ref (list :bg bg-prim :knob knob-prim)
            %metadata      payload
            %dirty         t)
        
      ;; Link to component
      (when component-id
        (setf %component-id component-id)))
    w-id
    ))


(defun sync-toggle-widget (w-id is-on on-color off-color)
  "Updates the toggle widget's payload and primitive colors, then marks it dirty."
  (with-widget w-id
    (let ((bg-lid (getf %primitive-ref :bg))
          (current-color (if is-on on-color off-color)))
      (setf (toggle-payload-is-on %metadata) is-on)
      (update-primitive bg-lid :color current-color)
      (setf %dirty t))))


(register-widget-callback 
 :toggle :sync
 (lambda (idx x y w h refs meta)
   (declare (ignore idx x y)
            (type toggle-payload meta))
   (let* ((knob-lid (getf refs :knob))
          (is-on    (toggle-payload-is-on meta)))
     
     (let* ((pad 3.0)
            (knob-size (- h (* pad 2.0)))
            (knob-rel-x (if is-on (- w knob-size pad) pad)))

       (update-primitive knob-lid 
                         :rel-x knob-rel-x 
                         :rel-y pad
                         :w knob-size
                         :h knob-size
                         :payload meta)))))



