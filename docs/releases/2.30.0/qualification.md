# Qualification for the 2.30.0 candidate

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

The [release checklist](../../../tasks/todo-2.30.md) tracks hosted
qualification. [Vector measurements](../../../benchmarks/vector-2.30.md)
are separate from the [release performance contract](performance-evidence.json).
