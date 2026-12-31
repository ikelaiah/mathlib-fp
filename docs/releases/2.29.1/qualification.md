# 2.29.1 qualification

All 3,486 public declarations match the [2.29.0 baseline](../../reference/api/public-api-2.29.0.json).
Checked and optimized builds passed [the reference checks](numerical-evidence-provenance.md)
and the [two-row contingency test](workflow-qualification.md).
The reference grid includes 74 results that are subnormal or zero.
The relative error column covers normal results only.

| FPC 3.2.2 target | Checks per build | Maximum relative error |
| --- | ---: | ---: |
| Linux x86-64 | 864 | 7.31 × 10⁻¹⁴ |
| Win64 | 864 | 5.67 × 10⁻¹³ |
| Win32 | 864 | 7.31 × 10⁻¹⁴ |

The [Windows reference job](https://github.com/ikelaiah/mathlib-fp/actions/runs/53050479954)
ran the same driver with Win64 and Win32 compilers. Each build
also passed 113 probability and applied numerics tests.

## Clean archives

The [qualification run](https://github.com/ikelaiah/mathlib-fp/actions/runs/53050519310)
for `69bf598` passed 209 Linux checks and 210 Windows checks. The
[artifact audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/53052873601)
verified the source and manual checksums, 1,221 tests per profile, clean
heap reports, 66 examples, 47 output contracts and 39 numerical fault
injections. All 34 [performance rows](performance-evidence.json) passed
on both targets. [Example 7](../../../examples/07_probability.pas)
printed a p-value near 1.93 × 10⁻²² on both platforms.

[PR #103](https://github.com/ikelaiah/mathlib-fp/pull/103) records the
checks and archive digests for the release branch. Each archive identifies
its source commit. Use the [release procedure](../../../RELEASING.md)
and the [tagged runs](https://github.com/ikelaiah/mathlib-fp/actions?query=branch%3Av2.29.1)
to verify the published packages separately.
