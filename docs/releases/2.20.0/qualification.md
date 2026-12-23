# 2.20.0 release qualification

## Published release

[PR #91](https://github.com/ikelaiah/mathlib-fp/pull/91) merged as
[8528770](https://github.com/ikelaiah/mathlib-fp/commit/85287702981aea2cd0befe653c6c695f152002ad).
[Windows and Linux CI on main](https://github.com/ikelaiah/mathlib-fp/actions/runs/51307222642)
passed before the annotated tag [v2.20.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.20.0)
was published on 23 December 2026 (Sydney).

[Tag qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/51308512721)
passed all [173 Linux checks](https://github.com/ikelaiah/mathlib-fp/actions/runs/51308512721/job/158501428284)
and [174 Windows checks](https://github.com/ikelaiah/mathlib-fp/actions/runs/51308512721/job/158501428361).
The runners built their own archives from the tag. The following digests
identify the three published downloads. Each matched its SHA-256 file.
All six assets, including the checksum files, matched GitHub’s recorded digests.

| Published download | Verified SHA-256 |
| --- | --- |
| mathlib-fp-2.20.0.tar.gz | `961dd170ed2efa0f468557c71e7c3ebff7b9fdcf5ef0f4218e218887107f8074` |
| mathlib-fp-2.20.0.zip | `fa0d84e16d3e7c0042139e5c7ae50536fb2c1a270cb747d417be799a705713cf` |
| mathlib-fp-docs-2.20.0.zip | `72b08530637df48ebd4bfd6a9795088ae3e58d100ab738f1d3a7101eae13605b` |

Both source downloads and GitHub’s automatic ZIP matched all 774 tagged
files after line-ending normalization. From the automatic ZIP, the README
matrix example passed on Win64. Example 56 passed in an opt-in SSE2 build
and as a consumer of the package linked in a fresh Lazarus profile.

The [documentation workflow](https://github.com/ikelaiah/mathlib-fp/actions/runs/51308512832)
checked 5,723 HTML pages across 33 versions and deployed the
[2.20.0 site](https://ikelaiah.github.io/mathlib-fp/2.20.0/).
The live landing page, release manifest and PCA guide identified the new
release. The offline ZIP passed its integrity test. All 33 landing pages
and source references were present. The manifest, example 56 and
`MLLib.Analysis` matched the tag.

## Compatibility review

The tagged builds repeated the sensor, numerical modelling and optimisation,
and probability and finance workflows. Migration rehearsal covered 13
domains and four alias decisions. All 131 compatibility declarations are
unchanged. The new fit and transform account for 16 advanced declarations
and introduce no new deprecation or migration requirement.

## Candidate clean archives

[Candidate c91d5ce](https://github.com/ikelaiah/mathlib-fp/commit/c91d5ce1e4e4937456225be03704d06ddfcb6896)
passed [CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/51242309250),
[truncated PCA qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/51242309236)
and [release qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/51242300670)
on 23 December 2026 (Sydney). Each hosted archive contained 768 files.
The [workflow](../../../.github/workflows/release-qualification.yml)
verified the checksum and extracted tree before testing with FPC 3.2.2.

| Target | Checks passed | Candidate source archive SHA-256 |
| --- | ---: | --- |
| [Linux x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/51242300670/job/158281554412) | 173 | `6e3922db0f597b7f9b6dd0792ed45279d6a826b7fa214692bcc66e070600730f` |
| [Windows x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/51242300670/job/158281554181) | 174 | `3a163103e0028541ff4f89478cfde25b379ed2c5cff67c165b76973b2baf1537` |

Linux blocked new outbound connections and skipped Lazarus. Windows ran
with network access and built the Lazarus 4.8 package. Both downloaded
evidence bundles matched GitHub's SHA-256 digests. Their offline
documentation ZIPs matched the enclosed checksums. These source hashes
identify the candidate builds only. The [checklist](../../../tasks/todo-2.20.md)
tracks promotion and publication separately.

## Coverage

- On both hosted targets and [local Win64](qualification-win64.json), the
  normal, optimized, checked heap-traced and opt-in SSE2 builds each passed
  1,124 tests. Each heap trace reported zero unfreed blocks. The suites
  detected 19 catalogue faults, 10 targeted PCA faults and seven SIMD
  faults per platform. Local Win64 passed all 174 checks.
- All 57 examples ran and 38 output contracts passed. The documentation
  checks ran 27 Pascal fragments and verified 26 output contracts across
  13 beginner routes. Both the generated site and extracted documentation
  passed checks on 290 HTML pages. A separate local build verified the
  ZIP checksum and all 33 version landing pages and source references,
  including 32 historical builds from tags.
- A separate Windows extraction passed the Win32 ABI probe, all 1,124
  checked optimized Win32 tests with portable fallback, and both Lazarus
  package builds. A fresh Win64 profile linked the package and built
  [example 56](../../../examples/56_truncated_pca.pas) as a consumer.
  Reconstruction reduced held-out RMSE from 3.1056 °C to 0.1291 °C.
- The [2.20.0 snapshot](../../reference/api/public-api-2.20.0.json)
  preserves every [2.19.0 declaration](../../reference/api/public-api-2.19.0.json).
  The 16 additions bring the total to 3,401 across 56 units. The snapshot
  and [reference](../../reference/api/reference-2.20.0.md) each regenerated
  byte for byte.

## Performance review

The hosted runs passed all 34 rows in the [performance contract](performance-evidence.json)
without timing flags. All three x86-64 runs passed the integrated SIMD
threshold. The [Linux](simd-linux.csv), [Windows](simd-windows.csv)
and [local Win64](simd-win64-local.csv) files retain 210 samples each.
The [PCA results](../../../benchmarks/truncated-pca-2.20.md#integrated-library-results)
compare complete fits against full PCA on identical inputs. The smallest
control used more heap, and the slowly decaying stress spectrum exhausted
its budget.

The [original Win64 results](performance-results-win64.json) passed all
mandatory checks. Two allocating FFTs exceeded the advisory 1.5× threshold
against historical 2.4.0 timings. We built the same benchmark from the
2.19.0 tag and c91d5ce using FPC 3.2.2 with `-B -O3 -FcUTF8`. Both builds
and the qualification executable had identical SHA-256 digests. All six
[paired runs](performance-pairs-win64.json) passed the mandatory checks.
The second pair reversed execution order. Times are medians of three
warm batch averages in milliseconds per iteration.

| Allocating FFT length | Qualification / 2.4.0 | 2.19.0 (ms) | 2.20.0 (ms) | Candidate / 2.19.0 |
| --- | ---: | ---: | ---: | ---: |
| 4,096 | 2.12× | 0.510505 | 0.712340 | 1.40× |
| 65,536 | 2.10× | 12.736480 | 14.400719 | 1.13× |

Both builds triggered historical timing flags in the repeats. The identical
executables show that the measured differences occurred without any
change in compiled benchmark code. The historical slowdown remains
unexplained. All original thresholds and advisory results are retained.

## Local reproduction

```text
python tools/qualify_release.py --release 2.20.0 --compiler fpc --lazbuild lazbuild
```

See the [worked example](workflow-qualification.md), [numerical evidence](numerical-evidence-provenance.md)
and [integrated benchmarks](../../../benchmarks/truncated-pca-2.20.md#integrated-library-results).
