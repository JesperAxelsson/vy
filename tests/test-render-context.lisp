(defpackage #:vy.tests
  (:use #:cl #:fiveam)
  ;; Note: We are importing the CORE package, not "vy"!
  ;; (Adjust this name if your core package is actually named #:vy-core)
  ;; (:import-from #:vy.core)
  (:local-nicknames (#:vy #:vy.core)))

;; === How to run ===
;; Load the test system
;; (asdf:test-system "vy")
;; (in-package #:vy.tests)
;; (fiveam:run! 'render-context-suite)

(in-package #:vy.tests)

(def-suite render-context-suite :description "Test the SoA Render Context")
(in-suite render-context-suite)

(test allocate-and-resize
  (let ((ctx (make-instance 'vy::render-context)))
    ;; Default capacity is 256
    (fiveam:is (= 256 (vy::context-capacity ctx)))
    
    ;; Allocate 257 to trigger the ensure-capacity resize
    (loop repeat 257 do (vy::allocate-primitive ctx))
    
    ;; Verify capacity doubled and count is accurate
    (fiveam:is (= 512 (vy::context-capacity ctx)))
    (fiveam:is (= 257 (vy::context-count ctx)))
    ))

(test swap-and-pop-logic
  (let* ((ctx (make-instance 'vy::render-context))
         (id-0 (vy::allocate-primitive ctx))
         (id-1 (vy::allocate-primitive ctx))  ;; The Victim
         (id-2 (vy::allocate-primitive ctx))) ;; The Survivor
    (declare (ignore id-0))
    
    ;; Set dummy X values so we can track the physical movement of memory
    (setf (aref (vy::xs ctx) 0) 100.0) ;; Belonged to id-0
    (setf (aref (vy::xs ctx) 1) 200.0) ;; Belonged to id-1
    (setf (aref (vy::xs ctx) 2) 300.0) ;; Belonged to id-2

    ;; Destroy the middle primitive
    (vy::deallocate-primitive id-1 ctx)

    ;; 1. The total count should now be 2
    (fiveam:is (= 2 (vy::context-count ctx)))

    ;; 2. The free list should contain id-1 ready for recycling
    (fiveam:is (equal (list id-1) (vy::context-logical-free-list ctx)))

    ;; 3. The survivor's data (300.0) should have moved to physical index 1
    (fiveam:is (= 300.0 (aref (vy::xs ctx) 1)))

    ;; 4. THE CRITICAL TEST: The survivor's map MUST point to physical index 1 now!
    (fiveam:is (= 1 (aref (vy::logical-to-physical ctx) id-2)))))


(fiveam:test z-buffer-allocation-and-resizing
  (let ((ctx (make-instance 'vy::render-context)))
    ;; Verify z-levels array is initialized
    (fiveam:is (= 256 (length (vy::z-levels ctx))))
    
    ;; Force a resize
    (loop repeat 257 do (vy::allocate-primitive ctx))
    (fiveam:is (= 512 (length (vy::z-levels ctx))))))

(fiveam:test z-buffer-swap-and-pop
  (let ((vy::*render-context* (make-instance 'vy::render-context)))  
    (let ((id-0 (vy::allocate-primitive))
          (id-1 (vy::allocate-primitive))  ;; Victim
          (id-2 (vy::allocate-primitive))) ;; Survivor
    
      ;; Assign unique Z-levels directly to the physical slots for testing
      (setf (vy::primitive-z id-0) 10)
      (setf (vy::primitive-z id-1) 20)
      (setf (vy::primitive-z id-2) 30)

      ;; Destroy the middle primitive
      (vy::deallocate-primitive id-1)

      ;; The survivor's Z-level (30) should have moved to physical index 1
      (fiveam:is (= 30 (vy::primitive-z id-2))))))

(fiveam:test z-buffer-sorting
  (let* ((vy::*render-context* (make-instance 'vy::render-context))
         (id-0 (vy::allocate-primitive))
         (id-1 (vy::allocate-primitive))
         (id-2 (vy::allocate-primitive)))
    
    ;; Scramble the Z-levels. 
    ;; Physical 0 has Z=5
    ;; Physical 1 has Z=1
    ;; Physical 2 has Z=10
    (setf (vy::primitive-z id-0) 5)
    (setf (vy::primitive-z id-1) 1)
    (setf (vy::primitive-z id-2) 10)

    
    ;; Manually flag as dirty (normally done by your setters/allocators)
    (setf (vy::context-dirty-z-p vy::*render-context*) t)
    
    ;; Run the sort function you are going to write
    (vy::sort-draw-list)
    
    ;; The draw-list should now point to physical indices in Z-order (lowest to highest)
    ;; Order should be: Physical 1 (Z=1), Physical 0 (Z=5), Physical 2 (Z=10)
    (fiveam:is (= 1 (aref (vy::draw-list vy::*render-context*) 0)))
    (fiveam:is (= 0 (aref (vy::draw-list vy::*render-context*) 1)))
    (fiveam:is (= 2 (aref (vy::draw-list vy::*render-context*) 2)))
    
    ;; The sort function should reset the dirty flag
    (fiveam:is (null (vy::context-dirty-z-p vy::*render-context*)))))
