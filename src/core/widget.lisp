(in-package #:vy.widget)

(defvar *widget-context* nil)

(define-soa widget-context
  :prefix wc
  :scalars (;; The Widget ID generator
            (id-map slot-map (make-initialized-slot-map))
            ;; Top of the tree
            (root-id fixnum -1))

  :arrays (;; Core Identity
           (types   keyword :none)
           (states  keyword :none)
           (dirty-p boolean t)

           ;; Topology
           (parent-ids       fixnum -1)
           (first-child-ids  fixnum -1)
           (next-sibling-ids fixnum -1)
           (prev-sibling-ids fixnum -1)

           ;; Geometry
           (xs single-float 0.0)
           (ys single-float 0.0)
           (ws single-float 0.0)
           (hs single-float 0.0)

           ;; Render Link
           (first-primitive-ids fixnum -1)
           ))


(defun allocate-widget ()
  "Allocates a widget and returns its stable Logical ID."
  (with-wc (count id-map 
                  parent-ids first-child-ids next-sibling-ids prev-sibling-ids)
      *widget-context*
    (wc-ensure-capacity *widget-context*)
    (let ((p-idx count))
      (incf count)
      (let ((logical-id (slot-allocate id-map p-idx)))
        
        ;; Initialize topology to "empty" state
        (setf (aref parent-ids p-idx) -1)
        (setf (aref first-child-ids p-idx) -1)
        (setf (aref next-sibling-ids p-idx) -1)
        (setf (aref prev-sibling-ids p-idx) -1)
        
        logical-id))))




(defun add-child (parent-logical-id child-logical-id)
  "Appends a child to a parent's UI tree"
  (with-wc (id-map parent-ids first-child-ids next-sibling-ids prev-sibling-ids) 
      *widget-context*
    (let ((p-idx (slot-lookup id-map parent-logical-id))
          (c-idx (slot-lookup id-map child-logical-id)))
      (when (and p-idx c-idx)
        ;; The child should point to the parent
        (setf (aref parent-ids c-idx) parent-logical-id)
        
        ;; Check if the parent already has children
        (let ((first-child-logical (aref first-child-ids p-idx)))
          (if (= first-child-logical -1)
              ;; Parent is empty, child becomes first child
              (setf (aref first-child-ids p-idx) child-logical-id)
              ;; Parent already has children, find the last sibling and append
              (loop for current-logical = first-child-logical then next-logical
                    for current-idx = (slot-lookup id-map current-logical)
                    for next-logical = (aref next-sibling-ids current-idx)

                    ;; Keep walking until we find the next sibling that has no next sibling
                    while (not (= next-logical -1))

                    finally (progn 
                              (setf (aref next-sibling-ids current-idx) child-logical-id)
                              (setf (aref prev-sibling-ids c-idx) current-logical))
                    )))
        ))))


;; (defmacro %define-primitive-property (prop source) 
;; (let ((get-name (create-sym-name "primitive-~A" prop))
;; (new-name (gensym "NEW-")))
;; `(progn
;; (defun ,get-name (logical-id &optional (ctx *render-context*))
;; (aref (,source ctx) 
;; (aref (logical-to-physical ctx) logical-id)))
  
;; (defun (setf ,get-name) (,new-name logical-id &optional (ctx *render-context*))
;; (setf (aref (,source ctx)
;; (aref (logical-to-physical ctx) logical-id))
;; ,new-name)
;; ,new-name))))

  
;; (%define-primitive-property x xs)
;; (%define-primitive-property y ys)
;; (%define-primitive-property w ws)
;; (%define-primitive-property h hs)
;; (%define-primitive-property color colors)
;; (%define-primitive-property z z-levels)

