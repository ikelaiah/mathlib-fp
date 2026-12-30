# 2.24.0 candidate qualification

The [engineering run](https://github.com/ikelaiah/mathlib-fp/actions/runs/52659974905)
and its [artifact audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/52661581856)
covered Linux x86-64, Win64 and Win32 with FPC 3.2.2. Each ran 1,163
tests. Linux and Win64 ran 61 examples and 42 output contracts. Win32
also ran [Example 60](workflow-qualification.md) across processes.

For the candidate and again for the tag, use the
[release checklist](../../../tasks/todo-2.24.md). Match each source
receipt to the commit and archive checksum. Check clean extraction,
Linux network isolation, Windows package builds, Win32 fallback,
test profiles, heap reports and example contracts. Compare both enclosed
offline manuals against an independent documentation build.

Review the [numerical evidence](numerical-evidence-provenance.md) and
[performance contract](performance-evidence.json). Recheck the 1.50
automatic-to-portable dense multiplication advisory on each runner.
[Earlier measurements](../../../benchmarks/checkpoints-2.24.md#regression-checks)
varied with the host and sampling interval.
