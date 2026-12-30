# 2.25.0 qualification

## Release candidate

[PR #96](https://github.com/ikelaiah/mathlib-fp/pull/96) passed
[Linux and Windows CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/52730163241),
[masked filtering](https://github.com/ikelaiah/mathlib-fp/actions/runs/52730163155),
[smoothing](https://github.com/ikelaiah/mathlib-fp/actions/runs/52730163265)
and [release qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/52730086144)
at [56ea717](https://github.com/ikelaiah/mathlib-fp/commit/56ea717479bd7c0eca5a47368a9b7a34daa4efb9).
The checksums below identify this candidate. Final metadata changes the
archives. Follow the [release checklist](../../../tasks/todo-2.25.md)
to qualify the final branch and tag independently.

| Clean archive | Checks passed | Candidate source SHA-256 |
| --- | ---: | --- |
| [Linux x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/52730086144/job/163197203129) | 197/197 | §ccde1c7c6afc72052a84cb258231cf3930a12b026cfabf78a1ccb75beee95733§ |
| [Win64](https://github.com/ikelaiah/mathlib-fp/actions/runs/52730086144/job/163197203216) | 198/198 | §75f570d9895fe3bf085507fe4caba5d9156bddd794095ba2821e4ca8c1017587§ |

Both 900-file source archives matched independent builds. Linux ran
offline. Windows also built the Lazarus package. PR CI checked Win64
SSE2 dispatch, Win32 portable fallback and both Windows package builds.

Each target passed 1,172 tests in each of four Free Pascal 3.2.2 profiles
(normal, optimized, checked heap and dense SSE2), with zero unfreed
blocks. Both ran 62 examples and verified 43 output contracts.

## FIR accuracy and regression checks

The [independent Fourier sums](../../../benchmarks/fir-2.25.md) covered
16 designs and 1,020 frequency samples. The largest absolute coefficient
error was 1.11e−16 on both hosts. Maximum complex response errors were
2.547e−13 on Linux and 3.696e−13 on Win64, below the
[1e−11 limit](numerical-evidence-provenance.md). Both hosts detected
all eight FIR faults. The separate [development run](https://github.com/ikelaiah/mathlib-fp/actions/runs/52726672934)
also covered Win32.

[Example 61](workflow-qualification.md) measured a gain of 0.99989675
at 2,400 Hz and 0.00002029 at 9,600 Hz with 32 samples of delay.
All 545 streaming outputs, including the 64-sample tail, matched batch
convolution within 1e−12.

Both hosts passed all 34 [performance rows](performance-evidence.json).
The automatic-to-portable dense multiplication time ratios were 1.00
on Linux and 0.84 on Win64, below the 1.50 advisory threshold.
Each host retained all 210 SIMD samples with no slowdown warnings.

## Artifact verification

The [artifact audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/52733357590)
verified the commit, bundle checksums and ZIP integrity. Independent builds
reproduced each offline manual using its platform's file ordering, line
endings and ZIP metadata. All 734 paths and their contents matched across
platforms after normalizing line endings.

| Evidence bundle | Evidence SHA-256 | Enclosed documentation SHA-256 |
| --- | --- | --- |
| [Linux x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/52730086144/artifacts/18231749828) | §73c15213b1f2d33053347c85a8b0b234eff4b2529867ce60069b95c392c4dd55§ | §09797858e7e460d0a4a5de2f3bafbca4716f25b4440e8bd9fac90cf4c85c4177§ |
| [Win64](https://github.com/ikelaiah/mathlib-fp/actions/runs/52730086144/artifacts/18233770704) | §014b28b9709bb3eb66e0489711766a581f6da55f13901bfcf3c9defff1c4faff§ | §a1a04888941fb3df55b44177c126f18c904a450fee28e10a3358bdea31e5d5c6§ |
