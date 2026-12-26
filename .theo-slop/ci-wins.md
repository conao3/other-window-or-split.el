# CI execution time

## One conditional saving

The only workflow, .github/workflows/ci.yml, starts seven independent jobs per push or pull request. A newer commit to the same PR can supersede seven running jobs. Group runs by workflow and PR number with cancellation enabled for PRs only. Give other events unique run IDs. Keep the push and merge-result checks separate because their commits can differ.

If cancellation prevents all seven test steps, the local estimate is 7 x 0.1441502575 = 1.0090518025 aggregate runner seconds per superseded matrix for compilation and ERT alone. This uses the VM median from baseline.json as a proxy for each version. It excludes queues, provisioning, checkout, Keg, lint and cancellation overhead. Actual hosted savings depend on remaining work. Completed jobs save zero seconds.

## Other checks

No explicit timeout is set. A timeout bounds hangs but saves zero seconds on successful runs within the limit. There is no project Nix or Cargo build, serialized jobs flag or source build of CI tools. Keg is shallow-cloned per job. The package requires only Emacs. No measured dependency cache benefit is available. The check target runs lint then test, with one explicit byte compilation per version.

Both uses entries are release tags matching actions.lock (actions/checkout@v7.0.1 and purcell/setup-emacs@v8.0). Workflow and lock changes are unnecessary for this documentation-only recommendation.
