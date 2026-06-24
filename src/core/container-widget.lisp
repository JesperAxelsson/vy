(in-package #:vy.widget)

(defun create-container-widget (w h 
                                &key (parent +null-id+) 
                                     (bg-color nil)
                                     (component-id +null-id+)
                                     (gap 10.0)
                                     (flex-grow 0.0)
                                     (direction +dir-row+)
                                     (justify   +justify-start+)
                                     (align     +align-start+))
  (assert (not (null w)) () "w swould not be null")
  (assert (not (null h)) () "h should not be null")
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
      (let ((w-idx (slot-lookup id-map w-id)))

        ;; Store position 
        (setf (aref xs w-idx) 0.0)
        (setf (aref ys w-idx) 0.0)
        (setf (aref ws w-idx) w)
        (setf (aref hs w-idx) h)

        ;; Store requested size
        (setf (aref gaps w-idx)       gap) 
        (setf (aref flex-grows w-idx) flex-grow)
        (setf (aref layout-masks w-idx)  (make-layout-mask direction justify align))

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
