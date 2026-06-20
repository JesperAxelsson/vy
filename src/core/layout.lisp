(in-package #:vy.layout)


(defmacro do-children ((child-id c-idx p-idx) &body body)
  "Iterates over all children of a parent."
  `(with-wc (id-map first-child-ids next-sibling-ids)
       *widget-context*
     (loop for ,child-id = (aref first-child-ids ,p-idx)
           then (aref next-sibling-ids (slot-lookup id-map ,child-id))
           while (not (null-id-p ,child-id))

           for ,c-idx = (slot-lookup id-map ,child-id)
           do (progn ,@body)
           )
     ))

(defmacro do-children-reverse ((child-id c-idx p-idx) &body body)
  "Iterates over all children of a parent."
  `(with-wc (id-map last-child-ids prev-sibling-ids)
       *widget-context*
     (loop for ,child-id = (aref first-child-ids ,p-idx)
           then (aref next-sibling-ids (slot-lookup id-map ,child-id))
           while (not (null-id-p ,child-id))

           for ,c-idx = (slot-lookup id-map ,child-id)
           do (progn ,@body)
           )
     ))



(defun test-tree ()
  (let ((*widget-context* (create-widget-context))
        (*render-context* (create-render-context))
        )
    (vy.layout:measure-tree (vy.core:test-widgets))))


(defun measure-tree (node-id)
  (declare (type logical-id node-id))
  (with-wc (id-map
            first-child-ids next-sibling-ids
            xs ys ws hs 
            req-ws req-hs gaps flex-grows
            layout-masks)
      *widget-context*
      
    ;; Consider using when-let to skip widget with from a bad generation
    (let ((p-idx (slot-lookup id-map node-id)))
      (when (null p-idx) 
        (format t "Got the wrong generation!")
        (return-from measure-tree)) ;; Generational safety

      (format t "Got parent: ~A~%" (format-id node-id))
      
      
      (multiple-value-bind (dir ;; justify align
                            )
          (unpack-layout-mask (aref layout-masks p-idx))

        (let ((child-count 0)
              (req-width 0.0f0)
              (req-height 0.0f0))
          (do-children (child-id c-idx p-idx)
            (measure-tree child-id)


            (let ((c-w (aref req-ws c-idx))
                  (c-h (aref req-hs c-idx))
                  (gap (aref gaps   p-idx))
                  )
              (ecase dir
                
                (#.+dir-row+
                 (incf req-width c-w)
                 (setf req-height (max req-height c-h))
                 (when (plusp child-count)
                   (format t "Add gap! ~A~%" gap)
                   (incf req-width gap)))
                
                (#.+dir-col+
                 (setf req-width (max req-width c-w))
                 (incf req-height c-h)
                 (when (plusp child-count)
                   (incf req-height gap)))
                
                (#.+dir-absolute+
                 (setf req-width  (max req-width  c-w))
                 (setf req-height (max req-height c-h)))
                ))
            
            ;; Must increase after the loop so gap works as correctly
            (incf child-count)
            )
          
        
          (let ((final-width  (if (plusp child-count) req-width  (aref req-ws p-idx)))
                (final-height (if (plusp child-count) req-height (aref req-hs p-idx))))

            (setf (aref req-ws p-idx) final-width
                  (aref req-hs p-idx) final-height)
    
            (format t "Done parent: ~A ~A ~Ax~A~%" (format-id node-id) child-count final-width final-height))
          )))))

(defun test-tree-layout ()
  (let* ((*widget-context* (create-widget-context))
         (*render-context* (create-render-context))
         (node-id (vy.core:test-widgets))
         )
    (vy.layout:measure-tree node-id)
    (vy.layout:arrange-tree node-id 0.0 0.0 510.0 301.0)))


(defun arrange-tree (node-id actual-x actual-y actual-w actual-h)
  (declare (type logical-id node-id)
           (type single-float actual-x actual-y actual-w actual-h))

  (with-wc (id-map dirty-p
                   first-child-ids next-sibling-ids prev-sibling-ids
                   xs ys ws hs 
                   req-ws req-hs gaps flex-grows
                   layout-masks)
      *widget-context*
   
    (let ((p-idx (slot-lookup id-map node-id)))
      (when (null p-idx) 
        (format t "Got the wrong generation in arrange-tree!")
        (return-from arrange-tree)) ;; Generational safety

      (format t "Arrange parent: ~A~%" (format-id node-id))
      
      ;; Fetch the old geometry
      (let ((old-x (aref xs p-idx))
            (old-y (aref ys p-idx))
            (old-w (aref ws p-idx))
            (old-h (aref hs p-idx)))
                      
        ;; Only write and mark dirty if something ACTUALLY changed
        (unless (and (= old-x actual-x)
                     (= old-y actual-y)
                     (= old-w actual-w)
                     (= old-h actual-h))
                                  
          (setf (aref xs p-idx) actual-x
                (aref ys p-idx) actual-y
                (aref ws p-idx) actual-w
                (aref hs p-idx) actual-h
                
                ;; Tell the sync loop to push this to the GPU.
                (aref dirty-p p-idx) t)))

      ;; Check if I have no children, stop here.
      (when (null-id-p (aref first-child-ids p-idx))
        (return-from arrange-tree))

      (multiple-value-bind (dir justify align)
          (unpack-layout-mask (aref layout-masks p-idx))

        (ecase dir
                
          (#.+dir-absolute+
           (do-children (c-lid c-idx p-idx)
             (let ((c-x (aref xs     c-idx))
                   (c-y (aref ys     c-idx))
                   (c-w (aref req-ws c-idx))
                   (c-h (aref req-hs c-idx))
                   )
               (arrange-tree c-lid
                             (+ actual-x c-x)
                             (+ actual-y c-y)
                             c-w
                             c-h
                             )
               ))
           )

          (#.+dir-row+
           (layout-direction p-idx t 
                             justify align
                             actual-x actual-y actual-w actual-h
                             gaps flex-grows req-ws req-hs))
                
          (#.+dir-col+
           (layout-direction p-idx nil
                             justify align
                             actual-x actual-y actual-w actual-h
                             gaps flex-grows req-ws req-hs)
           )
          )
        ))))



;; If we need some more speed we can use main-axis and cross-axis
;; and get rid of the if statements.
(defun layout-direction (p-idx is-row-p justify-val align-val
                         actual-x actual-y actual-w actual-h 
                         gaps flex-grows req-ws req-hs)
  (let* ((parent-gap (aref gaps p-idx))
         (actual-main (if is-row-p actual-w actual-h))
         (actual-cross (if is-row-p actual-h actual-w))
         (req-mains (if is-row-p req-ws req-hs))
         (req-crosses (if is-row-p req-hs req-ws))

         (left-over (max 0.0f0 (- actual-main (aref req-mains p-idx))))
         (total-flex 0.0f0)
        
         (cursor (if is-row-p actual-x actual-y)))
              
             (cond
               ;; Add #. reader macro later...
               ((= justify-val +justify-end+)    (incf cursor left-over))
               ;; Eh, compiler is acting up again :(
               ;; ((= justify-val +justify-center+) (incf cursor (/ left-over 2.0f0)))
               )
    
    ;; Pass 1: Sum up all the flex-grow values of the children 
    (do-children (c-lid c-idx p-idx)
      (incf total-flex (aref flex-grows c-idx)))
             
    ;; Pass 2: Place the children
    (do-children (c-lid c-idx p-idx)
      (let* ((c-req-m (aref req-mains   c-idx))
             (c-req-c (aref req-crosses c-idx))
             (c-flex  (aref flex-grows  c-idx))
                      
             (flex-bonus (if (plusp total-flex)
                             (* left-over (/ c-flex total-flex))
                             0.0f0))
             (final-main (+ c-req-m flex-bonus))
             
             ;; --- Align Logic ---
             (final-cross (if (= align-val +align-stretch+)
                              actual-cross
                              c-req-c))
             (cross-offset (cond 
                             ((= align-val +align-end+)    (- actual-cross final-cross))
                             ((= align-val +align-center+) (/  (- actual-cross final-cross) 2.0f0))
                             (t 0.0f0)))

             (cross-pos (+ (if is-row-p actual-y actual-x) cross-offset)))

        ;; Route output
        (if is-row-p 
            (arrange-tree c-lid cursor    cross-pos final-main  final-cross)
            (arrange-tree c-lid cross-pos cursor    final-cross final-main)
            )

        (incf cursor (+ final-main parent-gap))
        ))))

