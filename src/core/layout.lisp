(in-package #:vy.layout)

(declaim (type layout-mask +dir-absolute+)
         (type layout-mask +dir-row+)
         (type layout-mask +dir-col+)
         )
;;                               0123456701234567
;;                                      aaajjjddd 
(defconstant +dir-absolute+    #b0000000000000001)
(defconstant +dir-row+         #b0000000000000010)
(defconstant +dir-col+         #b0000000000000011)
;;                                         jjj 
(defconstant +justify-start+   #b0000000000001000)
(defconstant +justify-end+     #b0000000000010000)
(defconstant +justify-evenly+  #b0000000000011000)
(defconstant +justify-between+ #b0000000000100000)
;;                                      aaa 
(defconstant +align-start+     #b0000000001000000)
(defconstant +align-center+    #b0000000010000000)
(defconstant +align-end+       #b0000000011000000)
(defconstant +align-stretch+   #b0000000100000000)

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

(defun test-tree ()
  (let ((*widget-context* (create-widget-context))
        (*render-context* (create-render-context))
        )
    (vy.layout:measure-tree (vy.core:test-widgets))))


(defun measure-tree (parent-id)
  (declare (type logical-id parent-id))
  (with-wc (id-map
            first-child-ids next-sibling-ids
            xs ys ws hs 
            req-ws req-hs gaps flex-grows
            layout-masks)
      *widget-context*
      
    ;; Consider using when-let to skip widget with from a bad generation
    (let ((p-idx (slot-lookup id-map parent-id))
          (layout-type :row))
      (when (null p-idx) 
        (format t "Got the wrong generation!")
        (return-from measure-tree)) ;; Generational safety

      (format t "Got parent: ~A~%" (format-id parent-id))
      
      
      (let ((child-count 0)
            (req-width 0.0f0)
            (req-height 0.0f0))
        (do-children (child-id c-idx p-idx)
          (measure-tree child-id)

          (incf child-count)

          (let ((c-w (aref req-ws c-idx))
                (c-h (aref req-hs c-idx))
                )
            (ecase layout-type
              (:col 
               (setf req-width (max req-width c-w))
               (incf req-height c-h)
               )
              (:row 
               (incf req-width c-w)
               (setf req-height (max req-height c-h))

               ))))
          
        
        (let ((final-width  (if (plusp child-count) req-width  (aref req-ws p-idx)))
              (final-height (if (plusp child-count) req-height (aref req-hs p-idx))))

      
          (setf (aref ws p-idx) final-width)
          (setf (aref hs p-idx) final-height)
    
          (format t "Done parent: ~A ~A ~Ax~A~%" (format-id parent-id) child-count final-width final-height))))))