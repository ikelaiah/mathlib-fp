# Qualification for mathlib-fp 2.33.0

The [API snapshot](../../reference/api/public-api-2.33.0.json) preserves
all 3,508 declarations in 57 units, including their classifications.
The default remains portable. The [build option](../../guides/domains/portable-performance.md#opt-in-avx2-double-multiplication)
adds no runtime dependency.

## Release checks

The [Linux run](https://github.com/ikelaiah/mathlib-fp/actions/runs/53201884326)
and [Windows job](https://github.com/ikelaiah/mathlib-fp/actions/runs/53201571989/job/164749685918)
passed the native and forced SSE2 checks and detected six injected
AVX2 faults each. The [public study](../../../benchmarks/avx2-integrated-2.33.md)
covers three process pairs on each host, the initial local timing
variation and the separate CPU emulation run.

See [numerical evidence](numerical-evidence-provenance.md), the
[matrix workflow](workflow-qualification.md) and the
[release checklist](../../../tasks/todo-2.33.md).

## Archive verification

Candidate `fa71532` passed [CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/53202280075),
[SIMD checks](https://github.com/ikelaiah/mathlib-fp/actions/runs/53202280151) and
[clean archive qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/53202273481).
The [artifact audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/53205781168) matched the source and
offline manual checksums on both platforms. All 870 manual files matched
after normalizing line endings.

Linux passed 224 checks and Win64 passed 225 including Lazarus. Each
archive passed 1,245 tests per profile, including separate SSE2 and AVX2
builds, clean heap traces, 68 examples and 50 output contracts.
A [clean Win64 package consumer](https://github.com/ikelaiah/mathlib-fp/actions/runs/53202579851)
rebuilt the Lazarus 4.8 package with AVX2 enabled and verified Example 52.
[PR #111](https://github.com/ikelaiah/mathlib-fp/pull/111) records the checks and digests for the final
release commit.
