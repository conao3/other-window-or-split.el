;;; other-window-or-split-tests.el --- Window regression tests -*- lexical-binding: t; -*-

;; This file is part of other-window-or-split and is distributed under
;; the GNU General Public License, version 3 or (at your option) later.

;;; Commentary:

;; Regression tests for window splitting, selection and resizing.

;;; Code:

(require 'ert)
(require 'wid-edit)
(require 'other-window-or-split)

(defmacro ws-test--with-window (&rest body)
  "Run BODY from a single-window layout with known test settings."
  `(save-window-excursion
     (delete-other-windows)
     (switch-to-buffer (get-buffer-create "*ws-test*"))
     (let ((window-min-width 3)
           (window-min-height 2)
           (window-combination-resize nil)
           (other-window-or-split-preferred-direction 'auto)
           (ws-split-window-width-with-em 90)
           (ws-split-window-hight-with-em 50))
       ,@body)))

(ert-deftest ws-test-backward-splits-a-single-window ()
  (ws-test--with-window
   (let ((original (selected-window)))
     (ws-previous-other-window-or-split)
     (should (= (length (window-list nil 'nomini)) 2))
     (should (eq (selected-window) (previous-window original 'nomini))))))

(ert-deftest ws-test-navigation-prefixes ()
  (ws-test--with-window
   (ws-split-window-vertically-n 3)
   (let* ((first (selected-window))
          (second (next-window first 'nomini))
          (third (next-window second 'nomini)))
     (let ((current-prefix-arg 2))
       (call-interactively #'ws-other-window-or-split))
     (should (eq (selected-window) third))
     (ws-other-window-or-split -1)
     (should (eq (selected-window) second))
     (ws-previous-other-window-or-split -2)
     (should (eq (selected-window) first))
     (let ((current-prefix-arg 2))
       (call-interactively #'ws-previous-other-window-or-split))
     (should (eq (selected-window) second))
     (should (= (length (window-list nil 'nomini)) 3)))))

(ert-deftest ws-test-zero-prefix-does-not-split ()
  (ws-test--with-window
   (let ((original (selected-window)))
     (ws-other-window-or-split 0)
     (ws-previous-other-window-or-split 0)
     (should (eq (selected-window) original))
     (should (one-window-p t)))))

(ert-deftest ws-test-invalid-navigation-counts-do-not-split ()
  (ws-test--with-window
   (dolist (command '(other-window-or-split other-window-or-split-previous))
     (dolist (count '(0.0 1.5 -2.5 "2" (4)))
       (should-error (funcall command count) :type 'user-error))
     (should (one-window-p t)))))

(ert-deftest ws-test-split-width-threshold ()
  (dolist (offset '(0 1))
    (ws-test--with-window
     (cl-letf (((symbol-function 'window-body-width) (lambda (&rest _) 60))
               ((symbol-function 'window-body-height) (lambda (&rest _) 30)))
       (let ((ws-split-window-width-with-em (+ 20 offset)))
         (ws-split-window-dwim)
         (should (= (length (window-list nil 'nomini)) (- 3 offset)))
         (should (window-combined-p nil t)))))))

(ert-deftest ws-test-split-height-threshold ()
  (dolist (offset '(0 1))
    (ws-test--with-window
     (cl-letf (((symbol-function 'window-body-width) (lambda (&rest _) 59))
               ((symbol-function 'window-body-height) (lambda (&rest _) 30)))
       (let ((ws-split-window-hight-with-em (+ 10 offset)))
         (ws-split-window-dwim)
         (should (= (length (window-list nil 'nomini)) (- 3 offset)))
         (should (window-combined-p)))))))

(ert-deftest ws-test-split-falls-back-for-fixed-width-window ()
  (ws-test--with-window
   (let ((window-size-fixed 'width))
     (cl-letf (((symbol-function 'window-body-height) (lambda (&rest _) 5)))
       (ws-split-window-dwim)))
   (should (window-combined-p))
   (should (= (length (window-list nil 'nomini)) 2))))

(ert-deftest ws-test-preferred-split-direction-overrides-shape ()
  (dolist (direction '(horizontal vertical))
    (ws-test--with-window
     (let ((other-window-or-split-preferred-direction direction)
           (horizontal (eq direction 'horizontal))
           (original (selected-window)))
       (cl-letf (((symbol-function 'window-body-width)
                  (lambda (&rest _) (if horizontal 20 60)))
                 ((symbol-function 'window-body-height)
                  (lambda (&rest _) 20)))
         (other-window-or-split))
       (should-not (eq (selected-window) original))
       (should (window-combined-p nil horizontal))
       (should (= (length (window-list nil 'nomini)) 2))))))

(ert-deftest ws-test-preferred-split-direction-falls-back ()
  (dolist (direction '(horizontal vertical))
    (ws-test--with-window
     (let* ((other-window-or-split-preferred-direction direction)
            (horizontal (eq direction 'horizontal))
            (window-size-fixed (if horizontal 'width 'height)))
       (other-window-or-split-dwim)
       (should (window-combined-p nil (not horizontal)))
       (should (= (length (window-list nil 'nomini)) 2))))))

(ert-deftest ws-test-invalid-preferred-direction-preserves-layout ()
  (ws-test--with-window
   (let ((other-window-or-split-preferred-direction 'diagonal))
     (should-error (other-window-or-split-dwim) :type 'user-error)
     (should (one-window-p t)))))

(ert-deftest ws-test-split-impossible-preserves-layout ()
  (ws-test--with-window
   (let ((window-min-width (window-total-width))
         (window-min-height (window-total-height))
         (original (selected-window)))
     (should-error (ws-other-window-or-split) :type 'user-error)
     (should (eq (selected-window) original))
     (should (one-window-p t)))))

(ert-deftest ws-test-extreme-frame-resize-preserves-layout ()
  (ws-test--with-window
   (cl-letf (((symbol-function 'frame-inner-width) (lambda (&rest _) 5))
             ((symbol-function 'frame-inner-height) (lambda (&rest _) 4)))
     (should-error (ws-split-window-dwim) :type 'user-error))
   (should (one-window-p t))))

(ert-deftest ws-test-caps-automatic-count-at-window-minimum ()
  (ws-test--with-window
   (let ((window-min-height (1+ (/ (window-total-height) 3)))
         (ws-split-window-hight-with-em 1))
     (cl-letf (((symbol-function 'window-body-width) (lambda (&rest _) 10)))
       (ws-split-window-dwim))
     (should (= (length (window-list nil 'nomini)) 2))
     (dolist (window (window-list nil 'nomini))
       (should (>= (window-total-height window) window-min-height))))))

(ert-deftest ws-test-divider-fits-within-configured-window-minimum ()
  (dolist (count '(2 3))
    (ws-test--with-window
     (let* ((width (window-pixel-width))
            (window-min-width (/ width count)))
       (cl-letf (((symbol-function 'other-window-or-split--extra-divider)
                  (lambda (_) (max 1 (/ width (* 2 count))))))
         (ws-split-window-horizontally-n count))
       (should (window-combined-p nil t))
       (should (= (length (window-list nil 'nomini)) count))
       (dolist (window (window-list nil 'nomini))
         (should (>= (window-pixel-width window) window-min-width)))))))

(ert-deftest ws-test-explicit-invalid-counts-preserve-layout ()
  (ws-test--with-window
   (dolist (split '(ws-split-window-vertically-n ws-split-window-horizontally-n))
     (dolist (count '(0 1 -2 2.5 100000))
       (should-error (funcall split count) :type 'user-error)))
   (should (one-window-p t))))

(ert-deftest ws-test-partial-split-rolls-back ()
  (ws-test--with-window
   (let ((original (symbol-function 'split-window))
         (calls 0))
     (cl-letf (((symbol-function 'split-window)
                (lambda (&rest args)
                  (if (= (cl-incf calls) 2)
                      (error "Split interrupted")
                    (apply original args)))))
       (should-error (ws-split-window-vertically-n 3))
       (should (= calls 2))))
   (should (one-window-p t))))

(ert-deftest ws-test-side-window-participation ()
  (ws-test--with-window
   (let* ((main (selected-window))
          (side (display-buffer-in-side-window
                 (get-buffer-create "*ws-side*")
                 '((side . bottom)))))
     (ws-other-window-or-split)
     (should (eq (selected-window) side))
     (should-error (ws-split-window-dwim) :type 'user-error)
     (set-window-parameter side 'no-other-window t)
     (select-window main)
     (ws-other-window-or-split)
     (should (= (length (window-list nil 'nomini)) 3))
     (should (eq (window-parameter side 'window-side) 'bottom))
     (should-not (eq (selected-window) side)))))

(ert-deftest ws-test-navigation-with-ignored-window-parameters ()
  (ws-test--with-window
   (let ((original (selected-window))
         (other (split-window-below))
         (ignore-window-parameters t))
     (set-window-parameter other 'no-other-window t)
     ;; Whether this window is reachable depends on the Emacs version.
     (other-window 1)
     (let ((reachable (eq (selected-window) other)))
       (select-window original)
       (other-window-or-split)
       (should-not (eq (selected-window) original))
       (should (eq (eq (selected-window) other) reachable))
       (should (= (length (window-list nil 'nomini)) (if reachable 2 3)))))))

(ert-deftest ws-test-dedicated-window-remains-dedicated ()
  (ws-test--with-window
   (let ((original (selected-window))
         (buffer (current-buffer)))
     (set-window-dedicated-p original t)
     (ws-other-window-or-split)
     (should-not (eq (selected-window) original))
     (should (eq (window-buffer original) buffer))
     (should (window-dedicated-p original))
     (should-not (window-dedicated-p (selected-window))))))

(ert-deftest ws-test-active-minibuffer-suppresses-auto-split ()
  (ws-test--with-window
   (cl-letf (((symbol-function 'active-minibuffer-window) #'minibuffer-window))
     (ws-other-window-or-split)
     (ws-previous-other-window-or-split))
   (should (one-window-p t))))

(ert-deftest ws-test-other-window-override-is-honored ()
  (ws-test--with-window
   (let (received)
     (unwind-protect
         (progn
           (set-window-parameter nil 'other-window
                                 (lambda (count _) (setq received count)))
           (ws-previous-other-window-or-split 2)
           (should (= received -2))
           (should (one-window-p t)))
       (set-window-parameter nil 'other-window nil)))))

(ert-deftest ws-test-positive-thresholds-and-reload ()
  (dolist (option '(other-window-or-split-width-threshold
                    other-window-or-split-height-threshold))
    (let ((widget (widget-convert (get option 'custom-type))))
      (should (widget-apply widget :match 1))
      (dolist (value '(0 -1 1.5 "20"))
        (should-not (widget-apply widget :match value)))))
  (ws-test--with-window
   (let ((ws-split-window-width-with-em 24)
         (ws-split-window-hight-with-em 17))
     (load (locate-library "other-window-or-split.el" t) nil t)
     (should (= ws-split-window-width-with-em 24))
     (should (= ws-split-window-hight-with-em 17))
     (ws-previous-other-window-or-split)
     (should (> (length (window-list nil 'nomini)) 1))))
  (ws-test--with-window
   (let ((ws-split-window-width-with-em 0)
         (ws-split-window-hight-with-em 0))
     (should-error (ws-split-window-dwim) :type 'user-error)
     (should (one-window-p t)))))

(ert-deftest ws-test-resize-right-window-and-exit-with-symbolic-key ()
  (ws-test--with-window
   (select-window (split-window-right))
   (let ((width (window-total-width))
         (keys '([?l] [f5]))
         called)
     (cl-letf (((symbol-function 'read-key-sequence-vector)
                (lambda (&rest _) (pop keys)))
               ((symbol-function 'key-binding)
                (lambda (&rest _) (lambda () (interactive) (setq called t)))))
       (ws-window-resizer))
     (should called)
     (should (= (window-total-width) (1+ width))))))

(ert-deftest ws-test-resize-uses-numeric-prefix-for-each-step ()
  (ws-test--with-window
   (select-window (split-window-right))
   (let* ((width (window-total-width))
          (max-gain (max 0 (- (frame-width) width window-min-width)))
          (orig-enlarge (symbol-function 'enlarge-window-horizontally))
          (keys '([?l] [?b] [f5]))
          (current-prefix-arg 3)
          steps)
     (cl-letf (((symbol-function 'read-key-sequence-vector)
                (lambda (&rest _) (pop keys)))
               ((symbol-function 'enlarge-window-horizontally)
                (lambda (delta)
                  (push delta steps)
                  (funcall orig-enlarge delta))))
       (call-interactively #'ws-window-resizer))
     (should (equal (nreverse steps) '(3 3)))
     (should (= (window-total-width) (+ width (min 6 max-gain)))))))

(ert-deftest ws-test-invalid-resize-steps-reject-before-reading-a-key ()
  (ws-test--with-window
   (cl-letf (((symbol-function 'read-key-sequence-vector)
              (lambda (&rest _) (ert-fail "Read a key with an invalid step"))))
     (dolist (step '(0 -2 2.5 "2"))
       (should-error (other-window-or-split-resize step) :type 'user-error)))))

(ert-deftest ws-test-resize-dispatches-complete-multikey-bindings ()
  (ws-test--with-window
   (select-window (split-window-right))
   (let ((width (window-total-width))
         (keys '([?h ?x] [f5]))
         dispatched)
     (cl-letf (((symbol-function 'read-key-sequence-vector)
                (lambda (&rest _) (pop keys)))
               ((symbol-function 'key-binding)
                (lambda (sequence &rest _)
                  (lambda () (interactive) (setq dispatched sequence)))))
       (ws-window-resizer))
     (should (equal dispatched [?h ?x]))
     (should (= (window-total-width) width)))))

(ert-deftest ws-test-resize-exit-can-execute-keyboard-macros ()
  (ws-test--with-window
   (with-temp-buffer
     (switch-to-buffer (current-buffer))
     (let ((map (make-sparse-keymap)))
       (define-key map [f5] "z")
       (use-local-map map))
     (cl-letf (((symbol-function 'read-key-sequence-vector)
                (lambda (&rest _) [f5])))
       (ws-window-resizer))
     (should (equal (buffer-string) "z")))))

;;; other-window-or-split-tests.el ends here
