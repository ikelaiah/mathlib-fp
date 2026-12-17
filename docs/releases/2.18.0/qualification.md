# 2.18.0 release qualification

The [release checklist](../../../tasks/todo-2.18.md) separates local
qualification, hosted clean-archive tests and publication. Version 2.18.0
targets FPC 3.2.2 on Win64, Win32 and Linux x86-64.

## Published release

[v2.18.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.18.0)
was published on 18 December 2026 (Sydney). The annotated tag points to
[9be5b83](https://github.com/ikelaiah/mathlib-fp/commit/9be5b838d8ea78d00c53ef36cf6967c2ff5e02fb),
the merge of [PR #89](https://github.com/ikelaiah/mathlib-fp/pull/89).
[Main CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/50166071804)
passed on Linux and Windows before tagging. The tag triggered
[clean-archive qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/50167532647)
and [documentation publication](https://github.com/ikelaiah/mathlib-fp/actions/runs/50167532617).

Each downloaded archive matched its published SHA-256 file.

| Release asset | Verified SHA-256 |
| --- | --- |
| mathlib-fp-2.18.0.tar.gz | `c89372490f4f10e6374b9bbba08773dfbeb7b5349e38dba983c1af70c2e13978` |
| mathlib-fp-2.18.0.zip | `2423c990a22989870f078c53b62610dd1ddc21b32e0c15c19d9ea39c0015cd1d` |
| mathlib-fp-docs-2.18.0.zip | `5b10df3fd3701d21910e4447b1254bda31b445eb8dd0516dac0cc992a09acc62` |

Both source assets and GitHub's automatic source ZIP matched all 712 files
in the tagged tree. The README quick start and Lazarus consumer example
passed on Win64 using the extracted automatic ZIP. The offline documentation
passed ZIP integrity checks and included all 31 version landing pages,
the tagged release manifest and the DSP source.

## Candidate results

Candidate [46cda60](https://github.com/ikelaiah/mathlib-fp/commit/46cda60206e39743b9d1ea997262636ccdcbf210)
passed [Linux and Windows CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/50158164013)
and [both clean-archive jobs](https://github.com/ikelaiah/mathlib-fp/actions/runs/50158215670)
on 18 December 2026 (Sydney). The source archives were built for qualification.
The published downloads use the final merge commit.

| Target | Result | Conditions |
| --- | ---: | --- |
| Local Windows x86-64 | [163 passed](qualification-win64.json) | Normal, optimized and checked heap-traced suites, packaging and benchmarks |
| [Linux x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/50158215670/job/154673840001) | 162 passed | Verified tarball, new outbound connections blocked during qualification, Lazarus package excluded |
| [Windows x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/50158215670/job/154673840063) | 163 passed | Verified ZIP, Lazarus package included, network available |

Each local Win64 profile passed all 1,115 tests. The checked profile
reported zero unfreed blocks. The optimized Win32 build with range and
overflow checks passed all 1,115 tests too. The local Lazarus profile
selected i386 by default. An explicit x86-64 build refreshed the Win64
package units. Example 55 compiled against the package units for each
target and reproduced all ten expected errors.

All 56 examples ran. All 37 example contracts and 26 documentation output
contracts passed across 27 runnable documentation fragments. The generated
and extracted offline sites each passed checks on 278 HTML pages. Migration
covered 13 domains and four alias decisions. Three workflows passed repeated
execution, and all 17 injected numerical faults were detected.

## Evidence

- [Numerical limits and independent references](numerical-evidence-provenance.md)
- [Compression output contract](workflow-qualification.md)
- [Performance contract](performance-evidence.json) and [spectral benchmarks](../../../benchmarks/wavelet-dct-2.18.md)
- [Win64 benchmark output and comparisons](performance-results-win64.json)

The spectral benchmark covers 15 configurations per target. Three runs
each on Win64 and Win32 showed no warm allocations. Timing is advisory.
The release runner also checks reconstruction error and retained bytes.

## Win64 timing review

All 34 benchmark rows passed the mandatory output, memory and allocation
checks. Of 19 comparisons, 11 exceeded the advisory timing ratio of 1.5
against older measurements on the same host. The original JSON retains
the `review` status. The historical documentation rebuild ran concurrently,
so these measurements alone cannot establish the cause.

To check for a change since the last published version, we built
`benchmarks/BenchmarkRunner.lpr` from `v2.17.0` and the candidate with
FPC 3.2.2 and `-B -O3 -FcUTF8`. We ran three pairs on the same Win64 host,
reversing the order for the second pair. All six outputs passed the
2.18.0 performance contract. Times below are medians of the three warm
batch averages in milliseconds per iteration. The original ratios use
1.9.4 for the first six rows and 2.4.0 for the allocating FFT rows.

| Benchmark | Original ratio | 2.17.0 ms | 2.18.0 ms | Candidate / 2.17.0 |
| --- | ---: | ---: | ---: | ---: |
| `iterative-cg-large` | 1.67 | 189.050000 | 184.350000 | 0.98 |
| `dense-gemm-small-portable` | 1.71 | 0.168800 | 0.146800 | 0.87 |
| `dense-gemm-large-portable` | 1.60 | 37.600000 | 28.200000 | 0.75 |
| `dsp-fft-large-baseline` | 2.91 | 9.400000 | 9.400000 | 1.00 |
| `modelling-qmc-large` | 3.03 | 31.000000 | 31.333333 | 1.01 |
| `statistics-online-large` | 1.75 | 187.333333 | 192.666667 | 1.03 |
| `spectral-fft-allocating-n64` | 3.29 | 0.007267 | 0.008229 | 1.13 |
| `spectral-fft-allocating-n4096` | 13.41 | 0.692790 | 0.728265 | 1.05 |
| `spectral-fft-allocating-n65536` | 2.98 | 15.167841 | 16.326981 | 1.08 |
| `spectral-fft-allocating-n1009` | 7.27 | 0.575902 | 0.583330 | 1.01 |
| `spectral-fft-allocating-n10007` | 7.54 | 13.235869 | 11.755380 | 0.89 |

None of these paired medians reached 1.5 times the previous release.
The largest difference in the slower direction was 13% at FFT length 64.
The comparison supports retaining the existing limits. It does not
establish a speed improvement or rule out smaller regressions.
