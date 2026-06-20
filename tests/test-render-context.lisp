(defpackage #:vy.render-tests
  (:use #:cl #:fiveam #:vy.render-context #:vy.slot-map)
  ;; Note: We are importing the CORE package, not "vy"!
  ;; (Adjust this name if your core package is actually named #:vy-core)
  ;; (:import-from #:vy.core)
  (:local-nicknames (#:vy #:vy.core)))

;; === How to run ===
;; Load the test system
;; (asdf:test-system "vy")
;; (in-package #:vy.render-tests)
;; (fiveam:run! 'render-context-suite)

(in-package #:vy.render-tests)

(def-suite render-context-suite :description "Test the SoA Render Context")
(in-suite render-context-suite)

(test allocate-and-resize
  (let ((ctx (create-render-context)))
    ;; Default capacity is 256
    (fiveam:is (= 256 (rc-capacity ctx)))
    
    (let (( ;; Allocate 257 to trigger the ensure-capacity resize
           ids (loop repeat 257 collect (allocate-primitive 1.0 1.0 1.0 1.0 1 1 ctx))))
    
      ;; Verify capacity doubled and count is accurate
      (fiveam:is (= 512 (vy.render-context::rc-capacity ctx)))
      (fiveam:is (= 257 (vy.render-context::rc-count ctx)))
    
      ;; Allocate 256 to trigger another ensure-capacity resize
      (loop repeat 256 do (allocate-primitive 1.0 1.0 1.0 1.0 1 1 ctx))
    
      (fiveam:is (= 1024 (vy.render-context::rc-capacity ctx)))
      (fiveam:is (= 513 (vy.render-context::rc-count ctx)))
      )))

(test swap-and-pop-deallocation
  (let ((ctx (create-render-context)))
           
    (with-rc (count id-map  
                    xs ys ws hs colors z-levels)
        ctx
      ;; 1. Allocate 3 primitives with distinct X values so we can track their movement
      (let* ((id-a (allocate-primitive 10.0 1.0 4.0 7.0 10 100 ctx))
             (id-b (allocate-primitive 20.0 2.0 5.0 8.0 11 101 ctx))
             (id-c (allocate-primitive 30.0 3.0 6.0 9.0 12 102 ctx)))
                   
        ;; Initial state check
        (fiveam:is (= 3 count))
                   
        (fiveam:is (= 1 (slot-lookup id-map id-b)))

        ;; 2. Deallocate the middle primitive (id-b). 
        ;; This should trigger swap-and-pop: id-c moves into id-b's old physical slot (index 1).
        (deallocate-primitive id-b ctx) 
                   
        ;; Verify the count decremented
        (fiveam:is (= 2 count))
                   
        ;; 3. Verify id-b is completely dead (Generational ID catches the dangling reference)
        (fiveam:is (null (slot-lookup id-map id-b)))
                   
        ;; ;; 4. Verify id-c survived, but was swapped to physical index 1
        (let ((new-p-idx-c (slot-lookup id-map id-c)))
          (fiveam:is (= 1 new-p-idx-c))
                             
          ;; Verify the actual array data was copied over during the swap!
          ;; id-c had an X value of 30.0
          (fiveam:is (= 30.0 (aref xs new-p-idx-c))))
                   
        ;; 5. Verify id-a was completely untouched at physical index 0
        (let ((p-idx-a (slot-lookup id-map id-a)))
          (fiveam:is (= 0 p-idx-a))
          (fiveam:is (= 10.0 (aref xs p-idx-a))))
                   
        ;; 6. Deallocate the swapped element (id-c) to ensure popping the last element works
        (deallocate-primitive id-c ctx)
        (fiveam:is (= 1 count))
        (fiveam:is (null (slot-lookup id-map id-c)))
                   
        ;; id-a should still be the only survivor
        (fiveam:is (= 0 (slot-lookup id-map id-a)))
        ))))


(fiveam:test z-buffer-sorting
  (let* ((ctx (create-render-context))
         (id-0 (allocate-primitive 1.0 1.0 1.0 1.0 2 2 ctx))
         (id-1 (allocate-primitive 1.0 1.0 1.0 1.0 2 2 ctx))
         (id-2 (allocate-primitive 1.0 1.0 1.0 1.0 2 2 ctx)))
    (with-rc (z-levels dirty-z-p draw-list)
        ctx
    
      ;; Scramble the Z-levels. 
      ;; Physical 0 has Z=5
      ;; Physical 1 has Z=1
      ;; Physical 2 has Z=10
      (setf (aref z-levels id-0) 5)
      (setf (aref z-levels id-1) 1)
      (setf (aref z-levels id-2) 10)

    
      ;; Manually flag as dirty (normally done by your setters/allocators)
      (setf dirty-z-p t)
    
      ;; Run the sort function you are going to write
      (sort-draw-list ctx)
    
      ;; The draw-list should now point to physical indices in Z-order (lowest to highest)
      ;; Order should be: Physical 1 (Z=1), Physical 0 (Z=5), Physical 2 (Z=10)
      (fiveam:is (= 1 (aref draw-list 0)))
      (fiveam:is (= 0 (aref draw-list 1)))
      (fiveam:is (= 2 (aref draw-list 2)))
    
      ;; The sort function should reset the dirty flag
      (fiveam:is (null (dirty-z-p ctx))))))
