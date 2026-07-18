(in-package #:vy.slot-map)


(defun pack-id (index generation)
  (declare (type (unsigned-byte 24) index generation)
           (optimize (speed 3) (safety 0)))
  (logior (ash index 24) generation))

(defun id-index (id)
  (declare (type logical-id id)
           (optimize (speed 3) (safety 0)))
  (ash id -24))

(defun id-generation (id)
  (declare (type logical-id id)
           (optimize (speed 3) (safety 0)))
  (logand id #xFFFFFF))


(defun format-id (id &optional (stream nil))
  "Prints a human readable ID"
  (if (null id)
      (format stream "<ID NIL>")
      (if (null-id-p id)
          (format stream "<ID NULL>")
          (format stream "<ID ~D:~D>"
                  (id-generation id)
                  (id-index      id)))))

;; TODO: We sometimes use slot-<function-name> but should we use slot-map-<function-name> instead?
(defstruct (slot-map (:conc-name sm-))
  ;; Sparse arrays: Indexed by the 24-bit logical index
  (generations      (make-array 256 :element-type '(unsigned-byte 32) :initial-element 1))
  (physical-indices (make-array 256 :element-type '(unsigned-byte 32) :initial-element 0))
  
  ;; Dense array: Index by raw physical index (Matches SoA memory layout)
  (logical-ids      (make-array 256 :element-type 'logical-id         :initial-element +null-id+))

  (first-free   0 :type physical-id)
  (active-count 0 :type fixnum))

(defun init-slot-map (sm)
  "Initializes the free list so it point to the next free, ie 0 -> 1, 1 -> 2 etc
  A value of +null-index+ means we are out of space"
  (let ((phys-array (sm-physical-indices sm))
        (len (length (sm-physical-indices sm))))
    (loop for i from 0 below (1- len)
          do (setf (aref phys-array i) (1+ i)))
    (setf (aref phys-array (1- len)) +null-index+)) 
  sm)

(defun make-initialized-slot-map ()
  (init-slot-map (make-slot-map)))

(defun slot-allocate (sm physical-index)
  "Claims an ID and maps it to a physical index"
  (ensure-sm-capacity sm)

  (let* ((idx (sm-first-free sm))
         (packed-id (pack-id idx (aref (sm-generations sm) idx))))
    ;; Pop of the list
    (setf (sm-first-free sm) 
          (aref (sm-physical-indices sm) idx))

    ;; Point this slot to the physical index
    (setf (aref (sm-physical-indices sm) idx) physical-index)
    (setf (aref (sm-logical-ids sm) physical-index) packed-id)

    (incf (sm-active-count sm))

    ;; Pack id and return
    packed-id))

(defun slot-remove-and-swap (sm logical-id)
  "Frees the logical ID and returns the physical id that was freed"
  (let* ((l-idx (id-index logical-id))
         (p-idx (aref (sm-physical-indices sm) l-idx))
         (tail-p-idx (1- (sm-active-count sm))))
    
    (%slot-deallocate sm logical-id) 
    
    ;; If we are not deleting the last id
    (when (< p-idx tail-p-idx)
      (let* ((moving-lid (aref (sm-logical-ids sm) tail-p-idx))
             (moving-l-idx (id-index moving-lid)))

        ;; Move the tail ID into the deleted slot in our dense array
        (setf (aref (sm-logical-ids sm) p-idx) moving-lid)

        ;; Tell the sparse array where the moving widgets new memory address is
        (setf (aref (sm-physical-indices sm) moving-l-idx) p-idx)))
    
    ;; Return the index as promised
    p-idx))

;;TODO: Break out the validation to a separate function?
(defun %slot-deallocate (sm logical-id)
  "Kills the ID by incrementing its generation, and adds it back to the free pool.
Returns t if the ID were active, otherwise nil"
  (declare (type logical-id logical-id))

  (let ((index      (id-index      logical-id))
        (generation (id-generation logical-id)))
    (if (= generation (aref (sm-generations sm) index))
        (progn
          (incf (aref (sm-generations sm) index))
          (setf (aref (sm-physical-indices sm) index) (sm-first-free sm))
          (setf (sm-first-free sm) index)
          (setf (aref (sm-logical-ids sm) index) +null-id+)

          (decf (sm-active-count sm)))
        nil)))

(defun slot-move (sm logical-id new-physical-id)
  "Move the logical id to a new physical id"
  (declare (type logical-id logical-id))

  (let ((index      (id-index      logical-id))
        (generation (id-generation logical-id)))
    (if (= generation (aref (sm-generations sm) index))
        (setf (aref (sm-physical-indices sm) index) new-physical-id)
        nil))
  )


(defun slot-lookup (sm logical-id)
  "Returns the physical index if the ID is still alive. Nil if not found or dead"
  (declare (type logical-id logical-id))
  (let ((index      (id-index logical-id))
        (generation (id-generation logical-id)))
    (if (= generation (aref (sm-generations sm) index))
        (aref (sm-physical-indices sm) index)
        nil)))

(defun slot-reverse-lookup (sm physical-id)
  "Returns the logical index of an physical one. 
No generation is checked, and we don't know if it is dead or alive."
  (if (< physical-id (sm-active-count sm))
      (the logical-id (aref (sm-logical-ids sm) physical-id))
      +null-id+))


(defun ensure-sm-capacity (sm)
  (when (= (sm-first-free sm) +null-index+)
    (let* ((old-cap  (length (sm-generations sm)))
           (new-cap  (* old-cap 2))
           (new-gens (make-array new-cap :element-type '(unsigned-byte 32) :initial-element 1))
           (new-phys (make-array new-cap :element-type '(unsigned-byte 32) :initial-element 0))
           (new-logi (make-array new-cap :element-type 'logical-id         :initial-element +null-id+))
           )

      ;; Setup the next part of the free list
      (loop for i from (1- old-cap) below (1- new-cap)
            do (setf (aref new-phys i) (1+ i)))
      
      (replace new-gens (sm-generations      sm))
      (replace new-phys (sm-physical-indices sm))
      (replace new-logi (sm-logical-ids      sm))

      ;; Mark end of slot map
      (setf (aref new-phys (1- new-cap)) +null-index+)

      (setf (sm-generations      sm) new-gens
            (sm-physical-indices sm) new-phys
            (sm-logical-ids      sm) new-logi

            ;; First free item is where old array ends. (The previous +null-index+ marker)
            (sm-first-free sm)       old-cap))
    ))


(defun reset-slot-map (sm)
  "Wipes the slot map by reseting the count and free-list."
  (setf (sm-active-count sm) 0)
  (init-slot-map sm))

;; === Define Property ===

;; Should be in utils but needs access to slot-lookup so it is here for now...
(defmacro define-property (default-context prefix slot-map prop source) 
  (let* ((get-name     (create-sym-name "~A-~A"  prefix prop))
         (new-name     (create-sym-name "new-~A" prop))
         (id-name      (create-sym-name "~A-id"  prefix))
         (id-accessor `(slot-lookup (,slot-map ctx) ,id-name))
         (gen-idx      (gensym "P-ID-")))
    `(progn
       (defun ,get-name (,id-name &optional (ctx ,default-context))
         (if (null-id-p ,id-name)
             nil
             (when-let ((,gen-idx (valid-index-p ,id-accessor)))
               (aref (,source ctx) ,gen-idx))))
  
       (defun (setf ,get-name) (,new-name ,id-name &optional (ctx ,default-context))
         (if (null-id-p ,id-name)
             nil
             (when-let ((,gen-idx (valid-index-p ,id-accessor)))
               (setf (aref (,source ctx) ,id-accessor)
                     ,new-name)
               ,new-name)))
       
       (export ',get-name)
       )))

