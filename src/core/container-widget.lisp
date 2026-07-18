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
  
  (let* ((w-id (allocate-widget :parent parent
                                :component-id component-id)))
    (with-wc (id-map dirty-p types
                     xs ys ws hs
                     req-ws req-hs gaps
                     flex-grows layout-masks
                     first-primitive-ids component-ids)
        *widget-context*
      (let ((w-idx (slot-lookup id-map w-id))
            (safe-w (if w (float w) 0.0))
            (safe-h (if h (float h) 0.0)))

        ;; Store position 
        (setf (aref xs w-idx) 0.0
              (aref ys w-idx) 0.0
              (aref ws w-idx) safe-w
              (aref hs w-idx) safe-h
              (aref req-ws w-idx) safe-w
              (aref req-hs w-idx) safe-h)

        ;; Store requested size
        (setf (aref req-ws w-idx) w
              (aref req-hs w-idx) h)

        ;; Layout parameters
        (setf (aref gaps w-idx)       gap) 
        (setf (aref flex-grows w-idx) flex-grow)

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

          (setf (aref layout-masks w-idx) mask))
        

        (setf (aref types w-idx) :container)

        (if bg-color
            (let ((bg-prim (allocate-primitive 0.0 0.0 0.0 0.0
                                               bg-color 0)))
              (setf (aref first-primitive-ids w-idx) bg-prim))
            (setf (aref first-primitive-ids w-idx) +null-id+)
            )

        (setf (aref dirty-p w-idx) t))
      w-id))
  )
