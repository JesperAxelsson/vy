(in-package #:vy.widget)


(defun create-toggle-widget (w h bg-color knob-color is-on 
                             &key (parent +null-id+)
                                  (component-id +null-id+))
  
  (let* ((w-id  (allocate-widget :parent parent :component-id component-id))
         (bg-prim   (allocate-primitive :color bg-color   :z-level 1))
         (knob-prim (allocate-primitive :color knob-color :z-level 2))
         )

    ;; Link the primitives together
    (link-primitive bg-prim knob-prim)

    (with-widget w-id
        ;; Core widget data for layout
        (setf %x       0.0)
        (setf %y       0.0)
        (setf %w       w)
        (setf %h       h)
        (setf %req-w   w)
        (setf %req-h   h)
        (setf %first-primitive-id bg-prim)

        ;; Add meta data
        (setf %type          :toggle)
        (setf %primitive-ref (list :bg bg-prim :knob knob-prim))
        (setf %metadata      (list :is-on is-on))
        
        ;; Link to component
        (when component-id
          (setf %component-id component-id)))
    w-id
    ))

(register-widget-callback 
 :toggle :sync
 (lambda (idx x y w h refs meta)
   (declare (ignore idx x y))
   (let* ((knob-lid (getf refs :knob))
          (is-on    (getf meta :is-on)))
     
     (let* ((pad 3.0)
            (knob-size (- h (* pad 2.0)))
            (knob-rel-x (if is-on (- w knob-size pad) pad)))

       (update-primitive knob-lid 
                         :rel-x knob-rel-x 
                         :rel-y pad
                         :w knob-size
                         :h knob-size)))))



