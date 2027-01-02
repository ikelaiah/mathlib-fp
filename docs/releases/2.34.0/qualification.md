# Qualification for 2.34.0

The [hosted whole-batch measurements](https://github.com/ikelaiah/mathlib-fp/actions/runs/53239129431)
exercise the public API on Linux x86-64 and Win64. The [study](../../../benchmarks/worker-batches-2.34.md)
includes setup, shutdown and all baseline choices. The
[team fault checks](../../../tools/check_team_mutations.py) test lost
rows, stale rounding, failure order, cancelled publication and stale
busy state. A separate injected startup failure checks cleanup.

See [numerical evidence](numerical-evidence-provenance.md), the
[gain workflow](workflow-qualification.md) and the
[release checklist](../../../tasks/todo-2.34.md).

## Archive verification

Candidate `4c4d73e` passed [CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/53242224267),
[SIMD checks](https://github.com/ikelaiah/mathlib-fp/actions/runs/53242224280) and
[clean archive qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/53242218475).
The [artifact audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/53245107937) matched the source and
offline manual checksums on both platforms. All 886 manual files matched
after normalizing line endings.

Linux passed 228 checks and Win64 passed 229 including Lazarus. Each
archive passed 1,251 tests per profile, including separate SSE2 and AVX2
builds, clean heap traces, 69 examples and 51 output contracts.
Both passed the seven worker evidence tests and the partial startup
check. All five deliberately introduced team faults were detected.
A [clean Win64 package consumer](https://github.com/ikelaiah/mathlib-fp/actions/runs/53242234428)
rebuilt the Lazarus 4.8 package with AVX2 enabled and verified Example 68.
[PR #113](https://github.com/ikelaiah/mathlib-fp/pull/113) records the checks and digests for the final
release commit.
