(defpackage #:vy.tests
  (:use #:cl #:fiveam)
  ;; Note: We are importing the CORE package, not "vy"!
  ;; (Adjust this name if your core package is actually named #:vy-core)
  ;; (:import-from #:vy.core)
  (:local-nicknames (#:vy #:vy.core)))

;; === How to run ===
;; Load the test system
;; (asdf:test-system "vy")
;; (in-package :vy.tests)
;; (fiveam:run! 'render-context-suite)

(in-package #:vy.tests)

(def-suite render-context-suite :description "Test the SoA Render Context")
(in-suite render-context-suite)

(test allocate-and-resize
  (let ((ctx (make-instance 'vy::render-context)))
    ;; Default capacity is 256
    (fiveam:is (= 256 (vy::context-capacity ctx)))
    
    ;; Allocate 257 to trigger the ensure-capacity resize
    (loop repeat 257 do (vy::allocate-widget-id ctx))
    
    ;; Verify capacity doubled and count is accurate
    (fiveam:is (= 512 (vy::context-capacity ctx)))
    (fiveam:is (= 257 (vy::context-count ctx)))
    ))

(test swap-and-pop-logic
  (let* ((ctx (make-instance 'vy::render-context))
         (id-0 (vy::allocate-widget-id ctx))
         (id-1 (vy::allocate-widget-id ctx))  ;; The Victim
         (id-2 (vy::allocate-widget-id ctx))) ;; The Survivor
    (declare (ignore id-0))
    
    ;; Set dummy X values so we can track the physical movement of memory
    (setf (aref (vy::xs ctx) 0) 100.0) ;; Belonged toid-0
    (setf (aref (vy::xs ctx) 1) 200.0) ;; Belonged to id-1
    (setf (aref (vy::xs ctx) 2) 300.0) ;; Belonged to id-2

    ;; Destroy the middle widget
    (vy::deallocate-widget-id ctx id-1)

    ;; 1. The total count should now be 2
    (fiveam:is (= 2 (vy::context-count ctx)))

    ;; 2. The free list should contain id-1 ready for recycling
    (fiveam:is (equal (list id-1) (vy::context-logical-free-list ctx)))

    ;; 3. The survivor's data (300.0) should have moved to physical index 1
    (fiveam:is (= 300.0 (aref (vy::xs ctx) 1)))

    ;; 4. THE CRITICAL TEST: The survivor's map MUST point to physical index 1 now!
    (fiveam:is (= 1 (aref (vy::logical-to-physical ctx) id-2)))))
