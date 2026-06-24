(in-package #:vy.layout)



(defun measure-tree (node-id)
  (declare (type logical-id node-id))
  (with-wc (id-map
            first-child-ids next-sibling-ids
            xs ys ws hs 
            pad-ls pad-rs pad-ts pad-bs
            req-ws req-hs gaps flex-grows
            layout-masks)
      *widget-context*
      
    ;; Consider using when-let to skip widget with from a bad generation
    (let* ((p-idx (slot-lookup id-map node-id))
           (pad-l (aref pad-ls p-idx))
           (pad-r (aref pad-rs p-idx))
           (pad-t (aref pad-ts p-idx))
           (pad-b (aref pad-bs p-idx))
           )
      (when (null p-idx) 
        (return-from measure-tree)) ;; Generational safety

      (multiple-value-bind (dir)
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
                   (incf req-width gap)))
                
                (#.+dir-col+
                 (setf req-width (max req-width c-w))
                 (incf req-height c-h)
                 (when (plusp child-count)
                   (incf req-height gap)))
                
                (#.+dir-absolute+
                 (setf req-width  (max req-width  c-w))
                 (setf req-height (max req-height c-h)))
                )
              )
            
            ;; Must increase after the loop so gap works as correctly
            (incf child-count)
            )
          
        
          (let ((final-width  (if (plusp child-count) req-width  (aref req-ws p-idx)))
                (final-height (if (plusp child-count) req-height (aref req-hs p-idx))))
            
            ;; Add padding
            (setf req-width  (+ req-width  pad-l pad-r))
            (setf req-height (+ req-height pad-t pad-b))

            (setf (aref req-ws p-idx) final-width
                  (aref req-hs p-idx) final-height))
          )))))


(declaim (inline calculate-inner))
(defun calculate-inner (idx actual-x actual-y actual-w actual-h)
  (declare (type single-float actual-x actual-y actual-w actual-h)
           (type physical-id))
  (with-wc (pad-ls pad-rs pad-ts pad-bs)
      *widget-context*

    (let ((inner-x (+ actual-x (aref pad-ls idx)))
          (inner-y (+ actual-y (aref pad-ts idx)))
          (inner-w (max 0.0f0 (- actual-w 
                                 (aref pad-ls idx)
                                 (aref pad-rs idx))))
          (inner-h (max 0.0f0 (- actual-h
                                 (aref pad-ts idx)
                                 (aref pad-bs idx)))))
      
      (values inner-x inner-y inner-w inner-h))))


(defun arrange-tree (node-id actual-x actual-y actual-w actual-h)
  (declare (type logical-id node-id)
           (type single-float actual-x actual-y actual-w actual-h))

  (with-wc (id-map dirty-p
                   first-child-ids 
                   xs ys ws hs 
                   pad-ls pad-rs pad-ts pad-bs
                   req-ws req-hs gaps flex-grows
                   layout-masks)
      *widget-context*
   
    (let ((p-idx (slot-lookup id-map node-id)))
      (when (null p-idx) 
        ;; (log:error "Got the wrong generation in arrange-tree!")
        (return-from arrange-tree)) ;; Generational safety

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

      ;; Setup the inner box (Content Area)
      (multiple-value-bind (inner-x inner-y inner-w inner-h) 
          (calculate-inner p-idx actual-x actual-y actual-w actual-h)

        (multiple-value-bind (dir justify align)
            (unpack-layout-mask (aref layout-masks p-idx))

          (ecase dir
                
            (#.+dir-absolute+
             (do-children (c-lid c-idx p-idx)
               (arrange-tree c-lid
                             (+ inner-x (aref xs c-idx))
                             (+ inner-y (aref ys c-idx))
                             (aref req-ws c-idx)
                             (aref req-hs c-idx)
                             )
               )
             )

            (#.+dir-row+
             (layout-direction p-idx t 
                               justify align
                               inner-x inner-y inner-w inner-h
                               gaps flex-grows req-ws req-hs)
             )
                
            (#.+dir-col+
             (layout-direction p-idx nil
                               justify align
                               inner-x inner-y inner-w inner-h
                               gaps flex-grows req-ws req-hs)
             )
            )
          )))))



;; If we need some more speed we can use main-axis and cross-axis
;; and get rid of the if statements.
(defun layout-direction (p-idx is-row-p justify-val align-val
                         inner-x inner-y inner-w inner-h 
                         gaps flex-grows req-ws req-hs)
  (let* ((parent-gap  (aref gaps p-idx))
         (inner-main  (if is-row-p inner-w inner-h))
         (inner-cross (if is-row-p inner-h inner-w))
         (req-mains   (if is-row-p req-ws  req-hs))
         (req-crosses (if is-row-p req-hs  req-ws))

         (left-over (max 0.0f0 (- inner-main (aref req-mains p-idx))))
         (total-flex 0.0f0)
        
         (cursor (if is-row-p inner-x inner-y)))
              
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
                              inner-cross
                              c-req-c))
             (cross-offset (cond 
                             ((= align-val +align-end+)    (- inner-cross final-cross))
                             ((= align-val +align-center+) (/  (- inner-cross final-cross) 2.0f0))
                             (t 0.0f0)))

             (cross-pos (+ (if is-row-p inner-y inner-x) cross-offset)))

        ;; Route output
        (if is-row-p 
            (arrange-tree c-lid cursor    cross-pos final-main  final-cross)
            (arrange-tree c-lid cross-pos cursor    final-cross final-main)
            )

        (incf cursor (+ final-main parent-gap))
        ))))

