# Stage 1 audit

Full review covers other-window-or-split.el and all 27 ERT cases in test/other-window-or-split-tests.el. Ten make test runs passed with no observed flakes. The baseline includes compilation. No test qualifies for removal.

## Duplicated logic for independent review

### S1 at other-window-or-split.el lines 48-57

Both threshold options repeat the same restricted-sexp widget and positive integer predicate. A shared widget type could keep their validation aligned. Preserve both option names and their separate defaults.

### S2 at other-window-or-split.el lines 81,98,112-116,178-190

When the preferred direction fits, DWIM computes its capacity twice before calling the explicit split helper. Tracing one default split in Emacs 27.1 counted three capacity, four minima and five divider calls. Reuse the first capacity in DWIM only if the direction stays the same. Keep independent checks for explicit callers. The benchmark shows no qualifying speedup.

### S3 at other-window-or-split.el lines 193-196,206,230

Backward navigation validates count before negation and the forward command validates the resulting integer again. A shared internal navigation function accepting validated integers could avoid this repetition. Preserve user-error for invalid inputs before arithmetic and keep both interactive entry points.

## Retention checks

The paired threshold tests exercise different axes and opposite sides of the shape boundary. The ignored-parameters test uses native other-window as an independent oracle and checks selection and layout. The rollback test requires a second split attempt and restoration after failure. No assertion-free or tautological test surfaced.

The directional commands provide interactive input and select the axis. The legacy numeric alias exposes the minimum-of-two helper. The README promises ws- compatibility and tests exercise old names. The prefix comment explains exit command behavior. No redundant wrapper, dead compatibility path, code-restating comment, fixed sleep or confirmed bug surfaced.
