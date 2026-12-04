EMACS ?= emacs

.PHONY: build lint test check clean

build:
	$(EMACS) -Q --batch --eval '(setq byte-compile-error-on-warn t)' \
		-f batch-byte-compile other-window-or-split.el

lint:
	EMACS="$(EMACS)" keg lint

test: build
	$(EMACS) -Q --batch --eval '(set-frame-size nil 80 24)' \
		-L . -l test/other-window-or-split-tests.el \
		-f ert-run-tests-batch-and-exit

check: lint
	$(MAKE) test

clean:
	EMACS="$(EMACS)" keg clean
