(defpackage #:vy.tests
  (:use #:cl #:fiveam)
  ;; Note: We are importing the CORE package, not "vy"!
  ;; (Adjust this name if your core package is actually named #:vy-core)
  (:import-from #:vy.core))

(in-package #:vy.tests)

(def-suite vy-suite :description "Reactive testing for Vy")
(in-suite vy-suite)


(test reactive-plumbing
      "Test test"
        (is (= 2 (1+ 1)) "Testing math")))
