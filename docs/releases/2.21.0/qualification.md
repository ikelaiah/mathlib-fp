# 2.21.0 qualification

## Published release

[PR #92](https://github.com/ikelaiah/mathlib-fp/pull/92) merged as
[ba8e04c](https://github.com/ikelaiah/mathlib-fp/commit/ba8e04c459c99631761b1c3ef8144c8d0268c35a).
[Windows and Linux CI on main](https://github.com/ikelaiah/mathlib-fp/actions/runs/51434738346)
passed before we tagged that commit and published
[v2.21.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.21.0)
on 24 December 2026 (Sydney).

[Tag qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/51436797162)
passed all [178 Linux checks](https://github.com/ikelaiah/mathlib-fp/actions/runs/51436797162/job/158943759605)
and [179 Windows checks](https://github.com/ikelaiah/mathlib-fp/actions/runs/51436797162/job/158943759959).
Each runner built its own source archive from the tag. Both evidence bundles
matched GitHub's SHA-256 digests and both enclosed offline ZIPs passed
checksum and integrity checks. On each platform, all 1,133 tests passed in
normal, optimized, checked-heap and SSE2 builds. Heap tracing found no
unfreed blocks. The masked Kalman fixtures matched independent joint
conditioning and the mutation tests detected all 13 faults.

Windows reported one FFT timing advisory. Across five warm iterations,
`GetTickCount64` recorded 0 ms for the copy and in-place baseline and
16 ms for the allocating transform. The zero baseline prevents a ratio
estimate. Both checksums matched and neither path retained heap memory.
Linux had no timing advisories. The benchmark and library sources were
unchanged from the [candidate timing review](#local-win64-timing-review).

All three published archives matched their SHA-256 files. All six downloads,
including the checksum files, matched GitHub's recorded digests.

| Published download | Verified SHA-256 |
| --- | --- |
| mathlib-fp-2.21.0.tar.gz | `0a3413516494f5d08c00b88b25c953c1b64e53f9d0fdf93dd6442895730e9bc5` |
| mathlib-fp-2.21.0.zip | `eb11c85a98fb7ac4adc2cec7cb2ec0c7b763be8a7b1aa1915c8bc00717b2e5e2` |
| mathlib-fp-docs-2.21.0.zip | `74dd0cdb30330055194184ed8d6cef55478ec75140c3f00d238e9e641960be73` |

Both source downloads and GitHub's automatic ZIP matched all 806 tagged
files after line-ending normalization. The sensor-dropout example passed
from both source downloads. From the automatic ZIP, the README matrix
example passed on Win64 and the sensor example passed with opt-in SSE2
and as a package consumer in a fresh Lazarus profile.

The [documentation workflow](https://github.com/ikelaiah/mathlib-fp/actions/runs/51436797181)
checked 6,019 HTML pages across 34 versions and deployed the
[2.21.0 site](https://ikelaiah.github.io/mathlib-fp/2.21.0/).
We verified the live release manifest, time-series guide and masked API.
The published offline ZIP passed its integrity test and contained all 34
landing pages and source references. The sensor example and
`TimeSeriesLib.StateSpace.pas` matched the tagged files.

## Release candidate

[Candidate 83a576a](https://github.com/ikelaiah/mathlib-fp/commit/83a576a55481d7a49f641078a7dcb3b214b6e3e0)
passed [Windows and Linux CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/51422778600),
[masked Kalman validation](https://github.com/ikelaiah/mathlib-fp/actions/runs/51422778946),
[truncated PCA regression checks](https://github.com/ikelaiah/mathlib-fp/actions/runs/51422779010)
and [release qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/51422773139)
on 24 December 2026 (Sydney). These results cover the candidate on
[PR #92](https://github.com/ikelaiah/mathlib-fp/pull/92). The
[checklist](../../../tasks/todo-2.21.md) tracks publication separately.

## Candidate clean archives

The [workflow](../../../.github/workflows/release-qualification.yml)
verified the source checksums and matched the 800 files in each extracted
tree to its archive. Both targets used FPC 3.2.2. Linux blocked new
outbound connections and skipped Lazarus. Windows retained network
access and built the Lazarus 4.8 package.

| Target | Passed | Candidate source archive SHA-256 |
| --- | ---: | --- |
| [Linux x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/51422773139/job/158895480932) | 178 | `93e02875b1fac03536901ee2ea2af9afd683cefeb2fff7fca4baa7ecb5a28173` |
| [Windows x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/51422773139/job/158895480556) | 179 | `c40adc36ce3ff6d81d1f38f7d40478aacc81bfe3b204a0cafd5dbf8e746cd390` |

Both downloaded evidence bundles matched the SHA-256 digests supplied
by GitHub. Each enclosed offline documentation ZIP passed its integrity
and checksum checks. All 654 paths matched between the ZIPs. Normalizing
CRLF to LF removed every content difference. Each generated and extracted
site passed checks on 296 HTML pages. A local rebuild of the candidate
and 33 historical tags also verified all 34 landing pages, source
references and the combined archive checksum.

## Coverage

- Normal, optimized, checked heap-traced and opt-in SSE2 runs each passed
  1,133 tests on both hosted targets. The checked runs reported zero
  unfreed blocks. Each platform ran all 58 examples, verified 39 output
  contracts and executed 27 Pascal documentation fragments across 13
  beginner routes.
- Both hosts passed the independent reference tests and fixture check.
  All 21 catalogue mutations were detected. The focused suites detected
  13 masked Kalman, ten truncated PCA and seven SIMD faults. Two Kalman
  faults also appear in the catalogue.
- A separate Windows extraction passed the Win32 ABI probe, all 1,133
  checked optimized Win32 tests with portable fallback and both Lazarus
  package builds. A fresh Win64 profile linked the package and ran
  [example 57](../../../examples/57_sensor_dropout.pas). The position
  standard deviation fell from 0.8387 m to 0.3991 m on recovery.

The [local Win64 qualification](qualification-win64.json) independently
passed 179 checks on an 800-file ZIP from the same commit. Its offline
documentation ZIP matched the hosted Windows ZIP byte for byte. The local
normal, optimized, checked and SSE2 builds each passed 1,133 tests. The
checked heap trace reported zero unfreed blocks.

## Compatibility review

The [snapshot](../../reference/api/public-api-2.21.0.json) preserves all
3,401 [previous declarations](../../reference/api/public-api-2.20.0.json),
including all 131 compatibility declarations. Five types, four fields and
two methods add 11 advanced declarations in `TimeSeriesLib.StateSpace`.
The snapshot and [API reference](../../reference/api/reference-2.21.0.md)
regenerated byte for byte. Migration rehearsal covered 13 domains and
four alias decisions. All three integration workflows and the prediction
persistence consumer passed. No persistence format changed.

## Performance review

All 34 [standard performance rows](performance-evidence.json) passed on
both hosted targets without timing flags. The integrated SSE2 threshold
passed on both and on local Win64. The [Linux](simd-linux.csv),
[Windows](simd-windows.csv) and [local Win64](simd-win64-local.csv)
records contain 210 samples each.

The [masked filter measurements](../../../benchmarks/masked-kalman-2.21.md)
compare five workloads at 1,000 and 10,000 rows. The two tested x86-64
hosts agreed exactly on final states, covariances, likelihoods and heap
measurements. Streaming peak heap stayed at 6,752 bytes beyond prebuilt
inputs. The 10,000-row batch with dropouts used 6,436,768 additional
peak bytes to keep independent snapshots.

### Local Win64 timing review

The [local results](performance-results-win64.json) passed all mandatory
checks. The allocating 65,536-point FFT measured 11.949 ms against the
historical 2.4.0 value of 7.153 ms. The 1.67 ratio exceeds the advisory
threshold of 1.5. Neither hosted candidate run reported a timing flag.

We repeated the benchmark in [three pairs](performance-pairs-win64.json)
with FPC 3.2.2 and `-B -O3 -FcUTF8`, reversing order for the second pair.
The binaries built from `v2.20.0` and `83a576a` had the same SHA-256
digest as the qualification executable. All six runs passed the mandatory
checks. The table gives the median of the three warm per-iteration
averages for each binary, in milliseconds.

| FFT measurement | 2.20.0 | Candidate |
| --- | ---: | ---: |
| Allocating, 65,536 points | 11.0630 | 11.1292 |
| Allocating, 4,096 points | 0.5261 | 0.5017 |
| Allocating, 10,007 points | 9.3009 | 9.3945 |
| DSP large, copy and transform in place | 3.2 | 3.2 |
| DSP large, allocating transform | 9.4 | 9.4 |

Both binaries exceeded the historical 65,536-point threshold in all
three pairs. The separate DSP allocating versus in-place comparison
exceeded its 2.0 threshold on three previous-release and two candidate
runs. The 4,096 and 10,007 historical comparisons also flagged individual
2.20.0 runs. The identical binaries and 0.6% difference in 65,536-point
medians give no evidence of a candidate-specific code regression. The
historical slowdown remains unexplained. All timing thresholds are unchanged.

## Local reproduction

```text
python tools/qualify_release.py --release 2.21.0 --compiler fpc --lazbuild lazbuild
```

See [sensor recovery](workflow-qualification.md), [numerical evidence](numerical-evidence-provenance.md)
and the [standard performance contract](performance-evidence.json).
