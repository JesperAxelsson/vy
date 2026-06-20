(defpackage #:vy.layout-tests
  (:use #:cl #:fiveam #:vy.utils #:vy.layout #:vy.render-context #:vy.slot-map #:vy.widget)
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
      
      (with-wc (id-map layout-masks req-ws req-hs gaps) *widget-context*
        (let ((r-idx  (slot-lookup id-map root))
              (c1-idx (slot-lookup id-map c1))
              (c2-idx (slot-lookup id-map c2)))
          
          ;; Setup Root as a Row with a gap of 10
          (update-layout-mask 
           (aref layout-masks r-idx)
           +dir-byte+
           +dir-row+)
          
          (setf (aref gaps r-idx) 10.0f0)

          ;; Child 1 wants to be 100x50
          (setf (aref req-ws c1-idx) 100.0f0)
          (setf (aref req-hs c1-idx) 50.0f0)
          
          ;; Child 2 wants to be 200x60
          (setf (aref req-ws c2-idx) 200.0f0)
          (setf (aref req-hs c2-idx) 60.0f0)
          
          ;; Run the bottom-up pass
          (measure-tree root)
          
          ;; Assertions
          ;; Width should be: 100 + 200 + 10 (gap) = 310.0
          (is (= 310.0f0 (aref req-ws r-idx)) "Root required width is incorrect")
          
          ;; Height should be: max(50, 60) = 60.0
          (is (= 60.0f0 (aref req-hs r-idx)) "Root required height is incorrect"))))))


(test layout-arrange-flex-test
  "Tests that Flex-grow correctly distributes leftover space in a Row."
  (let ((*widget-context* (create-widget-context 10)))
    (let* ((root (allocate-widget))
           (c1 (allocate-widget :parent root))
           (c2 (allocate-widget :parent root)))
      
      (with-wc (id-map layout-masks req-ws req-hs flex-grows gaps xs ys ws hs) *widget-context*
        (let ((r-idx  (slot-lookup id-map root))
              (c1-idx (slot-lookup id-map c1))
              (c2-idx (slot-lookup id-map c2)))
          
          ;; Setup Root
          (setf (aref layout-masks r-idx) #.+dir-row+)
          (setf (aref gaps r-idx) 10.0f0)
          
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
          
          ;; --- Child 1 Assertions (Static) ---
          ;; X should be 0. Width should stay 100. Height should stretch to 100.
          (is (= 0.0f0   (aref xs c1-idx)))
          (is (= 100.0f0 (aref ws c1-idx)))
          (is (=  40.0f0 (aref hs c1-idx)))
          
          ;; --- Child 2 Assertions (Flex) ---
          ;; Leftover space = 500 - (100 + 50 + 10 gap) = 340.
          ;; Child 2 Width = 50 (base) + 340 (flex) = 390.
          ;; X coordinate = Child 1 Width (100) + Gap (10) = 110.
          (is (= 110.0f0 (aref xs c2-idx)))
          (is (= 390.0f0 (aref ws c2-idx)))
          (is (=  50.0f0 (aref hs c2-idx))))))))

(test layout-justify-align-test
  "Tests that Justify :end and Align :center compute correct absolute coordinates."
  (let ((*widget-context* (create-widget-context 10)))
    (let* ((root (allocate-widget))
           (c1 (allocate-widget :parent root))
           (c2 (allocate-widget :parent root)))
                  
      (with-wc (id-map layout-masks req-ws req-hs flex-grows gaps xs ys ws hs) *widget-context*
        (let ((r-idx  (slot-lookup id-map root))
              (c1-idx (slot-lookup id-map c1))
              (c2-idx (slot-lookup id-map c2)))
                                        
          ;; Setup Root as a Row, Justify End, Align Center
          (setf (aref layout-masks r-idx) 
                (make-layout-mask +dir-row+ +justify-end+ +align-center+))
          (setf (aref gaps r-idx) 10.0f0)
                                        
          ;; Child 1: 100x50
          (setf (aref req-ws c1-idx) 100.0f0)
          (setf (aref req-hs c1-idx) 50.0f0)
          (setf (aref flex-grows c1-idx) 0.0f0)
                                        
          ;; Child 2: 50x40
          (setf (aref req-ws c2-idx) 50.0f0)
          (setf (aref req-hs c2-idx) 40.0f0)
          (setf (aref flex-grows c2-idx) 0.0f0)
                                        
          ;; Run Pipeline
          (measure-tree root)
          ;; Give the root 500x100 space
          (arrange-tree root 0.0f0 0.0f0 500.0f0 100.0f0)
                                        
          ;; --- Child 1 Assertions ---
          ;; Total width = 160. Leftover = 340. Cursor starts at 340.
          (is (= 340.0f0 (aref xs c1-idx)) "Child 1 X failed justify :end")
          ;; Align center: Parent height 100, Child height 50. Offset = (100 - 50) / 2 = 25.
          (is (= 25.0f0  (aref ys c1-idx)) "Child 1 Y failed align :center")
          (is (= 100.0f0 (aref ws c1-idx)))
          (is (= 50.0f0  (aref hs c1-idx)))
                                        
          ;; --- Child 2 Assertions ---
          ;; Cursor advanced: 340 + 100 + 10 (gap) = 450.
          (is (= 450.0f0 (aref xs c2-idx)) "Child 2 X failed justify :end")
          ;; Align center: Parent height 100, Child height 40. Offset = (100 - 40) / 2 = 30.
          (is (= 30.0f0  (aref ys c2-idx)) "Child 2 Y failed align :center")
          (is (= 50.0f0  (aref ws c2-idx)))
          (is (= 40.0f0  (aref hs c2-idx))))))))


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

