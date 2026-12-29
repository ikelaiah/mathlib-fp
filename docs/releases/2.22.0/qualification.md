# 2.22.0 qualification

## Candidate results

[PR #93](https://github.com/ikelaiah/mathlib-fp/pull/93) passed
[Linux and Windows CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/52454668131),
[smoothing validation](https://github.com/ikelaiah/mathlib-fp/actions/runs/52454668088),
[masked-filter validation](https://github.com/ikelaiah/mathlib-fp/actions/runs/52454668120)
and [release qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/52454669949)
at [907e0e9](https://github.com/ikelaiah/mathlib-fp/commit/907e0e97ff4a698f20d33136340693fc0f16c8fd).
These results apply to the candidate. Repeat qualification on the published tag.

| Target | Checks passed | Candidate source SHA-256 |
| --- | ---: | --- |
| [Linux x86-64, tar.gz](https://github.com/ikelaiah/mathlib-fp/actions/runs/52454669949/job/162268939974) | 183 | `56fde2f769c42749ea8ddbb42fe29cb5dae7c53f0a5aec4af432d31c88ebd5fb` |
| [Win64, ZIP](https://github.com/ikelaiah/mathlib-fp/actions/runs/52454669949/job/162268940082) | 184 | `14c8a9056ff52b551c48bf32b0482a2aefb4b945f861e58875dcf039744cee92` |

Both jobs verified their source checksums and matched 832 extracted files.
Linux blocked new outbound connections during qualification. Windows kept
network access and built the Lazarus 4.8 package. PR CI also verified the
Win32 fallback and built both Windows packages. A
[clean Win64 profile](https://github.com/ikelaiah/mathlib-fp/actions/runs/52459512311/job/162284737141)
registered the candidate package with Lazarus 4.8. A consumer outside
the checkout built Example 58 through that package link and printed
`historical trajectory: success`.

## Artifact verification

A [separate read-only job](https://github.com/ikelaiah/mathlib-fp/actions/runs/52459512311/job/162284737619)
downloaded both original bundles, verified their run and commit identities,
and matched their SHA-256 digests against the pinned values and GitHub
metadata. It checked every ZIP entry and each enclosed documentation ZIP
against its checksum file. All 679 paths and contents matched across the
two documentation archives after normalizing CRLF to LF.

| Platform | Evidence bundle SHA-256 | Enclosed offline documentation SHA-256 |
| --- | --- | --- |
| [Linux](https://github.com/ikelaiah/mathlib-fp/actions/runs/52454669949/artifacts/18116534488) | `f197158e93c8abf273af9c0a2f2a790de007709807804792d49363500d019d72` | `08166b86ac823d2e28471e3ec8a69a03cd707873c6a6db313eefdf1fcd698c4d` |
| [Windows](https://github.com/ikelaiah/mathlib-fp/actions/runs/52454669949/artifacts/18118085636) | `1d83ff4c3bb9e3d2e90998ea5ac3bf5f6c11cdad44cc2f84c93558de40010768` | `09d308006c7cf33b5ea242e18811bd81c6d4cc3c23cf79d2e46e897fc8e1076d` |

All 1,142 tests passed in each normal, optimized, heap-traced and SSE2
run on both platforms. Heap traces reported zero unfreed blocks. Both
hosts passed the independent trajectory reference, fixture and mutation
checks. The focused suites detected all 17 smoothing faults and 13 masked
filter faults. Both [Example 58](workflow-qualification.md) and the 40
example output contracts passed.

## Windows FFT timing review

All 34 performance rows passed the mandatory checksum, allocation and
storage limits on each target. The integrated SSE2 thresholds passed on
both hosts. Linux had no timing advisories. Windows flagged one comparison
for the 65,536-point FFT. Across five warm iterations the copy and in-place
baseline measured 0 ms and the allocating transform measured 16 ms
(3.2 ms per iteration). A zero baseline makes the ratio undefined.

[BenchmarkDSPLarge](../../../benchmarks/PerformanceBenchmarks.pas) uses
whole-millisecond `GetTickCount64` readings. The [2.21.0 tagged run](../2.21.0/qualification.md#published-release)
recorded the same pair of values. The FFT implementation, this benchmark
and the [comparison logic](../../../tools/check_performance_evidence.py)
are unchanged from that tag. This sample cannot establish a regression
or a speedup. Keep the [advisory threshold](performance-evidence.json)
unchanged and review the comparison again on the tag.

## Compatibility review

The [candidate snapshot](../../reference/api/public-api-2.22.0.json)
contains 3,418 declaration identities in 56 units. The [2.21.0 baseline](../../reference/api/public-api-2.21.0.json)
contributes 3,412 unchanged identities and classifications, including 131
compatibility entries. The six additions belong to `TimeSeriesLib.StateSpace`.

## Local Linux checks

On Linux x86-64 with FPC 3.2.2, all 1,142 tests passed in normal,
optimized, checked-heap and SSE2 builds. The checked run reported zero
unfreed blocks. The simulated fallback passed all nine parallel multiply
tests. All 59 examples ran, 40 output contracts passed and 27 documentation
fragments compiled and ran. All 165 Python tests passed.

The [independent fixture](numerical-evidence-provenance.md) matched exact
joint conditioning. The focused tests detected all 17 smoothing faults and
all 13 masked-filter faults. The two catalogue mutations also failed as
expected. In all ten measured cases the local run matched the
[Win64 engineering report](../../../benchmarks/kalman-smoothing-win64-2.22.json)
on sampled moments and peak and retained bytes. Allocation counts varied.
The performance contract passed 34 rows and three comparisons. Both the
spectral and wavelet/DCT runners completed with the shared counter.
