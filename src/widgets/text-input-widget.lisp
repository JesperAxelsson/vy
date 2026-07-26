(in-package #:vy.widget)

(defun create-text-input-widget (&key (parent       *parent-widget*)
                                      (component-id *current-component-id*)
                                      (w            200.0)
                                      (h            32.0)
                                      (bg-color     #x222222FF)
                                      (text-color   #xFFFFFFFF)
                                      (cursor-color #xFF0000FF)
                                      )
  "Allocated a text input widget"
  
  (let* ((w-id (allocate-widget :parent       parent
                                :component-id component-id
                                :type :text-input))
         (payload     (make-text-payload))
         (bg-prim     (allocate-primitive :color bg-color     :z-level 1 :type :rect))
         (text-prim   (allocate-primitive :color text-color   :z-level 2 :type :text
                                          :payload payload))
         (cursor-prim (allocate-primitive :color cursor-color :z-level 3 :type :rect))
         )

    (link-primitive bg-prim   text-prim)
    (link-primitive text-prim cursor-prim)

    (with-widget w-id
      (setf %w (float w)
            %h (float h)
            %req-w (float w)
            %req-h (float h)
            %first-primitive-id bg-prim
            %primitive-ref (list :bg bg-prim :text text-prim :cursor cursor-prim)
            %metadata payload
            %dirty t)
      (add-size-flag +size-fixed-both+))
    w-id))

(defun sync-text-input-widget (w-id text font-size cursor-pos)
  "Update the text widget's payload and marks it dirty"
  (with-widget w-id
    (setf (text-payload-text       %metadata) (princ-to-string text)
          (text-payload-font-size  %metadata) (float font-size)
          (text-payload-cursor-pos %metadata) cursor-pos
          %dirty t)))

(register-widget-callback
 :text-input :sync
 (lambda (idx x y w h refs meta)
   (declare (ignore x y)
            (type text-payload meta))
   (let* ((text-lid   (getf refs :text))
          (cursor-lid (getf refs :cursor))
          (font-size  (text-payload-font-size  meta))
          (cursor-pos (text-payload-cursor-pos meta))

          ;; Extract the logical ID of this widget to cross-check global focus
          (my-lid (reverse-lookup idx))
          (is-focused (with-widget my-lid
                        (has-state-p +state-focused+)))

          ;; Layout offset inside the box
          (pad-l 8.0)
          (pad-t 8.0)
          (char-w (* font-size *monospace-ratio*))
          (cursor-x (+ pad-l (* cursor-pos char-w))))

     ;; Update text string and position
     (update-primitive text-lid
                       :rel-x pad-l
                       :rel-y pad-t
                       :w (max 0.0 (- w (* pad-l 2.0)))
                       :h (max 0.0 (- h (* pad-t 2.0)))
                       :payload meta)

     ;; Update cursor position and toggle visibility
     (update-primitive cursor-lid
                       :rel-x cursor-x
                       :rel-y pad-t
                       :w (if is-focused 2.0 0.0)
                       :h font-size)

     )
   ))
