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

    (with-wc (id-map first-primitive-ids component-ids
                     xs ys ws hs req-ws req-hs
                     types primitive-refs metadata)
        *widget-context*
      (let ((w-idx (slot-lookup id-map w-id)))
        ;; Core widget data for layout
        (setf (aref xs w-idx) 0.0)
        (setf (aref ys w-idx) 0.0)
        (setf (aref ws w-idx) w)
        (setf (aref hs w-idx) h)
        (setf (aref req-ws w-idx) w)
        (setf (aref req-hs w-idx) h)
        (setf (aref first-primitive-ids w-idx) bg-prim)

        ;; Add meta data
        (setf (aref types w-idx) :toggle)
        (setf (aref primitive-refs w-idx) (list :bg bg-prim :knob knob-prim))
        (setf (aref metadata w-idx) (list :is-on is-on))
        
        ;; Link to component
        (when component-id
          (setf (aref component-ids w-idx) component-id))

        ))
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



