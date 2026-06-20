(defpackage #:vy.widget-test
  (:use #:cl #:fiveam #:vy.utils #:vy.widget #:vy.slot-map)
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
        (widget-add-child parent child-1)
        
        (let ((p-idx  (slot-lookup id-map parent))
              (c1-idx (slot-lookup id-map child-1)))
          
          (is (= child-1 (aref first-child-ids p-idx)) 
              "Parent's first-child-id should point to child-1")
          (is (= parent (aref parent-ids c1-idx)) 
              "Child-1's parent-id should point to Parent")
          (is (= +null-id+ (aref next-sibling-ids c1-idx)) 
              "Child-1 should have no next sibling")
          (is (= +null-id+ (aref prev-sibling-ids c1-idx)) 
              "Child-1 should have no prev sibling"))
        
        ;; --- SCENARIO 2: Adding a second child ---
        (widget-add-child parent child-2)
        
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
        (widget-add-child parent child-3)
        
        (let ((c2-idx (slot-lookup id-map child-2))
              (c3-idx (slot-lookup id-map child-3)))
          
          (is (= child-3 (aref next-sibling-ids c2-idx)) 
              "Child-2's next sibling should be updated to child-3")
          (is (= child-2 (aref prev-sibling-ids c3-idx)) 
              "Child-3's prev sibling should point back to child-2")
          (is (= +null-id+ (aref next-sibling-ids c3-idx)) 
              "Child-3 should be the end of the line (+null-id+)"))))))

(test add-child-via-parent-test
  "Ensures that widgets are correctly linked as parents, children, and siblings."
  
  ;; Create a fresh, temporary context specifically for this test
  (let ((*widget-context* (create-widget-context 10)))
    
    (let* ((parent (allocate-widget))
           (child-1 (allocate-widget :parent parent))
           (child-2 (allocate-widget :parent parent))
           (child-3 (allocate-widget :parent child-1))
           )

      (with-wc (id-map parent-ids first-child-ids next-sibling-ids prev-sibling-ids
                       ) *widget-context*
        
        (let ((p-idx  (slot-lookup id-map parent))
              (c1-idx (slot-lookup id-map child-1))
              (c2-idx (slot-lookup id-map child-2))
              (c3-idx (slot-lookup id-map child-3))
              )
          
          (is (= child-1 (aref first-child-ids p-idx)) 
              "Parent's first-child-id should point to child-1")
          (is (= parent (aref parent-ids c1-idx)) 
              "Child-1's parent-id should point to Parent")
          (is (= parent (aref parent-ids c2-idx)) 
              "Child-2's parent-id should point to Parent")
          (is (= child-1 (aref parent-ids c3-idx)) 
              "Child-3's parent-id should point to Parent")

          )))))
 

(test remove-middle-child-test
  "Tests that removing a child from the middle correctly stitches siblings together."
  (let ((*widget-context* (create-widget-context 10)))
    (let* ((parent (allocate-widget))
           (child-1 (allocate-widget :parent parent))
           (child-2 (allocate-widget :parent parent))
           (child-3 (allocate-widget :parent parent)))
      
      ;; 1. Remove the middle child
      (widget-remove child-2)
      
      (with-wc (id-map next-sibling-ids prev-sibling-ids)
          *widget-context*

        (let ((c1-idx (slot-lookup id-map child-1))
              (c3-idx (slot-lookup id-map child-3)))
          
          ;; Child 1's next should now skip Child 2 and point to Child 3
          (is (= child-3 (aref next-sibling-ids c1-idx)))
          ;; Child 3's prev should now skip Child 2 and point to Child 1
          (is (= child-1 (aref prev-sibling-ids c3-idx)))
          
          ;; Ensure the ID was actually freed
          (is (null (slot-lookup id-map child-2))))))))

(test remove-edge-children-test
  "Tests that removing the first or last child correctly updates the parent's pointers."
  (let ((*widget-context* (create-widget-context 10)))
    (let* ((parent (allocate-widget))
           (child-1 (allocate-widget :parent parent))
           (child-2 (allocate-widget :parent parent)))
                     
      (with-wc (count id-map next-sibling-ids prev-sibling-ids first-child-ids last-child-ids)
          *widget-context*
        ;; 1. Remove the FIRST child
        (widget-remove child-1)
        (let ((p-idx (slot-lookup id-map parent)))
          (is (= child-2 (aref first-child-ids p-idx))
              "Parent's first-child-id should now point to child-2")
          ;; Child-2 should no longer have a previous sibling
          (is (= +null-id+ (aref prev-sibling-ids (slot-lookup id-map child-2)))))
                               
        ;; 2. Remove the LAST child (which is now child-2)
        (widget-remove child-2)
        (let ((p-idx (slot-lookup id-map parent)))
          (is (= +null-id+ (aref first-child-ids p-idx))
              "Parent should be completely empty (first = null)")
          (is (= +null-id+ (aref last-child-ids p-idx))
              "Parent should be completely empty (last = null)"))))))


(test cascading-delete-and-swap-test
  "Tests that deleting a parent recursively kills children and triggers swap-and-pop."
  (let ((*widget-context* (create-widget-context 10)))
    ;; Allocate in this specific order to test the swap logic
    (let* ((victim-parent (allocate-widget))              ; idx 0
           (victim-child (allocate-widget :parent victim-parent)) ; idx 1
           (survivor-1 (allocate-widget))                 ; idx 2
           (survivor-2 (allocate-widget))               ; idx 3
           ) 
      
                  
      (with-wc (count id-map next-sibling-ids prev-sibling-ids first-child-ids)
          *widget-context*
        ;; Verify initial count
        (is (= 4 count))
                            
        ;; Kill the parent. This should also kill victim-child!
        (widget-remove victim-parent)
                            
        ;; 1. Verify Count
        (is (= 2 count) "Count should drop by 2 because of the cascading delete")
                            
        ;; 2. Verify IDs are freed
        (is (null (slot-lookup id-map victim-parent)))
        (is (null (slot-lookup id-map victim-child)))
                            
        ;; 3. Verify Swap-and-Pop occurred correctly
        ;; survivor-1 and survivor-2 should have been moved to physical indices 0 and 1
        (is (not (null (slot-lookup id-map survivor-1))))
        (is (not (null (slot-lookup id-map survivor-2))))

        ;; Specifically, check the reverse lookup array to ensure the macro swapped the logical-ids!
        (is (and (= survivor-1 (slot-reverse-lookup id-map 0))
                 (= survivor-2 (slot-reverse-lookup id-map 1)))
            "The first physical slot should now be occupied by one of the survivors")
        ))))
