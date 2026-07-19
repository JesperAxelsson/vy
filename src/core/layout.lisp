(in-package #:vy.layout)

(defun measure-tree (node-id &optional available-w available-h)
  (declare (type logical-id node-id))
  (with-wc (id-map types metadata
                   first-child-ids next-sibling-ids
                   xs ys ws hs 
                   content-ws content-hs
                   pad-ls pad-rs pad-ts pad-bs
                   req-ws req-hs gaps flex-grows
                   layout-masks)
      *widget-context*
      
    ;; Consider using when-let to skip widget with from a bad generation
    (let ((p-idx (slot-lookup id-map node-id)))
      (when (null p-idx) 
        (return-from measure-tree)) ;; Generational safety
      
      (let* ((pad-r (aref pad-rs p-idx))
             (pad-l (aref pad-ls p-idx))
             (pad-t (aref pad-ts p-idx))
             (pad-b (aref pad-bs p-idx))
             
             (size-flags (ldb +size-byte+ (aref layout-masks p-idx)))
             (is-fixed-w (not (zerop (logand size-flags +size-fixed-w+))))
             (is-fixed-h (not (zerop (logand size-flags +size-fixed-h+)))))

        ;; --- THE CALLBACK CHECK ---
        ;; If the widget has a custom measure callback (like Text), let is size itself!
        (when-let ((measure-cb (get-widget-callback (aref types p-idx) :measure)))
          (funcall measure-cb p-idx (aref metadata p-idx) available-w available-h)
          (return-from measure-tree))
                   
        ;; --- NORMAL CONTAINER MATH ---
        ;; Calculate what constraints to pass down to children
        (let ((child-avail-w (if is-fixed-w 
                                 (max 0.0 (- (aref req-ws p-idx) pad-l pad-r)) 
                                 (when available-w (max 0.0 (- available-w pad-l pad-r)))
                                 ))
              (child-avail-h (if is-fixed-h 
                                 (max 0.0 (- (aref req-hs p-idx) pad-t pad-b))
                                 (when available-h (max 0.0 (- available-h pad-t pad-b)))
                                 ))
              )
          
          (multiple-value-bind (dir)
              (unpack-layout-mask (aref layout-masks p-idx))

            (let ((child-count 0)
                  (req-width 0.0f0)
                  (req-height 0.0f0))
              (do-children (child-id c-idx p-idx)
                (measure-tree child-id child-avail-w child-avail-h)

                (let ((c-w (aref req-ws c-idx))
                      (c-h (aref req-hs c-idx))
                      (gap (aref gaps   p-idx)))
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
                    ))
            
                ;; Must increase after the loop so gap works as correctly
                (incf child-count)
                )
        
              (let* ((final-width  (if (plusp child-count) req-width  (aref req-ws p-idx)))
                     (final-height (if (plusp child-count) req-height (aref req-hs p-idx))))
            
                ;; Add padding
                (incf final-width  (+ pad-l pad-r))
                (incf final-height (+ pad-t pad-b))

                ;; Set content size
                (setf (aref content-ws p-idx) final-width
                      (aref content-hs p-idx) final-height)

                ;; Set inner size
                (setf (aref req-ws p-idx) (if is-fixed-w (aref req-ws p-idx) final-width)
                      (aref req-hs p-idx) (if is-fixed-h (aref req-hs p-idx) final-height)))
              )))))))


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


(defun arrange-tree (node-id rel-x rel-y actual-w actual-h)
  (declare (type logical-id node-id)
           (type single-float rel-x rel-y actual-w actual-h))

  (with-wc (id-map dirty-p
                   first-child-ids 
                   xs ys ws hs 
                   rel-xs rel-ys
                   pad-ls pad-rs pad-ts pad-bs
                   req-ws req-hs gaps flex-grows
                   layout-masks)
      *widget-context*
   
    (let ((p-idx (slot-lookup id-map node-id)))
      (when (null p-idx) 
        ;; (log:error "Got the wrong generation in arrange-tree!")
        (return-from arrange-tree)) ;; Generational safety

      ;; Fetch the old geometry
      (let ((old-x (aref rel-xs p-idx))
            (old-y (aref rel-ys p-idx))
            (old-w (aref ws p-idx))
            (old-h (aref hs p-idx)))
                      
        ;; Only write and mark dirty if something ACTUALLY changed
        (unless (and (= old-x rel-x)
                     (= old-y rel-y)
                     (= old-w actual-w)
                     (= old-h actual-h))
                                  
          (setf (aref rel-xs p-idx) rel-x
                (aref rel-ys p-idx) rel-y
                (aref ws     p-idx) actual-w
                (aref hs     p-idx) actual-h
                
                ;; Tell the sync loop to push this to the GPU.
                (aref dirty-p p-idx) t)))

      ;; Check if I have no children, stop here.
      (when (null-id-p (aref first-child-ids p-idx))
        (return-from arrange-tree))

      ;; Setup the inner box (Content Area)
      (multiple-value-bind (inner-x inner-y inner-w inner-h) 
          (calculate-inner p-idx 0.0 0.0 actual-w actual-h)

        (multiple-value-bind (dir justify align)
            (unpack-layout-mask (aref layout-masks p-idx))

          ;; (log:info "Widget ~A unpacked direction: ~A" node-id dir)
          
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
                               inner-x inner-y inner-h 
                               actual-w 
                               gaps flex-grows req-ws req-hs)
             )
                
            (#.+dir-col+
             (layout-direction p-idx nil
                               justify align
                               inner-y inner-x inner-w
                               actual-h
                               gaps flex-grows req-hs req-ws)
             )
            )
          )))))



;; If we need some more speed we can use main-axis and cross-axis
;; and get rid of the if statements.
(defun layout-direction (p-idx is-row-p justify-val align-val
                         main-start cross-start inner-cross
                         actual-main 
                         gaps flex-grows req-mains req-crosses)
  (let* ((parent-gap  (aref gaps p-idx))
         (total-flex  0.0f0)
         (total-req   0.0f0)
         (child-count 0)
         )
              
    
    ;; Pass 1: Sum up all the flex-grow values of the children and required child space
    (do-children (c-lid c-idx p-idx)
      (incf total-flex (aref flex-grows c-idx))
      (incf total-req  (aref req-mains  c-idx))
      (incf child-count))

    ;; Include gaps in the required space
    (when (plusp child-count) 
      (incf total-req (* parent-gap (1- child-count))))
             
    (let* ((left-over (max 0.0f0 (- actual-main total-req)))
           (cursor main-start))
      (cond
        ;; Add #. reader macro later...
        ((= justify-val +justify-end+)    (incf cursor left-over))
        ((= justify-val +justify-center+) (incf cursor (/ left-over 2.0f0)))
        )
    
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

               (cross-pos (+ cross-start cross-offset)))

          ;; Route output
          (if is-row-p 
              (arrange-tree c-lid cursor    cross-pos final-main  final-cross)
              (arrange-tree c-lid cross-pos cursor    final-cross final-main)
              )

          (incf cursor (+ final-main parent-gap))
          )))))


(defun transform-and-clip-tree (node-id parent-abs-x parent-abs-y
                                parent-clip-x parent-clip-y 
                                parent-clip-w parent-clip-h)
  (declare (type logical-id node-id)
           (type single-float parent-abs-x parent-abs-y 
                 parent-clip-x parent-clip-y 
                 parent-clip-w parent-clip-h))
  
  (with-wc (id-map first-child-ids 
                   rel-xs rel-ys xs ys ws hs 
                   clip-xs clip-ys clip-ws clip-hs
                   scroll-xs scroll-ys dirty-p)
      *widget-context*
   
    (let ((p-idx (slot-lookup id-map node-id)))
      (when (null p-idx) 
        ;; (log:error "Got the wrong generation in arrange-tree!")
        (return-from transform-and-clip-tree)) ;; Generational safety

      (let* ((my-abs-x (+ parent-abs-x (aref rel-xs p-idx)))
             (my-abs-y (+ parent-abs-y (aref rel-ys p-idx)))
             (my-w (aref ws p-idx))
             (my-h (aref hs p-idx))
            
             (cx (max my-abs-x parent-clip-x))
             (cy (max my-abs-y parent-clip-y))
             (c-right  (min (+ my-abs-x my-w) (+ parent-clip-x parent-clip-w)))
             (c-bottom (min (+ my-abs-y my-h) (+ parent-clip-y parent-clip-h)))

             (cw (max 0.0f0 (- c-right  cx)))
             (ch (max 0.0f0 (- c-bottom cy)))
             )
        
        (unless (and (= (aref xs p-idx) my-abs-x)
                     (= (aref ys p-idx) my-abs-y)
                     (= (aref clip-xs p-idx) cx)
                     (= (aref clip-ys p-idx) cy)
                     (= (aref clip-ws p-idx) cw)
                     (= (aref clip-hs p-idx) ch))
          
          (setf (aref xs p-idx) my-abs-x
                (aref ys p-idx) my-abs-y
                (aref clip-xs p-idx) cx
                (aref clip-ys p-idx) cy
                (aref clip-ws p-idx) cw
                (aref clip-hs p-idx) ch
                
                ;; Clip has changed, mark as dirty
                (aref dirty-p p-idx) t))

        (when (null-id-p (aref first-child-ids p-idx))
          (return-from transform-and-clip-tree))
        
        (let ((content-origin-x (- my-abs-x (aref scroll-xs p-idx)))
              (content-origin-y (- my-abs-y (aref scroll-ys p-idx))))
          (do-children (c-lid c-idx p-idx)
            (transform-and-clip-tree c-lid 
                                     content-origin-x 
                                     content-origin-y
                                     cx cy cw ch)))
        ))))
