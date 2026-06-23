(in-package #:vy.widget)

;; Use defvar in the release later. Maybe...
(defvar *widget-context* nil)

(define-soa widget-context
  :prefix wc
  :scalars (;; The Widget ID generator
            (id-map slot-map (make-initialized-slot-map))
            ;; Top of the tree
            (root-id logical-id 0))

  :arrays (;; Core Identity
           (types   keyword    :standard)
           (states  state-mask 0)
           (dirty-p boolean    t)

           ;; Topology (widget graph)
           (parent-ids       logical-id +null-id+)
           (first-child-ids  logical-id +null-id+)
           (last-child-ids   logical-id +null-id+)
           (next-sibling-ids logical-id +null-id+)
           (prev-sibling-ids logical-id +null-id+)

           ;; Geometry
           (xs single-float 0.0)
           (ys single-float 0.0)
           (ws single-float 0.0)
           (hs single-float 0.0)

           ;; Layout
           (req-ws        single-float 0.0)
           (req-hs        single-float 0.0)
           (gaps          single-float 0.0)
           (flex-grows    single-float 0.0)
           (layout-masks  layout-mask    0)

           ;; Render Link
           (first-primitive-ids logical-id +null-id+)
           (primitive-refs      list       nil)
           
           ;; UI Link
           (component-ids       logical-id +null-id+)

           ;; Meta data
           (metadata            list       nil)
           ))

  
;; === Properties ===

(defmacro define-widget-property (prop source)
  `(define-property *widget-context* widget wc-id-map ,prop ,source))

(define-widget-property x            wc-xs)
(define-widget-property y            wc-ys)
(define-widget-property w            wc-ws)
(define-widget-property h            wc-hs)
(define-widget-property gap          wc-gaps)
(define-widget-property flex-grow    wc-flex-grows)
(define-widget-property dirty-p      wc-dirty-p)
(define-widget-property state        wc-states)
(define-widget-property component-id wc-component-ids)


;; (define-widget-property color wc-colors)
;; (define-widget-property z     wc-z-levels)

;; --- Direction ---

(defun widget-direction (widget-id &optional (ctx *widget-context*))
  (when-let* ((idx (valid-index-p (slot-lookup (wc-id-map ctx) widget-id)))
              (mask (aref (wc-layout-masks ctx) idx)))
    (multiple-value-bind (dir justify align) (unpack-layout-mask mask)
      (declare (ignore justify align))
      dir)))

(export 'widget-direction)


(defun (setf widget-direction)
    (new-direction widget-id &optional (ctx *widget-context*))
  (when-let* ((idx (valid-index-p (slot-lookup (wc-id-map ctx) widget-id))))
    (update-layout-mask (aref (wc-layout-masks ctx) idx)
                        +dir-byte+ 
                        new-direction)
    new-direction))

(export 'widget-direction)

;; --- Justify ---

(defun widget-justify (widget-id &optional (ctx *widget-context*))
  (when-let* ((idx (valid-index-p (slot-lookup (wc-id-map ctx) widget-id)))
              (mask (aref (wc-layout-masks ctx) idx)))
    (multiple-value-bind (dir justify align) (unpack-layout-mask mask)
      (declare (ignore justify align))
      dir)))

(export 'widget-justify)

(defun (setf widget-justify)
    (new-justify widget-id &optional (ctx *widget-context*))
  (when-let* ((idx (valid-index-p (slot-lookup (wc-id-map ctx) widget-id))))
    (update-layout-mask (aref (wc-layout-masks ctx) idx)
                        +dir-byte+ 
                        new-justify)
    new-justify))

(export 'widget-justify)


;; --- Align ---

(defun widget-align (widget-id &optional (ctx *widget-context*))
  (when-let* ((idx (valid-index-p (slot-lookup (wc-id-map ctx) widget-id)))
              (mask (aref (wc-layout-masks ctx) idx)))
    (multiple-value-bind (dir justify align) (unpack-layout-mask mask)
      (declare (ignore justify align))
      dir)))

(export 'widget-align)

(defun (setf widget-align)
    (new-align widget-id &optional (ctx *widget-context*))
  (when-let* ((idx (valid-index-p (slot-lookup (wc-id-map ctx) widget-id))))
    (update-layout-mask (aref (wc-layout-masks ctx) idx)
                        +dir-byte+ 
                        new-align)
    new-align))

(export 'widget-align)

;; === Implementation ===


(defun allocate-widget (&key (parent       +null-id+)
                             (component-id +null-id+))
  "Allocates a widget and returns its stable Logical ID."
  (wc-ensure-capacity *widget-context*)

  (with-wc (count id-map 
                  parent-ids first-child-ids next-sibling-ids prev-sibling-ids last-child-ids
                  types states first-primitive-ids component-ids)
      *widget-context*
    (let ((p-idx count))
      ;; Claim the slot
      (incf count)
      
      (let ((lid (slot-allocate id-map p-idx)))
        
        ;; Initialize topology to "empty" state
        (setf (aref types p-idx)  :none)
        (setf (aref states p-idx) 0)

        ;; Setup relations
        (setf (aref parent-ids p-idx)           +null-id+)
        (setf (aref first-child-ids p-idx)      +null-id+)
        (setf (aref last-child-ids p-idx)       +null-id+)
        (setf (aref next-sibling-ids p-idx)     +null-id+)
        (setf (aref prev-sibling-ids p-idx)     +null-id+)
        (setf (aref first-primitive-ids p-idx)  +null-id+)

        ;; Attach to parent if requested
        (when (not (null-id-p parent))
          (widget-add-child parent lid))
        
        ;; Consider moving this into the allocate widget.
        (setf (aref component-ids p-idx) component-id) 

        lid))))


(defun widget-add-child (parent-lid child-lid)
  "Appends a child to a parent's UI tree"
  (with-wc (id-map parent-ids first-child-ids next-sibling-ids prev-sibling-ids last-child-ids) 
      *widget-context*
    (let ((p-idx (slot-lookup id-map parent-lid))
          (c-idx (slot-lookup id-map child-lid)))
      (when (and p-idx c-idx)
        ;; The child should point to the parent
        (setf (aref parent-ids c-idx) parent-lid)
        
        ;; Check if the parent already has children
        (let ((last-child-lid (aref last-child-ids p-idx)))
          (if (= last-child-lid +null-id+)
              ;; Parent is empty, child becomes first child
              (setf (aref first-child-ids p-idx) child-lid
                    (aref last-child-ids  p-idx) child-lid)
              ;; Parent already has children, find the last sibling and append
              (let ((old-tail-idx (slot-lookup id-map last-child-lid)))
                ;; Link old tail with the new child
                (setf (aref next-sibling-ids old-tail-idx) child-lid)

                ;; Link the new child back to new old tail
                (setf (aref prev-sibling-ids c-idx) last-child-lid)
                
                ;; Update the widget tail
                (setf (aref last-child-ids p-idx) child-lid)
                )))
        ))))

(defun widget-remove (lid)
  "Remove widget from tree"
  (with-wc (id-map count parent-ids first-child-ids next-sibling-ids prev-sibling-ids last-child-ids
                   first-primitive-ids)
      *widget-context*
    (let* ((idx             (slot-lookup id-map       lid))
           (parent-lid      (aref parent-ids          idx))
           (first-child-lid (aref first-child-ids     idx))
           (next-sib-lid    (aref next-sibling-ids    idx))
           (prev-sib-lid    (aref prev-sibling-ids    idx))
           (first-prim-id   (aref first-primitive-ids idx))
           )
      
      (loop for cur-lid = first-child-lid then next-lid
            while (/= cur-lid +null-id+)

            for cur-idx  = (slot-lookup id-map cur-lid)
            for next-lid = (aref next-sibling-ids cur-idx)
            do (widget-remove cur-lid)
            )

      ;; If any sibling is live, we tie them together
      (let* ((has-next (/= next-sib-lid +null-id+))
             (has-prev (/= prev-sib-lid +null-id+))
             (n-pid (when has-next (slot-lookup id-map next-sib-lid)))
             (p-pid (when has-prev (slot-lookup id-map prev-sib-lid)))
             )
        
        (if n-pid
            (setf (aref prev-sibling-ids n-pid) prev-sib-lid)
            (when (/= parent-lid +null-id+)
              (setf (aref last-child-ids (slot-lookup id-map parent-lid)) prev-sib-lid)))
        
        (if p-pid
            (setf (aref next-sibling-ids p-pid) next-sib-lid)
            (when (/= parent-lid +null-id+)
              (setf (aref first-child-ids (slot-lookup id-map parent-lid)) next-sib-lid)))
        )
      
      ;; Engine Sync
      (when (/= first-prim-id +null-id+)
        ;; Remove primites attached to widget
        (deallocate-primitive first-prim-id))

      ;; Free up the slot and run the swaps
      (let ((physical-idx-to-swap (slot-remove-and-swap id-map lid)))
        (wc-swap *widget-context* physical-idx-to-swap))
      )))


(defun create-solid-widget (x y w h color
                            &key parent 
                                 (component-id +null-id+)
                                 (gap 10.0)
                                 (flex-grow 0.0)
                                 (direction +dir-absolute+)
                                 (justify   +justify-start+)
                                 (align     +align-start+))
  (let* ((widget-id (allocate-widget :parent (or parent +null-id+)
                                     :component-id component-id))
         (prim-id (allocate-primitive x y w h color 1  
                                      ;; :type :rectangle :color 
                                      )))
    (with-wc (id-map first-primitive-ids dirty-p
                     xs ys ws hs
                     req-ws req-hs gaps
                     flex-grows layout-masks
                     component-ids)
        *widget-context*
      (let ((w-idx (slot-lookup id-map widget-id)))

        ;; Store position 
        (setf (aref xs w-idx) x)
        (setf (aref ys w-idx) y)
        (setf (aref ws w-idx) w)
        (setf (aref hs w-idx) h)

        ;; Store requested size
        (setf (aref req-ws w-idx)     w)
        (setf (aref req-hs w-idx)     h)
        (setf (aref gaps w-idx)       gap) 
        (setf (aref flex-grows w-idx) flex-grow)
        (setf (aref layout-masks w-idx)  (make-layout-mask direction justify align)) ;;  eh, add later
        ;; (format t "Req w: ~A h: ~A ~%" (aref req-ws w-idx)
        ;; (aref req-hs w-idx))
        

        ;; Store meta info
        (setf (aref first-primitive-ids w-idx) prim-id)

        widget-id
        ))))

(defun sync-widgets-to-renderer ()
  (with-wc (count types xs ys ws hs first-primitive-ids dirty-p
                  primitive-refs metadata)
      *widget-context*
    (dotimes (idx count)
      (when (aref dirty-p idx)
        (let ((type (aref types idx))
              (x (aref xs idx))
              (y (aref ys idx))
              (w (aref ws idx))
              (h (aref hs idx))
              (meta (aref metadata       idx))
              (refs (aref primitive-refs idx))
              )

          ;; Give widget a chance to update primitives
          (when-let ((sync-cb (get-widget-callback type :sync)))
            (funcall sync-cb idx x y w h refs meta))
          
          (sync-primitive (aref first-primitive-ids idx)
                          x y w h)
          (setf (aref dirty-p idx) nil))))))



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
     (loop for ,child-id = (aref last-child-ids ,p-idx)
           then (aref prev-sibling-ids (slot-lookup id-map ,child-id))
           while (not (null-id-p ,child-id))

           for ,c-idx = (slot-lookup id-map ,child-id)
           do (progn ,@body)
           )
     ))


(defun point-in-rect (mx my x y w h)
  (declare (type single-float mx my x y w h))
  (and (>= mx x) 
       (<= mx (+ x w))
       (>= my y) 
       (<= my (+ y h))))

(defun hit-test-tree (node-id mx my)
  "Find widget under the cursor in reverse order"
  (declare (type logical-id node-id)
           (type single-float mx my))
  

  (with-wc (id-map states dirty-p xs ys ws hs) *widget-context*
    (let ((p-idx (slot-lookup id-map node-id)))
      
      ;; (log:info "Check widget before ~A ~A" p-idx node-id)

      (when (null p-idx) (return-from hit-test-tree +null-id+))


      (let* ((child-consumed nil)
             (x (aref xs p-idx)) 
             (y (aref ys p-idx))
             (w (aref ws p-idx)) 
             (h (aref hs p-idx))
             (inside-p (point-in-rect mx my x y w h)))

        ;; (log:info "Check widget ~A ~A" x y)

        ;; Only check children if the mouse is inside the parents boundaries
        (when inside-p
          (do-children-reverse (c-lid c-idx p-idx)
            (unless child-consumed
              (setf child-consumed (hit-test-tree c-lid mx my)))))

        (when inside-p
          ;; (log:info "Got hit! ~A" node-id)
          (or child-consumed node-id))))))


(defun create-toggle-widget (w h bg-color knob-color is-on 
                             &key (parent +null-id+)
                                  (component-id +null-id+))
  
  (let* ((w-id  (allocate-widget :parent parent :component-id component-id))
         (bg-prim   (allocate-primitive 0.0 0.0 0.0 0.0 bg-color   1))
         (knob-prim (allocate-primitive 0.0 0.0 0.0 0.0 knob-color 2))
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

       (log:info "Knob rel-x y: ~A x ~A" knob-rel-x pad)
       (update-primitive knob-lid :rel-x knob-rel-x :rel-y pad)))))



(defun update-toggle-visuals (w-id is-on w bg-color)
  (with-wc (id-map first-primitive-ids)
      *widget-context*
    (let* ((w-idx (slot-lookup id-map w-id))
           (bg-prim (aref first-primitive-ids w-idx))
           (knob-prim (next-primitive bg-prim))
           )
      (setf (primitive-color bg-prim) bg-color) 
      (let* ((pad 3.0)
             (knob-size (- (aref (wc-hs *widget-context*) w-idx) 
                           (* pad 2.0)))
             (new-x (if is-on (- w knob-size pad) pad)))
        (setf (primitive-x knob-prim) new-x))
        
      (primitive-mark-dirty))))

