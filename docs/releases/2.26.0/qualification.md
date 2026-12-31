# 2.26.0 candidate qualification

Hosted archive qualification is pending for `release/2.26.0`. Record
the exact commit and workflow results in the draft pull request.
Version 2.25.0 remains the published stable release.

The [development measurements](../../../benchmarks/arrays-2.26.md)
cover Linux x86-64, Win64 and Win32, an independent NumPy comparison,
allocation overhead and eight isolated faults. Two candidate API builds
produced identical snapshots with 57 units and 3,463 declarations.

## Archive acceptance checks

- Qualify clean Linux and Windows archives. Verify their commit,
  file count, SHA-256 sidecars and enclosed offline manuals.
- Require 1,183 passing tests, clean heap traces, 63 runnable examples
  and 44 output contracts, including [array calibration](workflow-qualification.md).
- Check the array mutation control and all eight expected failures.
  Review [numerical evidence](numerical-evidence-provenance.md) and
  inspect the [performance results against their contract](performance-evidence.json).
- Verify the Lazarus package and Windows fallback checks in CI.
  Follow the [release checklist](../../../tasks/todo-2.26.md) for
  separate verification of the final branch, merged commit and tag.
