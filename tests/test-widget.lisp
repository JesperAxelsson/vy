(defpackage #:vy.widget-test
  (:use #:cl #:fiveam #:vy.widget #:vy.slot-map)
  )

;; === How to run ===
;; Load the test system
;; (asdf:test-system "vy")
;; (in-package #:vy.widget-test)
;; (fiveam:run! 'widget-topology-suite)

(in-package #:vy.widget-test)

(def-suite widget-topology-suite
  :description "Tests for the flat SoA widget tree.")
(in-suite widget-topology-suite)

(test add-child-topology-test
  "Ensures that widgets are correctly linked as parents, children, and siblings."
  
  ;; Create a fresh, temporary context specifically for this test
  (let ((*widget-context* (create-widget-context 10)))
    
    (let ((parent (allocate-widget))
          (child-1 (allocate-widget))
          (child-2 (allocate-widget))
          (child-3 (allocate-widget)))
      
      (with-wc (id-map parent-ids first-child-ids next-sibling-ids prev-sibling-ids
                       ) *widget-context*
        
        ;; --- SCENARIO 1: Adding the first child ---
        (add-child parent child-1)
        
        (let ((p-idx (slot-lookup id-map parent))
              (c1-idx (slot-lookup id-map child-1)))
          
          (is (= child-1 (aref first-child-ids p-idx)) 
              "Parent's first-child-id should point to child-1")
          (is (= parent (aref parent-ids c1-idx)) 
              "Child-1's parent-id should point to Parent")
          (is (= -1 (aref next-sibling-ids c1-idx)) 
              "Child-1 should have no next sibling")
          (is (= -1 (aref prev-sibling-ids c1-idx)) 
              "Child-1 should have no prev sibling"))
        
        ;; --- SCENARIO 2: Adding a second child ---
        (add-child parent child-2)
        
        (let ((p-idx (slot-lookup id-map parent))
              (c1-idx (slot-lookup id-map child-1))
              (c2-idx (slot-lookup id-map child-2)))
          
          (is (= child-1 (aref first-child-ids p-idx)) 
              "Parent's first-child-id should STILL point to child-1")
          (is (= child-2 (aref next-sibling-ids c1-idx)) 
              "Child-1's next-sibling-id should point to child-2")
          (is (= child-1 (aref prev-sibling-ids c2-idx)) 
              "Child-2's prev-sibling-id should point to child-1")
          (is (= parent (aref parent-ids c2-idx)) 
              "Child-2's parent-id should point to parent"))
        
        ;; --- SCENARIO 3: Adding a third child (Tests the traversal loop) ---
        (add-child parent child-3)
        
        (let ((c2-idx (slot-lookup id-map child-2))
              (c3-idx (slot-lookup id-map child-3)))
          
          (is (= child-3 (aref next-sibling-ids c2-idx)) 
              "Child-2's next sibling should be updated to child-3")
          (is (= child-2 (aref prev-sibling-ids c3-idx)) 
              "Child-3's prev sibling should point back to child-2")
          (is (= -1 (aref next-sibling-ids c3-idx)) 
              "Child-3 should be the end of the line (-1)"))))))
 
