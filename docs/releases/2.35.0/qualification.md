# Qualification for 2.35.0

The [prototype](https://github.com/ikelaiah/mathlib-fp/actions/runs/53252709552)
and [integrated study](https://github.com/ikelaiah/mathlib-fp/actions/runs/53253053412)
met the predeclared criteria for both methods on Linux x86-64 and Win64.
[Measurements](../../../benchmarks/repeated-solves-2.35.md) include
factorization, solve time, complete batches, heap usage, rectangular
products and sensitivity to nearly dependent equations.

The [numerical evidence](numerical-evidence-provenance.md) and
[three-load workflow](workflow-qualification.md) describe the reference
checks. See the [release checklist](../../../tasks/todo-2.35.md).

## Archive verification

Candidate `ffabf4d` passed [CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/53291437436)
and [clean archive qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/53291433606).
The [artifact audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/53294689011) matched the source and
offline manual checksums on both platforms. All 901 manual files matched
after normalizing line endings.

Linux passed 231 checks and Win64 passed 232 including Lazarus. Each
archive passed 1,253 tests per profile, including separate SSE2 and AVX2
builds, clean heap traces, 70 examples and 52 output contracts.
Both passed the five repeated-solve evidence tests and checked solver
parity, error recovery and result ownership.

Both hosts passed the integrated SIMD timing thresholds. On Win64,
the third 64 × 64 blocked multiplication run showed a 0.946× gain
for AVX2 relative to SSE2, about 6% slower. This advisory concerns
the unchanged multiplication kernel. The repeated-solve timings above
compare LU and Cholesky substitution across library versions.

A [clean Win64 package consumer](https://github.com/ikelaiah/mathlib-fp/actions/runs/53291462109)
rebuilt the Lazarus 4.8 package and verified all three loads in Example 69.
[PR #115](https://github.com/ikelaiah/mathlib-fp/pull/115) records the checks and digests for the final
release commit.
