# 2.20.0 release qualification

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
