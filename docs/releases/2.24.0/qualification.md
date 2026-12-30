# 2.24.0 qualification

## Release candidate

[PR #95](https://github.com/ikelaiah/mathlib-fp/pull/95) passed [CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/52669118839),
[truncated PCA](https://github.com/ikelaiah/mathlib-fp/actions/runs/52669118849),
[masked filtering](https://github.com/ikelaiah/mathlib-fp/actions/runs/52669118836),
[smoothing](https://github.com/ikelaiah/mathlib-fp/actions/runs/52669118796) and
[clean-archive qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/52669063166) at
[5063090](https://github.com/ikelaiah/mathlib-fp/commit/506309086e70f4e22a0344077451afb85c1e81ff).
The checksums below identify that candidate. Final metadata changes
the archives. Repeat qualification on the release branch and tag
as described in the [checklist](../../../tasks/todo-2.24.md).

| Platform | Gates passed | Candidate source SHA-256 |
| --- | ---: | --- |
| [Linux x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/52669063166/job/162995701440) | 193 | `88201203bac01005b728e635c4e17d340dfaffd89ef3d569c6fedc1fb2b6a1e0` |
| [Win64](https://github.com/ikelaiah/mathlib-fp/actions/runs/52669063166/job/162995701379) | 194 | `a0044255c9ae49be683c061faa2494dbdf4ede728a92f2a11294c07dc9149190` |

Both source archives matched independent builds of the same 882 files.
Linux blocked new outbound connections. Windows built the Lazarus package.
PR CI checked Win64 SSE2 dispatch, Win32 portable fallback and both
Windows package builds. A [clean Lazarus 4.8 profile](https://github.com/ikelaiah/mathlib-fp/actions/runs/52674959407/job/163014934485)
built Example 60 through a package link on Win64. Separate writer and
reader processes reproduced all 3,233 outputs from a 586-byte checkpoint.
The first harness treated the control's one-line output as a string and
checked its final character. Capturing an array fixed the check without
changing the example or library.

## Artifact verification

The [artifact audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/52671105164) checked the commit,
run, SHA-256 digests and ZIP integrity. Independent builds reproduced
both offline ZIPs using each platform's line endings, file ordering and
ZIP metadata. All 717 paths and their contents matched across platforms
after normalizing line endings.

| Evidence bundle | Evidence SHA-256 | Enclosed documentation SHA-256 |
| --- | --- | --- |
| [Linux x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/52669063166/artifacts/18207945968) | `51e1a5fe809b8775d9d449b8a71562a6dd888efd5756deb0734bcb5ffd3273d8` | `11e591aff3acd15f0095021dcd60436e1e8e62d86636f48b6ba585571ecab1ae` |
| [Win64](https://github.com/ikelaiah/mathlib-fp/actions/runs/52669063166/artifacts/18206693346) | `b7cf0c14cc79d358b11d23c6a8ce258fd2dc31484f35ff1ea1dcbab758c356b4` | `9c2ba310643438d094d7ffabd28711d1e1e6fe0752a828320f1bfb76382eb285` |

## Checkpoint and regression results

Each host passed 1,163 tests per profile with FPC 3.2.2 in normal,
optimized, checked-heap and dense SSE2 builds. Heap traces showed zero
unfreed blocks. All 61 examples and 42 output contracts passed, including
[Example 60](workflow-qualification.md) in separate processes.

Optimized and checked probes each reproduced 12 control recordings
exactly, exercised 360 splits and rejected 649 malformed inputs. The
older reader preserved kinds 1–6 and rejected kinds 7 and 8. Both clean
mutation controls passed and the tests detected all 11 targeted faults.
See the [numerical evidence](numerical-evidence-provenance.md) for
the cross-target tolerance and [engineering run](https://github.com/ikelaiah/mathlib-fp/actions/runs/52659974905)
for the separate Win32 replay tests.

All 34 [performance rows](performance-evidence.json) passed on both
hosts. The automatic-to-portable dense multiplication ratios were
1.07 on Linux and 0.76 on Win64, below the unchanged 1.50 advisory.
The [timing review](../../../benchmarks/checkpoints-2.24.md#candidate-timing-review)
records the measurements and earlier variation.
