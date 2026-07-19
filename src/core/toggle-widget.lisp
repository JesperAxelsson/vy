(in-package #:vy.widget)


(defun create-toggle-widget (w h bg-color knob-color payload
                             &key (parent +null-id+)
                                  (component-id +null-id+))
  (declare (type toggle-payload payload))
  
  (let* ((w-id  (allocate-widget :parent parent 
                                 :component-id component-id
                                 :type :toggle))
         (bg-prim   (allocate-primitive :color bg-color   :z-level 1))
         (knob-prim (allocate-primitive :color knob-color :z-level 2))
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



