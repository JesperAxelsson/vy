(in-package #:vy.utils)

(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; Puttin types here until I have a better place for them
  
  ;; === Types ===

  (deftype logical-id   () '(unsigned-byte 48))
  (deftype physical-id  () 'fixnum)
  (deftype layout-mask  () '(unsigned-byte 16))
  (deftype state-mask   () '(unsigned-byte  8))

  ;; === Constant ===

  ;; Monospace font ratio
  (defparameter *monospace-ratio* 0.5)

  ;; Null
  
  ;; The maximum 24-bit integer acts as our "Null Pointer"
  (declaim (type physical-id +null-id+)
           (type logical-id +null-index+))
  (defconstant +null-index+ #xFFFFFF)
  (defconstant +null-id+  #xFFFFFFFF)


  ;; Byte offsets
  (define-constant +dir-byte+     (byte 3 0) :test 'equal)
  (define-constant +justify-byte+ (byte 3 3) :test 'equal)
  (define-constant +align-byte+   (byte 3 6) :test 'equal)
  (define-constant +size-byte+    (byte 3 9) :test 'equal)



  (declaim (type (unsigned-byte 3) 
                 +dir-absolute+  +dir-row+      +dir-col+
                 +justify-start+ +justify-end+  +justify-evenly+ +justify-between+
                 +align-start+   +align-center+ +align-end+      +align-stretch+
                 +size-fixed-w+  +size-fixed-h+ +size-fixed-both+))
  
  ;; Direction
  (defconstant +dir-absolute+    1)
  (defconstant +dir-row+         2)
  (defconstant +dir-col+         3)
  
  ;; Justify
  (defconstant +justify-start+   1)
  (defconstant +justify-center+  2)
  (defconstant +justify-end+     3)
  (defconstant +justify-evenly+  4)
  (defconstant +justify-between+ 5)

  ;; Align
  (defconstant +align-start+     1)
  (defconstant +align-center+    2)
  (defconstant +align-end+       3)
  (defconstant +align-stretch+   4)

  ;; Sizing
  (defconstant +size-fit+        0)
  (defconstant +size-fixed-w+    1)
  (defconstant +size-fixed-h+    2)
  (defconstant +size-fixed-both+   (logior +size-fixed-w+ +size-fixed-h+))

  ;; Widget states
  (defconstant +state-hover+   #b0001)
  (defconstant +state-pressed+ #b0010)
  (defconstant +state-focused+ #b0100)
  (defconstant +state-active+  #b1000)


  ;; === Utils ===

  (declaim (inline make-layout-mask))
  (defun make-layout-mask (dir justify align &optional (size +size-fit+))
    "Packs the layout enums into a fresh 16-bit integer."
    (let ((mask 0))
      (setf mask (dpb dir      +dir-byte+     mask))
      (setf mask (dpb justify  +justify-byte+ mask))
      (setf mask (dpb align    +align-byte+   mask))
      (setf mask (dpb size     +size-byte+    mask))))

  (defun unpack-layout-mask (value)
    "Unpacks the bit mask into (VALUES DIR JUSTIFY ALIGN SIZE)"
    (values (ldb +dir-byte+     value)
            (ldb +justify-byte+ value)
            (ldb +align-byte+   value)
            (ldb +size-byte+    value)))
  
  (declaim (inline null-id-p  null-index-p
                   valid-id-p valid-index-p))
  
  (defun null-id-p (id)
    "Returns T if the ID is the null sentinel."
    (= id +null-id+))

  (defun null-index-p (id)
    "Returns T if the index is the null sentinel."
    (= id +null-index+))

  (defun valid-id-p (id)
    "Returns the ID itself if valid, or NIL if it is the null sentinel."
    (when (and id (/= id +null-id+)) id))

  (defun valid-index-p (index)
    "Returns the index itself if valid, or NIL if it is the null sentinel."
    (when (and index (/= index +null-index+)) index))

  (defun create-sym-name (format &rest symbols)
    (let ((names (mapcar #'string symbols)))
      (intern (apply #'format nil (string-upcase format) names))))
  )


;; === Stopwatch ===

(defparameter *stopwatch-enabled* nil)

(defmacro with-stopwatch (name &body body)
  (with-gensyms (start end)
    `(if *stopwatch-enabled* 
         (let ((,start (get-internal-real-time)))
           (multiple-value-prog1 (progn ,@body)
             (let* ((,end (get-internal-real-time))
                    (ms (* 1000.0 (/ (float (- ,end ,start)) internal-time-units-per-second))))
               (log:info "~A took ~,2F ms" ,name ms))))
         (multiple-value-prog1 (progn ,@body)))))

