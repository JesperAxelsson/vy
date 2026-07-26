(in-package #:vy.widget-context)

(defvar *parent-widget* +null-id+
  "Tracks the current physical parent widget during the build phase.")

(defvar *current-widget* +null-id+
  "Tracks the active physical parent widget during the sync phase.")

(defvar *current-component-id* +null-id+
  "Tracks the CLOS component currently generating widgets.")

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

           ;; Relative positions
           (rel-xs single-float 0.0)
           (rel-ys single-float 0.0)

           ;; Clip
           (clip-xs single-float 0.0)
           (clip-ys single-float 0.0)
           (clip-ws single-float 0.0)
           (clip-hs single-float 0.0)

           ;; Scroll
           (scroll-xs single-float 0.0)
           (scroll-ys single-float 0.0)

           ;; Content
           (content-ws single-float 0.0)
           (content-hs single-float 0.0)

           ;; Pad
           (pad-ls single-float 0.0)
           (pad-rs single-float 0.0)
           (pad-ts single-float 0.0)
           (pad-bs single-float 0.0)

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
           (metadata            t          nil)
           ))


;; === Properties ===

(defmacro with-widget (logical-id &body body)
  "Exposes widget SoA fields as local variables prefixed with %.
   Any (setf %w 10.0) compiles to (setf (aref ws idx) 10.0)"
  `(with-wc (id-map types count
                    xs ys ws hs
                    req-xs req-ys req-ws req-hs
                    clip-xs clip-ys clip-ws clip-hs
                    gaps layout-masks flex-grows
                    pad-ts pad-bs pad-rs pad-ls
                    primitive-refs first-primitive-ids
                    dirty-p metadata states
                    component-ids
                    parent-ids
                    first-child-ids last-child-ids
                    next-sibling-ids prev-sibling-ids
                    )
       *widget-context*
     (let ((%idx (slot-lookup id-map ,logical-id)))
       (when %idx
         (symbol-macrolet ((%type                (aref types               %idx))
                           (%x                   (aref xs                  %idx))
                           (%y                   (aref ys                  %idx))
                           (%w                   (aref ws                  %idx))
                           (%h                   (aref hs                  %idx))
                           (%req-x               (aref req-xs              %idx))
                           (%req-y               (aref req-ys              %idx))
                           (%req-w               (aref req-ws              %idx))
                           (%req-h               (aref req-hs              %idx))
                           (%clip-x              (aref clip-xs             %idx))
                           (%clip-y              (aref clip-ys             %idx))
                           (%clip-w              (aref clip-ws             %idx))
                           (%clip-h              (aref clip-hs             %idx))
                           (%gap                 (aref gaps                %idx))
                           (%layout-mask         (aref layout-masks        %idx))
                           (%flex-grow           (aref flex-grows          %idx))
                           (%primitive-ref       (aref primitive-refs      %idx))
                           (%first-primitive-id  (aref first-primitive-ids %idx))
                           (%dirty               (aref dirty-p             %idx))
                           (%metadata            (aref metadata            %idx))
                           (%state               (aref states              %idx))
                           (%component-id        (aref component-ids       %idx))
                           (%parent-id           (aref parent-ids          %idx))
                           (%first-child-id      (aref first-child-ids     %idx))
                           (%last-child-id       (aref last-child-ids      %idx))
                           (%next-sibling-id     (aref next-sibling-ids    %idx))
                           (%prev-sibling-id     (aref prev-sibling-ids    %idx))
                           (%pad-t               (aref pad-ts              %idx))
                           (%pad-b               (aref pad-bs              %idx))
                           (%pad-r               (aref pad-rs              %idx))
                           (%pad-l               (aref pad-ls              %idx)))

           (macrolet (;; State handling
                      (add-state    (flag) `(setf %state (logior   %state ,flag)))
                      (remove-state (flag) `(setf %state (logandc2 %state ,flag)))
                      (toggle-state (flag) `(setf %state (logxor   %state ,flag)))
                      (has-state-p  (flag) `(not (zerop  (logand   %state ,flag))))

                      ;; Layout handling
                      (set-direction (dir)     `(setf %layout-mask (dpb ,dir     +dir-byte+     %layout-mask)))
                      (set-justify   (justify) `(setf %layout-mask (dpb ,justify +justify-byte+ %layout-mask)))
                      (set-align     (align)   `(setf %layout-mask (dpb ,align   +align-byte+   %layout-mask)))

                      ;; Size handling
                      (add-size-flag    (flag) `(setf %layout-mask (dpb (logior   (ldb +size-byte+ %layout-mask) ,flag) +size-byte+ %layout-mask)))
                      (remove-size-flag (flag) `(setf %layout-mask (dpb (logandc2 (ldb +size-byte+ %layout-mask) ,flag) +size-byte+ %layout-mask)))
                      (has-size-flag-p  (flag) `(not (zerop (logand (ldb +size-byte+ %mask) ,flag))))

                      ;; Padding
                      (set-padding (&rest args) 
                        "Takes 1, 2 or 4 args."
                        (case (length args) 
                          (1 (let ((val (first args))) 
                               `(setf %pad-t ,val
                                      %pad-b ,val
                                      %pad-r ,val
                                      %pad-l ,val)))
                          (2 (let ((v (first  args))
                                   (h (second args)))
                               `(setf %pad-t ,v
                                      %pad-b ,v
                                      %pad-r ,h
                                      %pad-l ,h)))
                          (4 `(setf %pad-t ,(first  args)
                                    %pad-b ,(second args)
                                    %pad-r ,(third  args)
                                    %pad-l ,(fourth args)))
                          (otherwise 
                           (error "set-padding requires exactly 1, 2 or 4 arguments"))
                          ))
                      )

             ,@body)))
       )))

;; === Implementation ===


(defun allocate-widget (&key (parent       +null-id+)
                             (component-id +null-id+)
                             (type         :none))
  "Allocates a widget and returns its stable Logical ID."
  (wc-ensure-capacity *widget-context*)

  (with-wc (count id-map)
      *widget-context*
    (let ((p-idx count))
      ;; Claim the slot
      (incf count)

      (let ((lid (slot-allocate id-map p-idx)))

        (with-widget lid

          ;; Initialize topology to "empty" state
          (setf %type  type)
          (setf %state 0)

          ;; Setup relations
          (setf %parent-id           +null-id+)
          (setf %first-child-id      +null-id+)
          (setf %last-child-id       +null-id+)
          (setf %next-sibling-id     +null-id+)
          (setf %prev-sibling-id     +null-id+)
          (setf %first-primitive-id  +null-id+)

          ;; Attach to parent if requested
          (when (not (null-id-p parent))
            (widget-add-child parent lid))

          ;; Consider moving this into the allocate widget.
          (setf %component-id component-id)

          lid)))))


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




(defun sync-widgets-to-renderer ()
  (with-wc (count types xs ys ws hs first-primitive-ids dirty-p
                  clip-xs clip-ys clip-ws clip-hs
                  primitive-refs metadata)
      *widget-context*
    (dotimes (idx count)
      (when (aref dirty-p idx)
        (let ((type (aref types idx))
              (x (aref xs idx))
              (y (aref ys idx))
              (w (aref ws idx))
              (h (aref hs idx))
              (cx (aref clip-xs idx))
              (cy (aref clip-ys idx))
              (cw (aref clip-ws idx))
              (ch (aref clip-hs idx))
              (meta (aref metadata       idx))
              (refs (aref primitive-refs idx))
              )

          ;; Give widget a chance to update primitives
          (when-let ((sync-cb (get-widget-callback type :sync)))
            (funcall sync-cb idx x y w h refs meta))

          (sync-primitive (aref first-primitive-ids idx)
                          x y w h
                          cx cy cw ch
                          meta)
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


  (with-wc (id-map states dirty-p clip-xs clip-ys clip-ws clip-hs) *widget-context*
    (let ((p-idx (slot-lookup id-map node-id)))

      ;; (log:info "Check widget before ~A ~A" p-idx node-id)

      (when (null p-idx) (return-from hit-test-tree +null-id+))


      (let* ((child-consumed nil)
             (x (aref clip-xs p-idx))
             (y (aref clip-ys p-idx))
             (w (aref clip-ws p-idx))
             (h (aref clip-hs p-idx))
             (inside-p (and (> w 0.0f0)
                            (> h 0.0f0)
                            (point-in-rect mx my x y w h))))

        ;; (log:info "Check widget ~A ~A" x y)

        ;; Only check children if the mouse is inside the parents boundaries
        (when inside-p
          (do-children-reverse (c-lid c-idx p-idx)
            (unless child-consumed
              (setf child-consumed (hit-test-tree c-lid mx my)))))

        (when inside-p
          ;; (log:info "Got hit! ~A" node-id)
          (or child-consumed node-id))))))

(defun scroll-widget (lid dy)
  (with-wc (id-map scroll-ys hs content-hs)
      *widget-context*
    (let* ((idx (slot-lookup id-map lid))

           ;; Physical and Virtual Heights
           (viewport-h (aref hs         idx))
           (virtual-h  (aref content-hs idx))

           (max-scroll (max 0.0 (- virtual-h viewport-h)))

           (current-scroll (aref scroll-ys idx))
           (new-scroll (- current-scroll (* dy 20.0)))

           (clamped-scroll (max 0.0 (min new-scroll max-scroll)))
           )

      (setf (aref scroll-ys idx) clamped-scroll)
      ))
  )

(defun reset-widget-context (&optional (ctx *widget-context*))
  (setf (wc-count ctx) 0)
  (vy.slot-map:reset-slot-map (wc-id-map ctx)))

(defun reverse-lookup (idx &optional (ctx *widget-context*))
  (slot-reverse-lookup (wc-id-map ctx) idx))
