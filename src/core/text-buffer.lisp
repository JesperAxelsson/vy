(in-package #:vy.component)

(defclass text-buffer ()
  ((text             :initform ""  :accessor text :initarg :text)
   (cursor-pos       :initform 0   :accessor cursor-pos)
   (selection-anchor :initform nil :accessor selection-anchor)
   ))

(defun insert-char (buf char)
  "Inserts a character at the cursor position and advances the cursor."
  ;; TODO: If there is an active selection, delete it first.
  (with-accessors ((s text)
                   (c cursor-pos )) buf
    (setf (text buf) (concatenate 'string (subseq s 0 c) (string char) (subseq s c)))

    ;; (log:info "Got str ~A" s)
    (incf (cursor-pos buf))))

(defun delete-backward (buf)
  "Backspace: Deletes the character immediately before the cursor"
  ;; TODO: If there is an active selection, delete it first.
  (with-accessors ((s text)
                   (c cursor-pos)) buf
    (when (> c 0)
      (setf (text buf) (concatenate 'string (subseq s 0 (1- c)) (subseq s c)))
      (decf (cursor-pos buf)))))

(defun delete-forward (buf)
  "Delete: Deletes the character immediately after the cursor"
  ;; TODO: If there is an active selection, delete it first.
  (with-accessors ((s text)
                   (c cursor-pos)) buf
    (when (< c (length s))
      (setf (text buf) (concatenate 'string (subseq s 0 c) (subseq s (1+ c))))
      )))

(defun move-cursor (buf delta &key select)
  "Moves the cursor by delta (e.g., -1 for left, 1 for right)."
  (let* ((current (cursor-pos buf))
         (new-pos (+ current delta))
         (len     (length (text buf)))
         (clamped (max 0 (min new-pos len))))

    ;; Handles selection logic
    (if select
        (unless (selection-anchor buf)
          (setf (selection-anchor buf) current))
        (setf (selection-anchor buf) nil))

    (setf (cursor-pos buf) clamped)
    ))

(defun clear-selection (buf)
  (setf (selection-anchor buf) nil))
