# 2.23.0 qualification

## Candidate results

[PR #94](https://github.com/ikelaiah/mathlib-fp/pull/94) passed
[CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/52602618037),
[masked filtering](https://github.com/ikelaiah/mathlib-fp/actions/runs/52602618038),
[smoothing](https://github.com/ikelaiah/mathlib-fp/actions/runs/52602618105)
and [clean-archive qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/52602551160)
at [e7617a4](https://github.com/ikelaiah/mathlib-fp/commit/e7617a45747d63e09242a73d1519c77aa515606d).
The digests below identify that candidate. Publication metadata changes
the archive contents. The release workflow repeats qualification on the tag.

| Platform | Checks passed | Candidate source SHA-256 |
| --- | ---: | --- |
| [Linux x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/52602551160/job/162771999872) | 188 | `e6a33674616cf2bd915ab9031f42733b013d7b1d763fbaa97dcccd444298ae40` |
| [Win64](https://github.com/ikelaiah/mathlib-fp/actions/runs/52602551160/job/162771999840) | 189 | `28c67316059a9d3ddbc7edba1db69144840fbe1017d39e245a2548b6e9c3b527` |

Both archives matched 858 files. Linux blocked new outbound connections.
Windows retained network access and built the Lazarus package. PR CI
also checked the Win32 fallback and both Windows package builds.
A [clean Lazarus 4.8 profile](https://github.com/ikelaiah/mathlib-fp/actions/runs/52602781229/job/162772697808)
built and ran [Example 59](workflow-qualification.md) through the package
link on Win64. The separate attempt to summarize prior job logs failed.
The evidence audit read the measurements from the qualification bundles.

## Artifact verification

The [read-only audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/52605800060)
verified the run, commit, SHA-256 and ZIP integrity of each bundle and
the checksum of its offline documentation. The Linux ZIP matched an
independent build. All 698 entries matched across platforms after CRLF
normalization.

| Bundle | Evidence SHA-256 | Enclosed documentation SHA-256 |
| --- | --- | --- |
| [Linux](https://github.com/ikelaiah/mathlib-fp/actions/runs/52602551160/artifacts/18179951396) | `6adebd7291de8c683bc37cf8785a90732afad873a5974666b8bb01ed0246d3e5` | `9184fbda8c209056e723b7d5e8bba7f59178dd9e976f98cf115346289f1d0f1d` |
| [Windows](https://github.com/ikelaiah/mathlib-fp/actions/runs/52602551160/artifacts/18180418194) | `0614d22f89832071954b324d8c652bf61b1e591b97ea38ee62c9d846bfd21116` | `6262f2cd34061336a2cbbfa1fbdf14e0fe17708ff0c1b68bb4a7b47556aabb21` |

All 1,154 tests passed per normal, optimized, checked-heap and SSE2
profile on both platforms. Heap traces showed zero leaks. All 60 examples
and 41 output contracts passed. The [decimal reference](numerical-evidence-provenance.md)
covered 22,662 outputs. A passing control preceded detection of all eight
targeted resampling faults. The existing 17 smoothing and 13 masked-filter
faults were detected as well.

## Performance review

Both hosts passed all 34 [performance rows](performance-evidence.json)
and the integrated SIMD comparison without timing advisories. In the
[longer paired run](../../../benchmarks/resampling-2.23.md#fft-advisory)
the Windows FFT ratio averaged 1.43, below the 2.0 advisory threshold.
Timing measurements apply to the tested hosts and inputs.
