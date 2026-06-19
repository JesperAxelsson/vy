(in-package #:vy.slot-map)

;; The maximum 24-bit integer acts as our "Null Pointer"
(defconstant +null-index+ #xFFFFFF)

(defun pack-id (index generation)
  (declare (type (unsigned-byte 24) index generation)
           (optimize (speed 3) (safety 0)))
  (logior (ash index 24) generation))

(defun id-index (id)
  (declare (type (unsigned-byte 48) id)
           (optimize (speed 3) (safety 0)))
  (ash id -24))

(defun id-generation (id)
  (declare (type (unsigned-byte 48) id)
           (optimize (speed 3) (safety 0)))
  (logand id #xFFFFFF))

(defstruct slot-map 
  (generations      (make-array 256 :element-type '(unsigned-byte 32) :initial-element 1))
  (physical-indices (make-array 256 :element-type '(unsigned-byte 32) :initial-element 0))

  (first-free   0 :type fixnum)
  (active-count 0 :type fixnum))

(defun init-slot-map (sm)
  "Initializes the free list so it point to the next free, ie 0 -> 1, 1 -> 2 etc
  A value of +null-index+ means we are out of space"
  (let ((phys-array (slot-map-physical-indices sm))
        (len (length (slot-map-physical-indices sm))))
    (loop for i from 0 below (1- len)
          do (setf (aref phys-array i) (1+ i)))
    (setf (aref phys-array (1- len)) +null-index+)) 
  sm)

(defun make-initialized-slot-map ()
  (init-slot-map (make-slot-map)))

(defun slot-allocate (sm physical-index)
  "Claims an ID and maps it to a physical index"
  (ensure-slot-map-capacity sm)

  (let ((index (slot-map-first-free sm)))
    ;; Pop of the list
    (setf (slot-map-first-free sm) 
          (aref (slot-map-physical-indices sm) index))

    ;; Point this slot to the physical index
    (setf (aref (slot-map-physical-indices sm) index) physical-index)

    ;; Pack id and return
    (pack-id index (aref (slot-map-generations sm) index))))

(defun slot-deallocate (sm logical-id)
  "Kills the ID by incrementing its generation, and adds it back to the free pool"
  (let ((index      (id-index      logical-id))
        (generation (id-generation logical-id)))
    (when (= generation (aref (slot-map-generations sm) index))
      (incf (aref (slot-map-generations sm) index))
      (setf (aref (slot-map-physical-indices sm) index) (slot-map-first-free sm))
      (setf (slot-map-first-free sm) index))))

(defun slot-lookup (sm logical-id)
  "Returns the physical index if the ID is still alive. Nil if not found or dead"
  (let ((index      (id-index logical-id))
        (generation (id-generation logical-id)))
    (if (= generation (aref (slot-map-generations sm) index))
        (aref (slot-map-physical-indices sm) index)
        nil)))

(defun slot-move (sm logical-id new-physical-id)
  "Move the logical id to a new physical id"
  (let ((index      (id-index      logical-id))
        (generation (id-generation logical-id)))
    (if (= generation (aref (slot-map-generations sm) index))
        (setf (aref (slot-map-physical-indices sm) index) new-physical-id)
        nil))
  )


(defun ensure-slot-map-capacity (sm)
  (when (= (slot-map-first-free sm) +null-index+)
    (let* ((old-cap  (length (slot-map-generations sm)))
           (new-cap  (* old-cap 2))
           (new-gens (make-array new-cap :element-type '(unsigned-byte 32) :initial-element 1))
           (new-phys (make-array new-cap :element-type '(unsigned-byte 32) :initial-element 0))
           )

      ;; Setup the next part of the free list
      (loop for i from old-cap below (1- new-cap)
            do (setf (aref new-phys i) (1+ i)))
      
      (replace new-gens (slot-map-generations sm))
      (replace new-phys (slot-map-physical-indices sm))

      ;; Mark end of slot map
      (setf (aref new-phys (1- new-cap)) +null-index+)

      (setf (slot-map-generations sm)      new-gens
            (slot-map-physical-indices sm) new-phys
            
            ;; First free item is where old array ends. (The previous +null-index+ marker)
            (slot-map-first-free sm)       old-cap))))
