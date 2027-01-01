# Qualification for mathlib-fp 2.30.0

The [API snapshot](../../reference/api/public-api-2.30.0.json) contains
3,488 declarations. Comparing unit, owner, kind, name and signature with
2.29.0 preserves all 3,486 existing declarations. The only additions are
`GammaLogSurvival` and `ChiSquaredLogSurvival` on `TProbabilityKit`.

On Linux x86-64, 1,225 tests passed in each of normal, checked, optimized
and heap-traced FPC 3.2.2 builds with zero unfreed blocks. The
[numerical mutation tests](numerical-evidence.json) detected a missing
fraction term and an ignored rate. The [workflow](workflow-qualification.md)
uses existing contingency-table fields.

## Independent checks

The [reference commands](numerical-evidence-provenance.md) compare
916 log values per checked or optimized build. All 80 ordinary zeros
had finite log results on each target. The table shows maxima across
both builds. The [Windows run](https://github.com/ikelaiah/mathlib-fp/actions/runs/53087509716)
also passed 91 probability and 26 applied numerics tests per profile.

| FPC 3.2.2 | Absolute log error | Difference from ln of a normal ordinary tail |
| --- | ---: | ---: |
| Linux x86-64 | 1.14 × 10⁻¹³ | 1.14 × 10⁻¹³ |
| Win64 | 5.68 × 10⁻¹³ | 3.33 × 10⁻¹³ |
| Win32 | 1.14 × 10⁻¹³ | 1.14 × 10⁻¹³ |

The separate Linux ordinary grid passed 864 checks per profile with
maximum relative error 7.31 × 10⁻¹⁴ on normal values. All 74 subnormal
or zero results met their one-spacing and positivity requirements.

## Clean source archives

The [candidate run](https://github.com/ikelaiah/mathlib-fp/actions/runs/53088391965)
for `638bcce` passed 209 Linux and 210 Windows checks. The
[artifact audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/53090744646)
verified the source and documentation checksums, 1,225 tests per profile,
clean heaps, 66 examples, 48 output contracts and 41 detected numerical
faults. The local offline preview covered 9,315 pages across 44 versions.

Both platforms recorded 34 performance rows. The Win64 65,536-point FFT
took 6.4 ms per call against 3.0 ms in the five-call measurement. This
exceeded the advisory threshold of twice the baseline. In the
[follow-up](https://github.com/ikelaiah/mathlib-fp/actions/runs/53090861616),
two of five short repeats recorded a zero-duration baseline. For three
250-call batches the baseline was 2.000 ms per call and Transform took
2.500–2.564 ms, or 1.25–1.282 times the baseline. The longer batches
did not reproduce the threshold crossing. Short batches on this timer
cannot reliably distinguish changes of this size.

[PR #104](https://github.com/ikelaiah/mathlib-fp/pull/104) records the
release-branch checks and digests. Verify packages built from the merged
commit separately using the [release checklist](../../../tasks/todo-2.30.md).

[Vector measurements](../../../benchmarks/vector-2.30.md)
are separate from the [release performance contract](performance-evidence.json).
