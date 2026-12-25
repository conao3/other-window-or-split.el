;;; other-window-or-split.el --- Switch windows or split -*- lexical-binding: t; -*-

;; Copyright (C) 2017 Conao

;; Author: Conao
;; Version: 3.1
;; Keywords: convenience, frames
;; Package-Requires: ((emacs "26.1"))
;; URL: https://github.com/conao3/other-window-or-split.el

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <http://www.gnu.org/licenses/>.

;;; Commentary:

;; Bind `other-window-or-split' to switch windows, creating a split
;; when needed.  Use `other-window-or-split-previous' to go backwards.

;;; Code:

(require 'cl-lib)

(defgroup other-window-or-split nil
  "Switch windows, splitting the selected window as needed."
  :group 'windows)

(dolist (alias
         '((ws-split-window-or-split-version . other-window-or-split-version)
           (ws-split-window-width-with-em . other-window-or-split-width-threshold)
           (ws-split-window-hight-with-em . other-window-or-split-height-threshold)))
  (defvaralias (car alias) (cdr alias)))

(defvar other-window-or-split-version 3.1
  "Version of other-window-or-split.")

(defcustom other-window-or-split-width-threshold 90
  "Target body width in columns for each side-by-side window."
  :type '(restricted-sexp :tag "Positive integer"
                          :match-alternatives
                          ((lambda (value) (and (integerp value) (> value 0)))))
  :group 'other-window-or-split)

(defcustom other-window-or-split-height-threshold 50
  "Target body height in lines for each stacked window."
  :type '(restricted-sexp :tag "Positive integer"
                          :match-alternatives
                          ((lambda (value) (and (integerp value) (> value 0)))))
  :group 'other-window-or-split)

(defcustom other-window-or-split-preferred-direction 'auto
  "Preferred direction for automatic splits.
Use `auto' to match the window's shape, `horizontal' for
side-by-side windows, or `vertical' for stacked windows.
If fewer than two windows fit in the preferred direction, try the
other direction."
  :type '(choice (const :tag "Match the window shape" auto)
                 (const :tag "Side by side" horizontal)
                 (const :tag "Stacked" vertical))
  :group 'other-window-or-split)

(defun other-window-or-split--capacity (horizontal)
  "Return how many windows can fit along dimension HORIZONTAL."
  (let* ((minibuffer (minibuffer-window))
         (size (if horizontal
                   (min (window-pixel-width) (frame-inner-width))
                 (min (window-pixel-height)
                      (- (frame-inner-height)
                         (if (eq (window-frame minibuffer) (selected-frame))
                             (window-pixel-height minibuffer)
                           0)))))
         (minima (other-window-or-split--split-minima horizontal)))
    (if (< size (car minima))
        0
      (1+ (floor (- size (car minima)) (max (cdr minima) 1))))))

(defun other-window-or-split--extra-divider (horizontal)
  "Return the divider size added by a split along HORIZONTAL."
  (if horizontal
      (- (frame-right-divider-width) (window-right-divider-width))
    (- (frame-bottom-divider-width) (window-bottom-divider-width))))

(defun other-window-or-split--split-minima (horizontal)
  "Return the minimum sizes with and without an added divider.
The car is the minimum for the remaining window along HORIZONTAL.
The cdr is the minimum for each window that gains a divider."
  (let* ((window-resize-pixelwise t)
         (minimum (window-min-size nil horizontal nil t))
         (extra (other-window-or-split--extra-divider horizontal)))
    (cons minimum
          (if (zerop extra)
              minimum
            (max minimum (+ extra (window-min-size nil horizontal t t)))))))

(defun other-window-or-split--split-into (count horizontal)
  "Split the selected window into COUNT windows along HORIZONTAL."
  (unless (and (integerp count) (>= count 2))
    (user-error "Window count must be an integer of at least 2"))
  (let ((window (selected-window)))
    (when (or (window-minibuffer-p window)
              (window-parameter window 'window-side))
      (user-error "Select a regular window to split"))
    (when (> count (other-window-or-split--capacity horizontal))
      (user-error "Window is too small to split into %d windows" count))
    (let ((configuration (current-window-configuration))
          (minima (other-window-or-split--split-minima horizontal))
          (extra (other-window-or-split--extra-divider horizontal))
          (unit (if window-resize-pixelwise 1 (frame-char-size window horizontal)))
          (window-combination-resize nil)
          (window-resize-pixelwise t)
          (remaining count)
          completed)
      (unwind-protect
          (progn
            (while (> remaining 1)
              (let* ((size (if horizontal (window-pixel-width window)
                             (window-pixel-height window)))
                     (reserve (+ (car minima) (* (- remaining 2) (cdr minima))))
                     (balanced (* unit (round (ceiling (+ size extra) remaining)
                                              unit)))
                     (split-size (min (- size reserve) (max (cdr minima) balanced))))
                (setq window (split-window window split-size
                                           (if horizontal 'right 'below) t))
                (unless (window-live-p window)
                  (user-error "The selected window cannot be split")))
              (setq remaining (1- remaining)))
            (setq completed t)
            window)
        (unless completed
          (set-window-configuration configuration))))))

;;;###autoload
(defun other-window-or-split-vertically (num-wins)
  "Split the selected window into NUM-WINS stacked windows."
  (interactive "nNumber of windows: ")
  (other-window-or-split--split-into num-wins nil))

;;;###autoload
(defun other-window-or-split-horizontally (num-wins)
  "Split the selected window into NUM-WINS side-by-side windows."
  (interactive "nNumber of windows: ")
  (other-window-or-split--split-into num-wins t))

(defun other-window-or-split--at-least-two (split-num)
  "Return SPLIT-NUM with a minimum of two."
  (max 2 split-num))

;;;###autoload
(defun other-window-or-split-dwim ()
  "Split the selected window in the preferred direction.
By default, prefer side-by-side windows when the body is at least
twice as wide in columns as it is high in lines.  Customize
`other-window-or-split-preferred-direction' to prefer one direction
regardless of shape.  Try the other direction when fewer than two
windows fit in the preferred direction."
  (interactive)
  (when (or (window-minibuffer-p)
            (window-parameter nil 'window-side))
    (user-error "Select a regular window to split"))
  (let* ((width (window-body-width))
         (height (window-body-height))
         (horizontal
          (pcase other-window-or-split-preferred-direction
            ('auto (>= width (* height 2)))
            ('horizontal t)
            ('vertical nil)
            (_ (user-error
                "Split direction must be auto, horizontal or vertical")))))
    (when (< (other-window-or-split--capacity horizontal) 2)
      (setq horizontal (not horizontal)))
    (let* ((capacity (other-window-or-split--capacity horizontal))
           (threshold (if horizontal other-window-or-split-width-threshold
                        other-window-or-split-height-threshold)))
      (when (< capacity 2)
        (user-error "Window is too small to split"))
      (unless (and (integerp threshold) (> threshold 0))
        (user-error "The split threshold must be a positive integer"))
      (other-window-or-split--split-into
       (min capacity
            (other-window-or-split--at-least-two
             (floor (if horizontal width height) threshold)))
       horizontal))))

(defun other-window-or-split--navigation-count (count)
  "Return integer COUNT, defaulting to one."
  (cond ((null count) 1)
        ((integerp count) count)
        (t (user-error "Window navigation count must be an integer"))))

;;;###autoload
(defun other-window-or-split (&optional count)
  "Move forward by COUNT, splitting if needed.
COUNT is an integer number of windows to skip and defaults to one.
Negative counts move backward.  Respect `other-window' parameters
and skip automatic splitting while a minibuffer is active."
  (interactive "p")
  (let ((count (other-window-or-split--navigation-count count))
        (window (selected-window)))
    (unless (or (zerop count)
                (active-minibuffer-window)
                (window-minibuffer-p window)
                (window-parameter window 'window-side)
                (and (not ignore-window-parameters)
                     (functionp (window-parameter window 'other-window)))
                (cl-some (lambda (candidate)
                           (and (not (eq window candidate))
                                (not (if (fboundp 'window-no-other-p)
                                         (window-no-other-p candidate)
                                       (window-parameter candidate
                                                         'no-other-window)))))
                         (window-list nil 'nomini)))
      (other-window-or-split-dwim))
    (other-window count)))

;;;###autoload
(defun other-window-or-split-previous (&optional count)
  "Move backward by COUNT, splitting if needed.
COUNT is an integer number of windows to skip and defaults to one.
Negative counts move forward."
  (interactive "p")
  (other-window-or-split (- (other-window-or-split--navigation-count count))))

;;;###autoload
(defun other-window-or-split-balance ()
  "Balance the sizes of windows in the selected frame."
  (interactive)
  (balance-windows-area)
  (balance-windows))

;; http://d.hatena.ne.jp/mooz/20100119/p1
;; http://d.hatena.ne.jp/khiker/20100119/window_resize
;;;###autoload
(defun other-window-or-split-resize (&optional step)
  "Resize the selected window with h, l, k and j.
The f, b, n and p keys are aliases, respectively.  Each press moves
the boundary by STEP columns or lines.  STEP defaults to one and
must be a positive integer.  Interactively, use the numeric prefix
argument for STEP.  Any other key sequence exits after running its
binding, if it has one."
  (interactive "p")
  (setq step (or step 1))
  (unless (and (integerp step) (> step 0))
    (user-error "Resize step must be a positive integer"))
  (catch 'done
    (while t
      (let ((keys (read-key-sequence-vector
                   (format "size[%dx%d]" (window-width) (window-height)))))
        (pcase (and (= (length keys) 1) (aref keys 0))
          ((or ?l ?b) (enlarge-window-horizontally step))
          ((or ?h ?f) (shrink-window-horizontally step))
          ((or ?j ?p) (enlarge-window step))
          ((or ?k ?n) (shrink-window step))
          (_ (let ((command (and (> (length keys) 0) (key-binding keys))))
               (when (commandp command)
                 ;; Preserve the prefix the exit command used to receive.
                 (let ((prefix-arg current-prefix-arg)
                       (current-prefix-arg current-prefix-arg))
                   (command-execute command nil keys))))
             (message "Quit")
             (throw 'done t)))))))

(dolist (alias
         '((ws-split-window-vertically-n . other-window-or-split-vertically)
           (ws-split-window-horizontally-n . other-window-or-split-horizontally)
           (ws-enstandard-split-num . other-window-or-split--at-least-two)
           (ws-split-window-dwim . other-window-or-split-dwim)
           (ws-previous-other-window-or-split . other-window-or-split-previous)
           (ws-other-window-or-split . other-window-or-split)
           (ws-adjust-windows-size . other-window-or-split-balance)
           (ws-window-resizer . other-window-or-split-resize)))
  (defalias (car alias) (cdr alias)))

(provide 'other-window-or-split)
;;; other-window-or-split.el ends here
