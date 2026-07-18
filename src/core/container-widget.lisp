(in-package #:vy.widget)

(defun create-container-widget (w h 
                                &key (parent       +null-id+) 
                                     (bg-color     nil)
                                     (component-id +null-id+)
                                     (gap          10.0)
                                     (flex-grow     0.0)
                                     (direction    +dir-row+)
                                     (justify      +justify-start+)
                                     (align        +align-start+)
                                     (scrollable   nil))
  
  (assert (not (null parent)) () "parent sparentould not be null")
  (assert (not (null component-id)) () "component-id scomponent-idould not be null")
  
  (let ((w-id (allocate-widget :parent parent
                               :component-id component-id
                               :type :container)))
    (with-widget w-id
      (let ((safe-w (if w (float w) 0.0))
            (safe-h (if h (float h) 0.0)))

        ;; Store position 
        (setf %x     0.0
              %y     0.0
              %w     safe-w
              %h     safe-h
              %req-w safe-w
              %req-h safe-h)

        ;; Layout parameters
        (setf %gap       gap) 
        (setf %flex-grow flex-grow)

        ;; Determine the layout mask
        (let ((mask (make-layout-mask direction justify align) )
              (size-flags 0))

          (when w (setf size-flags (logior size-flags +size-fixed-w+)))
          (when h (setf size-flags (logior size-flags +size-fixed-h+)))

          (when scrollable
            (if (= direction +dir-col+)
                (setf size-flags (logior size-flags +size-fixed-w+))                
                (setf size-flags (logior size-flags +size-fixed-h+))))
          
          (update-layout-mask mask +size-byte+ size-flags)

          (setf %layout-mask mask))

        (if bg-color
            (let ((bg-prim (allocate-primitive :color bg-color :z-level 0)))
              (setf %first-primitive-id bg-prim))
            (setf %first-primitive-id +null-id+)
            )

        (setf %dirty t))
      w-id))
  )
