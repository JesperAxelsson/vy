(defpackage #:vy.layout-tests
  (:use #:cl #:fiveam #:vy.utils #:vy.layout #:vy.render-context #:vy.slot-map #:vy.widget #:vy.widget-context)
  ;; Note: We are importing the CORE package, not "vy"!
  ;; (Adjust this name if your core package is actually named #:vy-core)
  ;; (:import-from #:vy.core)
  (:local-nicknames (#:vy #:vy.core)))

;; === How to run ===
;; Load the test system
;; (asdf:test-system "vy")
;; (in-package #:vy.layout-tests)
;; (fiveam:run! 'layout-suite)

(in-package #:vy.layout-tests)

(def-suite layout-suite :description "Test the layout and measure")
(in-suite layout-suite)

(test layout-measure-row-test
  "Tests that a Row correctly sums its children's required sizes and gaps."
  (let ((*widget-context* (create-widget-context 10)))
    (let* ((root (allocate-widget))
           (c1 (allocate-widget :parent root))
           (c2 (allocate-widget :parent root)))
      
      (with-wc (id-map layout-masks req-ws req-hs gaps
                       pad-ls pad-rs pad-ts pad-bs
                       )
          *widget-context*
        (let ((r-idx  (slot-lookup id-map root))
              (c1-idx (slot-lookup id-map c1))
              (c2-idx (slot-lookup id-map c2)))
          
          ;; Setup Root as a Row with a gap of 10
          (update-layout-mask 
           (aref layout-masks r-idx)
           +dir-byte+
           +dir-row+)
          
          (setf (aref gaps r-idx) 10.0f0)

          ;; Add Padding: 5 Left/Right, 10 Top/Bottom
          (setf (aref pad-ls r-idx)  3.0f0
                (aref pad-rs r-idx)  7.0f0
                (aref pad-ts r-idx) 11.0f0
                (aref pad-bs r-idx)  9.0f0)

          ;; Child 1 wants to be 100x50
          (setf (aref req-ws c1-idx) 100.0f0
                (aref req-hs c1-idx)  50.0f0)
          
          ;; Child 2 wants to be 200x60
          (setf (aref req-ws c2-idx) 200.0f0
                (aref req-hs c2-idx)  60.0f0)
          
          ;; Run the bottom-up pass
          (measure-tree root)
          
          ;; Assertions
          ;; Width should be: 100 + 200 + 10 (gap) + 3 (pad-l) + 7 (pad-r) = 320.0
          (is (= 320.0f0 (aref req-ws r-idx)) "Root required width is incorrect")
          
          ;; Height should be: max(50, 60) + 11 (pad-t) + 9 (pad-b) = 80.0
          (is (= 80.0f0 (aref req-hs r-idx)) "Root required height is incorrect"))))))


(test layout-arrange-flex-test
  "Tests that Flex-grow correctly distributes leftover space in a Row."
  (let ((*widget-context* (create-widget-context 10)))
    (let* ((root (allocate-widget))
           (c1 (allocate-widget :parent root))
           (c2 (allocate-widget :parent root)))
      
      (with-wc (id-map layout-masks req-ws req-hs flex-grows gaps xs ys ws hs
                       rel-xs rel-ys
                       pad-ls pad-rs pad-ts pad-bs)
          *widget-context*
        (let ((r-idx  (slot-lookup id-map root))
              (c1-idx (slot-lookup id-map c1))
              (c2-idx (slot-lookup id-map c2)))
          
          ;; Setup Root
          (setf (aref layout-masks r-idx) (make-layout-mask +dir-row+ +justify-start+ +align-stretch+))
          (setf (aref gaps r-idx) 10.0f0)

          ;; Assymmetrical padding to test offset calculations
          (setf (aref pad-ls r-idx) 10.0f0
                (aref pad-rs r-idx) 20.0f0
                (aref pad-ts r-idx) 5.0f0
                (aref pad-bs r-idx) 15.0f0)
          
          ;; Child 1: Fixed width 100, no flex
          (setf (aref req-ws c1-idx) 100.0f0)
          (setf (aref req-hs c1-idx) 40.0f0)
          (setf (aref flex-grows c1-idx) 0.0f0)
          
          ;; Child 2: Base width 50, but grabs all leftover space (flex-grow 1.0)
          (setf (aref req-ws c2-idx) 50.0f0)
          (setf (aref req-hs c2-idx) 50.0f0)
          (setf (aref flex-grows c2-idx) 1.0f0)
          
          ;; The layout pipeline requires Measure to run before Arrange!
          (measure-tree root)
          
          ;; Force the Root to occupy a 500x100 screen starting at 0,0
          (arrange-tree root 0.0f0 0.0f0 500.0f0 100.0f0)

          ;; Inner bounds calculation:
          ;; Inner-W = 500 - 10 - 20 = 470
          ;; Inner-H = 100 - 5 - 15 = 80
          ;; Leftover = 470 - (100 + 50 + 10 gap) = 310
          
          ;; --- Child 1 Assertions (Static) ---
          ;; X should be pushed by pad-l (10). Y pushed by pad-t (5).
          ;; Height should stretch to inner height (80).
          (is (= 10.0f0  (aref rel-xs c1-idx)))
          (is (= 5.0f0   (aref rel-ys c1-idx)))
          (is (= 100.0f0 (aref ws c1-idx)))
          (is (= 80.0f0  (aref hs c1-idx)))
          
          ;; --- Child 2 Assertions (Flex) ---
          ;; Width = 50 (base) + 310 (flex) = 360.
          ;; X coordinate = Inner-X (10) + Child 1 Width (100) + Gap (10) = 120.
          (is (= 120.0f0 (aref rel-xs c2-idx)))
          (is (= 5.0f0   (aref rel-ys c2-idx)))
          (is (= 360.0f0 (aref ws c2-idx)))
          (is (= 80.0f0  (aref hs c2-idx)))
          )))))


(test layout-column-flex-test
  "Tests that a Column correctly measures its children and distributes vertical flex-grow space."
  (let ((*widget-context* (create-widget-context 10)))
    (let* ((root (allocate-widget))
           (c1 (allocate-widget :parent root))
           (c2 (allocate-widget :parent root)))
                  
      (with-wc (id-map layout-masks req-ws req-hs flex-grows gaps xs ys ws hs 
                       rel-xs rel-ys
                       pad-ls pad-rs pad-ts pad-bs) 
          *widget-context*
        (let ((r-idx  (slot-lookup id-map root))
              (c1-idx (slot-lookup id-map c1))
              (c2-idx (slot-lookup id-map c2)))
                                        
          ;; Setup Root as Column, Justify Start, Align Stretch (to test cross-axis)
          (setf (aref layout-masks r-idx) 
                (make-layout-mask +dir-col+ +justify-start+ +align-stretch+))
          (setf (aref gaps r-idx) 10.0f0)
                                        
          ;; Add Padding: 5 Left/Right, 10 Top/Bottom
          (setf (aref pad-ls r-idx) 5.0f0
                (aref pad-rs r-idx) 5.0f0
                (aref pad-ts r-idx) 10.0f0
                (aref pad-bs r-idx) 10.0f0)
                                        
          ;; Child 1: 100w x 50h, no flex
          (setf (aref req-ws c1-idx) 100.0f0)
          (setf (aref req-hs c1-idx) 50.0f0)
          (setf (aref flex-grows c1-idx) 0.0f0)
                                        
          ;; Child 2: 80w x 40h, grabs leftover vertical space
          (setf (aref req-ws c2-idx) 80.0f0)
          (setf (aref req-hs c2-idx) 40.0f0)
          (setf (aref flex-grows c2-idx) 1.0f0)
                                        
          ;; --- 1. Measure Pass ---
          (measure-tree root)
                                        
          ;; Expected Req Width: max(100, 80) + 5 (pad-l) + 5 (pad-r) = 110.0
          (is (= 110.0f0 (aref req-ws r-idx)) "Column required width is incorrect")
          ;; Expected Req Height: 50 + 40 + 10 (gap) + 10 (pad-t) + 10 (pad-b) = 120.0
          (is (= 120.0f0 (aref req-hs r-idx)) "Column required height is incorrect")
                                        
          ;; --- 2. Arrange Pass ---
          ;; Force the root to 200x400 at 0,0
          (arrange-tree root 0.0f0 0.0f0 200.0f0 400.0f0)
                                        
          ;; Inner calculations:
          ;; Inner Width = 200 - 10 (padding) = 190.
          ;; Inner Height = 400 - 20 (padding) = 380.
          ;; Leftover Height = Actual_H (400) - Req_H (120) = 280.
                                        
          ;; --- Child 1 Assertions (Static) ---
          ;; X should be pushed by pad-l (5). Y pushed by pad-t (10).
          ;; Width should stretch to Inner Width (190). Height stays at 50.
          (is (= 5.0f0   (aref rel-xs c1-idx)))
          (is (= 10.0f0  (aref rel-ys c1-idx)))
          (is (= 190.0f0 (aref ws     c1-idx)))
          (is (= 50.0f0  (aref hs     c1-idx)))
                                        
          ;; --- Child 2 Assertions (Flex) ---
          ;; X matches child 1 (5). Y = C1_Y (10) + C1_H (50) + Gap (10) = 70.
          ;; Width stretches to 190. Height = Base (40) + Flex (280) = 320.
          (is (= 5.0f0   (aref rel-xs c2-idx)))
          (is (= 70.0f0  (aref rel-ys c2-idx)))
          (is (= 190.0f0 (aref ws c2-idx)))
          (is (= 320.0f0 (aref hs c2-idx))))))))



(test layout-exhaustive-alignment-test
  "Tests multiple combinations of Justify and Align using a data table."
  ;; Table format: (justify align expected-c1-x expected-c1-y expected-c2-x expected-c2-y)
  (let ((test-cases 
          `((,+justify-end+   ,+align-center+  325.0 220.0 435.0 225.0)
            (,+justify-start+ ,+align-start+     5.0  10.0 115.0  10.0)
            ;; Add as many combinations as you want right here!
            ;; (,+justify-center+ ,+align-end+  ...  ...  ...  ...)
            )))
                 
    (loop for (justify align exp-c1-x exp-c1-y exp-c2-x exp-c2-y) in test-cases do
                      
          ;; We recreate the context inside the loop so each combination starts completely fresh
             (let ((*widget-context* (create-widget-context 10)))
               (let* ((root (allocate-widget))
                      (c1 (allocate-widget :parent root))
                      (c2 (allocate-widget :parent root)))
                                                       
                 (with-wc (id-map layout-masks req-ws req-hs flex-grows gaps 
                                  rel-xs rel-ys
                                  xs ys ws hs pad-ls pad-rs pad-ts pad-bs) *widget-context*
                   (let ((r-idx  (slot-lookup id-map root))
                         (c1-idx (slot-lookup id-map c1))
                         (c2-idx (slot-lookup id-map c2)))
                                                                                                       
                     ;; Setup Root dynamically based on loop variables
                     (setf (aref layout-masks r-idx) 
                           (make-layout-mask +dir-row+ justify align))
                     (setf (aref gaps r-idx) 10.0f0)
                                                            
                     ;; Padding
                     (setf (aref pad-ls r-idx) 5.0f0  (aref pad-rs r-idx) 15.0f0
                           (aref pad-ts r-idx) 10.0f0 (aref pad-bs r-idx) 20.0f0)
                                                                          
                     ;; Child 1: 100x50
                     (setf (aref req-ws c1-idx) 100.0f0) (setf (aref req-hs c1-idx) 50.0f0)
                     (setf (aref flex-grows c1-idx) 0.0f0)
                                                                                                       
                     ;; Child 2: 50x40
                     (setf (aref req-ws c2-idx) 50.0f0) (setf (aref req-hs c2-idx) 40.0f0)
                     (setf (aref flex-grows c2-idx) 0.0f0)
                                                                                                       
                     ;; Run Pipeline
                     (measure-tree root)
                     (arrange-tree root 0.0f0 0.0f0 500.0f0 500.0f0)
                                                            
                     ;; Custom error messages to know EXACTLY which combo failed
                     (let ((fail-msg (format nil "Failed on Justify: ~A, Align: ~A" justify align)))
                       (is (= exp-c1-x (aref rel-xs c1-idx)) (format nil "~A Expected: ~A Got: ~A" fail-msg exp-c1-x (aref rel-xs c1-idx)))
                       (is (= exp-c1-y (aref rel-ys c1-idx)) (format nil "~A Expected: ~A Got: ~A" fail-msg exp-c1-y (aref rel-ys c1-idx)))
                       (is (= exp-c2-x (aref rel-xs c2-idx)) (format nil "~A Expected: ~A Got: ~A" fail-msg exp-c2-x (aref rel-xs c2-idx)))
                       (is (= exp-c2-y (aref rel-ys c2-idx)) (format nil "~A Expected: ~A Got: ~A" fail-msg exp-c2-y (aref rel-ys c2-idx)))
                       ))))))))



(test layout-dirty-flag-optimization-test
  "Tests that arrange-tree does not trigger the dirty-p flag if geometry is unchanged."
  (let ((*widget-context* (create-widget-context 10)))
    (let ((root (allocate-widget)))
      (with-wc (id-map layout-masks xs ys ws hs dirty-p) *widget-context*
        (let ((r-idx (slot-lookup id-map root)))
                                        
          ;; Set root to absolute 
          (setf (aref layout-masks r-idx) 
                (make-layout-mask +dir-absolute+ +justify-start+ +align-stretch+))
                                        
          ;; 1. First run: It should write coordinates and flag dirty
          (arrange-tree root 0.0f0 0.0f0 500.0f0 500.0f0)
          (is (eq t (aref dirty-p r-idx)) "Widget should be dirty after initial layout")
                                        
          ;; 2. Simulate the Render Sync loop clearing the flag
          (setf (aref dirty-p r-idx) nil)
                                        
          ;; 3. Second run: Window didn't resize. Run arrange-tree again with exact same inputs.
          (arrange-tree root 0.0f0 0.0f0 500.0f0 500.0f0)
                                        
          ;; 4. Check the optimization!
          (is (eq nil (aref dirty-p r-idx)) "Optimization failed: Widget was needlessly marked dirty!"))))))


(test transform-and-clip-tree-test
  "Tests that relative coordinates are converted to absolute, and generational AABB clipping is correct."
  (let ((*widget-context* (create-widget-context 10)))
    ;; Setup the Tree Topology
    ;; Root
    ;;  |- Parent
    ;;  |   |- Child
    ;;  |   |   |- Grandchild
    ;;  |   |- Hidden-Child (Out of bounds)
    (let* ((root         (allocate-widget))
           (parent       (allocate-widget :parent root))
           (child        (allocate-widget :parent parent))
           (grandchild   (allocate-widget :parent child))
           (hidden-child (allocate-widget :parent parent)))
      
      (with-wc (id-map 
                rel-xs rel-ys ws hs 
                xs ys clip-xs clip-ys clip-ws clip-hs)
          *widget-context*
        (let ((r-idx  (slot-lookup id-map root))
              (p-idx  (slot-lookup id-map parent))
              (c-idx  (slot-lookup id-map child))
              (g-idx  (slot-lookup id-map grandchild))
              (h-idx  (slot-lookup id-map hidden-child)))
          
          ;; 1. Inject the Relative Coordinates & Sizes (Mocking layout output)
          
          ;; Root: 500x500 screen
          (setf (aref rel-xs r-idx)   0.0f0 (aref rel-ys r-idx)   0.0f0 
                (aref ws r-idx)     500.0f0 (aref hs r-idx)     500.0f0)
          
          ;; Parent: 100x100 box, placed at 50,50 inside Root
          (setf (aref rel-xs p-idx)  50.0f0 (aref rel-ys p-idx)  50.0f0 
                (aref ws p-idx)     100.0f0 (aref hs p-idx)     100.0f0)
          
          ;; Child: 100x100 box, placed at 50,50 inside Parent (Hangs off right/bottom)
          (setf (aref rel-xs c-idx)  50.0f0 (aref rel-ys c-idx)  50.0f0 
                (aref ws c-idx)     100.0f0 (aref hs c-idx)     100.0f0)
          
          ;; Grandchild: 100x100 box, placed at 10,10 inside Child (Hangs even further off)
          (setf (aref rel-xs g-idx)  10.0f0 (aref rel-ys g-idx)  10.0f0 
                (aref ws g-idx)     100.0f0 (aref hs g-idx)     100.0f0)

          ;; Hidden-Child: Placed at 200,200 inside Parent (Completely outside Parent's 100x100 bound)
          (setf (aref rel-xs h-idx) 200.0f0 (aref rel-ys h-idx) 200.0f0 
                (aref ws h-idx)      50.0f0 (aref hs h-idx)      50.0f0)

          ;; 2. Run the Transform and Clip Pass!
          ;; We feed it the ultimate screen boundary (0,0 to 500,500)
          (transform-and-clip-tree root 0.0f0 0.0f0 0.0f0 0.0f0 500.0f0 500.0f0)
          
          ;; 3. Assert Absolute Coordinates
          (is (=  50.0f0 (aref xs p-idx)) "Parent absolute X is incorrect")
          (is (=  50.0f0 (aref ys p-idx)) "Parent absolute Y is incorrect")
          
          (is (= 100.0f0 (aref xs c-idx)) "Child absolute X is incorrect")
          (is (= 100.0f0 (aref ys c-idx)) "Child absolute Y is incorrect")
          
          (is (= 110.0f0 (aref xs g-idx)) "Grandchild absolute X is incorrect")
          (is (= 110.0f0 (aref ys g-idx)) "Grandchild absolute Y is incorrect")

          ;; 4. Assert Clipping Coordinates
          ;; Parent should be unclipped (fully inside screen 500x500)
          (is (=  50.0f0 (aref clip-xs p-idx)) "Parent clip X is incorrect")
          (is (= 100.0f0 (aref clip-ws p-idx)) "Parent clip width should be unclipped")

          ;; Child should be sliced exactly in half by Parent's boundary
          (is (= 100.0f0 (aref clip-xs c-idx)) "Child clip X is incorrect")
          (is (= 100.0f0 (aref clip-ys c-idx)) "Child clip Y is incorrect")
          (is (=  50.0f0 (aref clip-ws c-idx)) "Child clip width should be sliced by parent")
          (is (=  50.0f0 (aref clip-hs c-idx)) "Child clip height should be sliced by parent")

          ;; Grandchild should be severely sliced by Child's ALREADY sliced boundary
          (is (= 110.0f0 (aref clip-xs g-idx)) "Grandchild clip X is incorrect")
          (is (= 110.0f0 (aref clip-ys g-idx)) "Grandchild clip Y is incorrect")
          (is (=  40.0f0 (aref clip-ws g-idx)) "Grandchild clip width should be constrained to 40")
          (is (=  40.0f0 (aref clip-hs g-idx)) "Grandchild clip height should be constrained to 40")

          ;; Hidden-child should be completely clamped to 0 width/height
          (is (=   0.0f0 (aref clip-ws h-idx)) "Hidden-Child width must clamp to 0.0")
          (is (=   0.0f0 (aref clip-hs h-idx)) "Hidden-Child height must clamp to 0.0"))))))

