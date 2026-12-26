# Stage 2 independent review

Reviewed `2c40f52c572a392bf33f0c6403bb2b59f3e6bc51`. All three proposed changes are disproved as cleanup candidates. Zero survived and zero required a veto. Keep the implementation and all 27 ERT cases.

Line references below refer to `other-window-or-split.el` and `test/other-window-or-split-tests.el`. This review used source inspection and recalculation of the recorded timings. Emacs was unavailable locally. The 270 passing test results in baseline.json are Stage 1 evidence.

## S1 Threshold widgets (disproved)

Source lines 46-58, 180-186. Test lines 69-87, 248-267.

The two Custom entries expose independent settings with different units and defaults (90 columns and 50 lines). Both predicates agree. ERT checks both widgets, reload through the legacy variable aliases and the two sides of the shape boundary. Lisp assignments can bypass Customize, so DWIM also needs its runtime check. Sharing three lines of metadata fixes no observed defect.

## S2 Capacity reuse (disproved)

Source lines 71-116, 142-151, 178-191. Test lines 89-120, 128-185.

Only a successful first choice repeats the same axis in DWIM. A fixed dimension can force a different axis at line 180. Both explicit commands also reach --split-into directly, so its capacity guard protects callers that bypass DWIM. Tests cover fallback, impossible layouts, minimum sizes, dividers, invalid counts and rollback. Recomputing the ten paired A/B ratios from 10wh.md gives a geometric mean of 0.993611x, a one-sided 95% lower bound of 0.980913x and a best pair of 1.024751x. None reaches 1.5x.

## S3 Backward navigation (disproved)

Source lines 193-230, 271-280. Test lines 29-67, 229-246.

Both commands already share --navigation-count. Backward navigation defaults nil to one and rejects invalid values before negation. Forward navigation also accepts direct calls and must validate them. Delegation repeats an integer check but preserves dispatch through the public forward command, including any user advice. A private bypass could change that dispatch. Tests cover both legacy commands, signed prefixes, zero, invalid inputs and delivery of -2 to an override. No bug or qualifying speedup was shown.

## Compatibility and timing

The README binds legacy commands directly. Keep the feature and group, seven commands and their signatures, three options and defaults, version variable, eight function aliases and three variable aliases in api-surface.before.txt. Even --at-least-two is exposed as ws-enstandard-split-num.

No timeout or cancellation victim sleeps occur in the package or tests. Resize waits for input and the tests supply key sequences. No sleep or test removal is warranted.

The separate CI suggestion in ci-wins.md depends on overlapping PR runs. Seven matrix entries times the local median estimates aggregate work only if every test step is avoided. It establishes no deterministic saving. The two action tags match actions.lock. Leave the workflow and lock unchanged.
