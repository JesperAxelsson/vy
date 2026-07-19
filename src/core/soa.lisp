(in-package #:vy.soa)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun create-sym-name (format &rest symbols)
    (let ((names (mapcar #'string symbols)))
      (intern (apply #'format nil (string-upcase format) names)))))

(defmacro define-soa (name &key prefix scalars arrays) 
  (let* ((prefix-raw (if prefix 
                         (create-sym-name "~A" prefix)
                         (create-sym-name "~A" name)))
         (prefix-str (create-sym-name "~A-" prefix-raw))

         (struct-constructor (create-sym-name "make-~A"            name))
         (create-fn          (create-sym-name "create-~A"          name))
         
         (swap-fn            (create-sym-name "~Aswap"             prefix-str))
         (ensure-cap-fn      (create-sym-name "~Aensure-capacity"  prefix-str))

         (count-accessor     (create-sym-name "~Acount"            prefix-str))
         (capacity-accessor  (create-sym-name "~Acapacity"         prefix-str))

         (with-macro-name    (create-sym-name "with-~A"             prefix-raw))
         ;; (accessor-list (append
                         ;; (list `(capacity ,capacity-accessor)
                               ;; `(count ,count-accessor))
                         ;; (loop for (s-name) in scalars
                               ;; collect `(,s-name ,(create-sym-name "~A~A" prefix-str (symbol-name s-name))))
                         ;; (loop for (a-name) in arrays
                               ;; collect `(,a-name ,(create-sym-name "~A~A" prefix-str (symbol-name a-name))))
                         ;; ))

         
         (scalar-accessors (loop for (s-name) in arrays
                                collect (create-sym-name "~A~A" prefix-str s-name)))

         (array-accessors (loop for (a-name) in arrays
                                collect (create-sym-name "~A~A" prefix-str a-name)))


         (export-symbols (append (list name struct-constructor create-fn swap-fn
                                       ensure-cap-fn capacity-accessor with-macro-name)
                                 scalar-accessors
                                 array-accessors))
         )
         
    `(progn 
       ;; Define struct
       (defstruct (,name (:conc-name ,prefix-str)) 
         (capacity 0 :type non-negative-fixnum)
         (count    0 :type non-negative-fixnum)
         ,@(loop for (s-name s-type s-init) in scalars
                 collect `(,s-name ,s-init :type ,s-type))
         ,@(loop for (a-name a-type) in arrays
                 collect `(,a-name nil :type (simple-array ,a-type (*)))))

       ;; Create function
       (defun ,create-fn (&optional (capacity 256)
                                    ,@(loop for (s-name s-type s-init) in scalars 
                                            collect (list s-name s-init)))
         (,struct-constructor  
          :capacity capacity
          :count    0 
          ;; Init scalars with keys and defaults
          ,@(loop for (s-name s-type s-init) in scalars
                  append (list (make-keyword s-name) 
                               s-name))
          ;; Allocate arrays
          ,@(loop for (a-name a-type a-init) in arrays
                  append (list (make-keyword a-name) 
                               `(make-array capacity :element-type ',a-type :initial-element ,a-init)))))

       ;; Resize
       (defun ,ensure-cap-fn (ctx)
         ;; This is to speed up compilation. Can change to dev mode only if it turns out to have real performance issues.
         (declare (notinline replace))
         
         (let ((cap (,capacity-accessor ctx)))
           (when (>= (,count-accessor ctx) cap)
             (let* ((old-cap (if (<= cap 0) 16 cap))
                    (new-cap (* old-cap 2))
                    ,@(loop for (a-name a-type a-init) in arrays
                            collect (list (create-sym-name "new-~A" a-name) 
                                          `(make-array new-cap :element-type ',a-type :initial-element ,a-init))))

               ;; Old to new arrays
               ;; (replace )
               ,@(loop for (a-name a-type a-init) in arrays
                       for accessor = (create-sym-name "~A~A" prefix-str a-name)
                       collect `(replace ,(create-sym-name "new-~A" a-name)
                                         (,accessor ctx)))
             
               ;; Update with new capacity
               (setf (,capacity-accessor ctx) new-cap)

               ;; Update pointers
               (setf 
                ,@(loop for (a-name a-type a-init) in arrays
                        for accessor = (create-sym-name "~A~A" prefix-str a-name)
                        append `((,accessor ctx) ,(create-sym-name "new-~A" a-name)))
                )
             
               ))))
       
       ;; Swap-fn
       (defun ,swap-fn (ctx index)
         (let ((last-idx (1- (,count-accessor ctx))))
           ,@(loop for (a-name a-type a-init) in arrays
                   for accessor = (create-sym-name "~A~A" prefix-str a-name)
                   collect `(setf (aref (,accessor ctx) index)
                                  (aref (,accessor ctx) last-idx)))
           (decf (,count-accessor ctx))
           ))

       ;; With accessor
       (defmacro ,with-macro-name (slots ctx-var &body body) 
         (let ((bindings (loop for slot in slots
                               for acc-sym = (intern (format nil "~A~A" ',prefix-str (symbol-name slot))
                                                     (symbol-package ',name))
                               collect `(,slot ,acc-sym))))
           (list* 'with-accessors bindings ctx-var body)))

       (export ',export-symbols)
       
       ',name
       )))

;; (define-soa widget-context2
;; :scalars ((banana   fixnum 0)
;; (free-list list nil))
;; :arrays  ((xs       single-float 0.0)
;; (colors   (unsigned-byte 32) 0)))

