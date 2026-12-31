# 2.29.1 candidate qualification

Compare the public declarations against the [2.29.0 baseline](../../reference/api/public-api-2.29.0.json).
Run [the reference checks](numerical-evidence-provenance.md) in checked
and optimized builds and verify the [two-row contingency test](workflow-qualification.md).
The reference grid includes 74 results that are subnormal or zero.
The relative error column covers normal results only.

| FPC 3.2.2 target | Checks per build | Maximum relative error |
| --- | ---: | ---: |
| Linux x86-64 | 864 | 7.31 × 10⁻¹⁴ |
| Win64 | 864 | 5.67 × 10⁻¹³ |
| Win32 | 864 | 7.31 × 10⁻¹⁴ |

The [Windows reference job](https://github.com/ikelaiah/mathlib-fp/actions/runs/53050479954)
runs the same driver with Win64 and Win32 compilers. See the
[candidate pull request](https://github.com/ikelaiah/mathlib-fp/pulls?q=is%3Apr+head%3Arelease%2F2.29.1)
for target-specific results and the verified archive digests.

## Clean archives

Run the [release procedure](../../../RELEASING.md) from extracted
Linux and Windows archives. Check 1,221 tests per profile, clean heap
reports, 66 examples, 47 example output contracts, the numerical fault
checks and the [performance contract](performance-evidence.json).
Check [Example 7](../../../examples/07_probability.pas) for a positive
p-value near 1.93 × 10⁻²². Verify archive and offline manual checksums
and retain both qualification bundles with the exact candidate commit.
The [hosted runs](https://github.com/ikelaiah/mathlib-fp/actions/workflows/release-qualification.yml)
record the outcomes for each commit.
