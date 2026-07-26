(in-package #:vy.widget)

(defun create-container-widget (w h
                                &key (parent       *parent-widget*)
                                     (component-id *current-component-id*)
                                     (bg-color     nil)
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
                               :type :container))
        (safe-w (if w (float w) 0.0))
        (safe-h (if h (float h) 0.0)))
    (with-widget w-id

      ;; Store position
      (setf %w     safe-w
            %h     safe-h
            %req-w safe-w
            %req-h safe-h)

      ;; Layout parameters
      (setf %gap       gap)
      (setf %flex-grow flex-grow)
      (set-padding 10.0)

      ;; Determine the layout mask
      (setf %layout-mask (make-layout-mask direction justify align))

      (when w (add-size-flag +size-fixed-w+))
      (when h (add-size-flag +size-fixed-h+))

      (when scrollable
        (if (= direction +dir-col+)
            (add-size-flag  +size-fixed-w+)
            (add-size-flag  +size-fixed-h+)))

      (if bg-color
          (let ((bg-prim (allocate-primitive :color bg-color :z-level 0)))
            (setf %first-primitive-id bg-prim))
          (setf %first-primitive-id +null-id+))

      (setf %dirty t))
    w-id)
  )
