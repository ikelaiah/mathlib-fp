# 2.27.0 candidate qualification

Hosted archive qualification is pending for `release/2.27.0`. Record
the exact commit and workflow results in the draft pull request.
Version 2.26.0 remains the published stable release.

The [engineering results](../../../benchmarks/array-reductions-2.27.md#phase-3-engineering-evidence)
cover Linux x86-64, Win64 and Win32, reference comparisons, public
allocation and timing checks, 12 targeted faults and clean Lazarus
consumers. Repeated API generation produced identical snapshots with
57 units and 3,479 declarations.

## Archive acceptance checks

- Verify clean Linux and Windows source archives, SHA-256 sidecars,
  tracked file counts and both enclosed offline manuals.
- Require 1,197 tests per suite, zero unfreed heap blocks, 64 runnable
  examples and 45 output contracts including [trial centering](workflow-qualification.md).
- Check the control and all 12 reduction faults, the eight existing
  array faults and the [numerical evidence](numerical-evidence-provenance.md).
  Inspect the [performance contract](performance-evidence.json) and
  review timing changes separately from correctness failures.
- Check the Windows package builds and fallback coverage. Follow the
  [checklist](../../../tasks/todo-2.27.md) for the final branch, merged
  commit and tag.
