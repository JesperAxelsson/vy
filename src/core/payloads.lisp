(in-package #:vy.payloads)

(defstruct text-payload
  (text       ""  :type string)
  (font-size  0.0 :type single-float)
  (bold       nil :type boolean)
  (italic     nil :type boolean)
  (underline  nil :type boolean)
  (cursor-pos 0   :type fixnum))

(defstruct toggle-payload
  (is-on nil :type boolean))