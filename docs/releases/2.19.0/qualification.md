# 2.19.0 candidate qualification

Candidate [db77de2](https://github.com/ikelaiah/mathlib-fp/commit/db77de215e0ad1265827674a3c943b6195dcd53f)
passed [ordinary CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/50283831857),
[SIMD checks](https://github.com/ikelaiah/mathlib-fp/actions/runs/50283831787)
and [clean-archive qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/50283856562)
on 18 December 2026 (Sydney). The [checklist](../../../tasks/spec-2.19.md)
tracks promotion and publication separately.

| Target | Checks passed | Coverage |
| --- | ---: | --- |
| [Linux x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/50283856562/job/155096821323) | 169 | Verified tarball, new outbound connections blocked, no Lazarus package |
| [Windows x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/50283856562/job/155096820982) | 170 | Verified ZIP, Lazarus package, network available |
| [Local Win64](qualification-win64.json) | 170 | FPC 3.2.2, tests, examples, offline documentation, mutations, package and benchmarks |

The first checkout exposed a missing 2.18.0 documentation build and a
portability audit that rejected the checked-in SSE2 include. The corrected
workflow uses the archived tag. The audit inspects the include as part of
its owning unit and rejects additional or nested includes. Both hosted
profiles ran from fresh archives of the corrected commit. The local run
started before those tooling fixes and exercised the corrected checks
afterward. The Pascal implementation and tests were unchanged.

Each local Win64 build passed 1,116 tests in normal, optimized,
checked heap-traced and opt-in SSE2 configurations. The heap trace
reported zero unfreed blocks. The Win32 ABI probe, checked optimized
fallback suite (1,116 tests) and both Lazarus package builds passed in
a separate extracted tree. [Example 52](../../../examples/52_parallel_multiply.pas)
compiled against each package and reported bitwise agreement.

All 56 examples ran. The checks covered 37 example output contracts,
27 executable documentation fragments and 26 documentation output
contracts. The generated and extracted offline sites each passed validation
for 284 HTML pages. A separate build from the candidate and 31 archived
tags verified 5,433 HTML pages across all 32 version paths.
Migration covered 13 domains and four alias decisions.
Three workflows passed repeated execution. The standard catalogue detected
17 faults and the SIMD suite detected seven additional faults.

See the [integrated workflow](workflow-qualification.md) and
[numerical provenance](numerical-evidence-provenance.md). The candidate
adds no declarations to the [2.18.0 API](../../reference/api/public-api-2.18.0.json).
The [2.19.0 snapshot](../../reference/api/public-api-2.19.0.json) differs
only in its release field.

## Win64 timing review

All 34 standard benchmark rows passed the mandatory checksum, memory
and allocation checks. The [original results](performance-results-win64.json)
retain four advisory flags across 19 comparisons. The large FFT took
2.03 times its same-run baseline (review threshold 2.0). Three allocating
FFTs exceeded the 1.5 review threshold against historical 2.4.0 timings.

We rebuilt the default `BenchmarkRunner.lpr` from the published 2.18.0
tag and the candidate with FPC 3.2.2 and `-B -O3 -FcUTF8`. Both executables
and the original qualification executable had identical SHA-256 digests.
All six [paired runs](performance-pairs-win64.json) passed the mandatory
checks. The second pair reversed execution order. Times below are medians
of three warm batch averages in milliseconds per iteration.

| Benchmark | Original comparison | 2.18.0 | 2.19.0 | Candidate / 2.18.0 |
| --- | ---: | ---: | ---: | ---: |
| dsp-fft-large-candidate | 2.03 | 9.400000 | 9.400000 | 1.00 |
| spectral-fft-allocating-n4096 | 3.15 | 0.734270 | 1.031145 | 1.40 |
| spectral-fft-allocating-n65536 | 2.91 | 19.682980 | 17.201401 | 0.87 |
| spectral-fft-allocating-n10007 | 1.65 | 14.078081 | 14.538681 | 1.03 |

The candidate's repeated same-run FFT ratios ranged from 1.00 to 1.52.
The small online statistics row also varied across runs, with 5,000-call
batches taking 15–32 ms on 2.18.0 and 16–31 ms on 2.19.0. The median
ratio of 1.94 reflects variation in executions of identical binaries.
The historical site validator ran concurrently. No limits were relaxed.
The separate opt-in SIMD benchmark passed its integrated timing criteria.

## Reproduction

```text
python tools/qualify_release.py --release 2.19.0 --compiler fpc --lazbuild lazbuild
```

The [release workflow](../../../.github/workflows/release-qualification.yml)
checks a clean ZIP on Windows and a tarball with new outbound connections
blocked on Linux. The Linux profile skips Lazarus. Ordinary PR CI also
checks Win32 compilation, tests, dispatch fallback and package builds.
No candidate artifact is a published release download.
