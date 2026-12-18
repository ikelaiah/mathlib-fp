# Double SIMD feasibility results

The [Phase 1 criteria](../tasks/spec-2.19.md) apply to a single thread
multiplying prepared contiguous Double matrices. The [prototype harness](SimdDoublePrototype.pas)
now shares the [SSE2 routine](../src/AlgebraLib.DenseSSE2.inc) with the
opt-in library path. Reproduce Phase 1 without defining `MFP_DENSE_SSE2`
so the blocked baseline stays in Pascal.

## Method

The [runner](SimdDoubleEvidence.lpr) uses the same sine and cosine inputs
as the [serial baseline](simd-baseline-2.19.md). Compare paths within a run.
The earlier baseline retained the best of five calls and cannot be used as
the denominator for these speedups.

- The blocked call uses the existing default block size. Both prototypes
  read contiguous matrix pointers, process adjacent columns in pairs,
  accumulate in increasing K and share a scalar tail. Each full call
  includes shape, layout, overlap and finite checks. No packing is needed.
- SSE2 keeps a separate sum and correction per lane. An absolute-magnitude
  comparison and a masked swap select the operands for compensation.
  Neither path uses fused arithmetic or reassociates the reduction.
- Kernel timings exclude validation and pointer acquisition. A diagnostic
  SSE2 loop keeps the same memory accesses and removes compensation for
  pairs. This loop is excluded from numerical and speedup claims.
- Three fresh processes each warm all six paths, rotate their order and
  record seven samples per shape. The runner poisons the destination before
  each call and checks every result bit against `MultiplyInto` after timing
  (except the diagnostic). This includes the blocked result, making the
  comparison to both references transitive. A mismatch aborts the run.
- Each CSV row contains `SIMD,run,MxKxN,sample` followed by six milliseconds
  fields in order of blocked, scalar and SSE2 calls, scalar and SSE2 kernels,
  then the diagnostic. The [summary tool](summarize_simd.py) compares ratios
  of within-process medians and requires the same qualifying shapes in all
  three processes.

## Windows x86-64

Windows 11 Home build 26300, Intel Core i7-11800H, FPC 3.2.2, `-O3`,
QueryPerformanceCounter. [Raw samples](simd-win64-2.19.csv) include 105
paired rows. Times below are medians of the three process medians in ms.
Ranges give the minimum and maximum speedup across processes.

| M × K × N | Blocked | Scalar | SSE2 | Blocked / SSE2 | Scalar / SSE2 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 64 × 64 × 64 | 6.446 | 0.989 | 0.582 | 11.01–11.15× | 1.70–1.71× |
| 127 × 129 × 65 | 25.405 | 3.884 | 2.272 | 10.96–11.19× | 1.70–1.71× |
| 256 × 256 × 256 | 453.344 | 64.215 | 34.700 | 12.41–13.62× | 1.84–1.89× |
| 512 × 128 × 256 | 466.856 | 67.170 | 33.159 | 14.08–14.91× | 2.01–2.15× |
| 128 × 512 × 256 | 521.214 | 78.754 | 42.138 | 9.84–12.79× | 1.68–1.87× |

| M × K × N | Scalar kernel | SSE2 kernel | Diagnostic |
| --- | ---: | ---: | ---: |
| 64 × 64 × 64 | 0.791 | 0.384 | 0.177 |
| 127 × 129 × 65 | 3.284 | 1.679 | 0.887 |
| 256 × 256 × 256 | 65.253 | 34.197 | 14.697 |
| 512 × 128 × 256 | 65.028 | 31.033 | 14.659 |
| 128 × 512 × 256 | 73.735 | 46.902 | 18.079 |

**Windows passed the timing and parity criteria.** Most of the time saved
comes from the pointer-based scalar rewrite. Vectorization provides a
further gain on every shape. Removing compensation at fixed pair loads
reduced the SSE2 kernel time by a factor of 1.97–2.74 across the primary
cases and 2.16–2.18 on the 64³ control. This indicates a substantial
arithmetic bottleneck, even when the working set grows from 96 KiB to
1.5–1.75 MiB. Cache effects and scheduling can still matter. For example,
the 128×512×256 SSE2 call varied from 39.8 to 53.0 ms across processes.
Independent kernel and call samples should not be subtracted to estimate
validation time.

Optimized and checked Win64 self-tests passed. They cover empty dimensions,
odd widths, 31/32/33 boundaries, unaligned views, cancellation, mixed
scales, signed zero, four rounding modes, overlap, invalid shapes,
nonfinite inputs and overflow with exceptions enabled. Overlapping and
strided cases exercise the blocked fallback. The checked run reported zero
unfreed blocks. All 42 existing dense, applied numerics and parallel
multiplication tests passed.

## Linux x86-64

The [Linux job](https://github.com/ikelaiah/mathlib-fp/actions/runs/50273749350/job/155062349362)
for [draft PR #90](https://github.com/ikelaiah/mathlib-fp/pull/90) tested
`d0c35a4` on Ubuntu 26.04.1 LTS, kernel 7.0.0-1021-aws, Intel Xeon
6975P-C, FPC 3.2.2, `-O3`, CLOCK_MONOTONIC. The checked self-test passed
with zero unfreed blocks. All three optimized processes passed the same
self-tests and bitwise comparisons. The [105 paired rows](simd-linux-2.19.csv)
use the same aggregation and units as the Windows measurements.

| M × K × N | Blocked | Scalar | SSE2 | Blocked / SSE2 | Scalar / SSE2 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 64 × 64 × 64 | 3.254 | 0.412 | 0.298 | 10.92–11.03× | 1.38–1.39× |
| 127 × 129 × 65 | 13.020 | 1.585 | 1.140 | 11.39–11.48× | 1.39–1.40× |
| 256 × 256 × 256 | 201.038 | 24.588 | 15.184 | 13.23–13.43× | 1.62–1.63× |
| 512 × 128 × 256 | 202.699 | 23.639 | 14.077 | 14.37–14.42× | 1.68× |
| 128 × 512 × 256 | 200.455 | 25.696 | 16.109 | 12.41–12.46× | 1.59–1.60× |

| M × K × N | Scalar kernel | SSE2 kernel | Diagnostic |
| --- | ---: | ---: | ---: |
| 64 × 64 × 64 | 0.308 | 0.193 | 0.073 |
| 127 × 129 × 65 | 1.284 | 0.828 | 0.299 |
| 256 × 256 × 256 | 23.145 | 13.515 | 6.549 |
| 512 × 128 × 256 | 22.600 | 12.796 | 6.742 |
| 128 × 512 × 256 | 23.377 | 13.598 | 6.405 |

Removing compensation with the same pair loads reduced the SSE2 kernel
time by a factor of 1.89–2.13 on the primary shapes and 2.60–2.74 on
the 64³ control. As on Windows, the large effect of changing arithmetic
at fixed loads supports targeting compensated computation.

## Phase 1 decision

**Proceed to opt-in integration for contiguous Double products on Windows
and Linux x86-64.** Each target independently exceeded the required 1.20×
over blocked Pascal and 1.10× over matched scalar Pascal on the square
and both rectangles in all three processes. The two smaller controls also
cleared both thresholds. No measured shape triggered the 5% slowdown rule.

| Target | Primary speedup over blocked | Primary speedup over scalar | Bitwise parity |
| --- | ---: | ---: | --- |
| Windows x86-64 | 9.84–14.91× | 1.68–2.15× | Passed |
| Linux x86-64 | 12.41–14.42× | 1.59–1.68× | Passed |

These are within-host comparisons. The machines have different processors.
The scalar comparison isolates the additional benefit of the SSE2
implementation after removing per-element interface access. Results apply
to the tested shapes and hardware. See the [support matrix](../docs/project/support.md)
for Phase 2 dispatch and fallback rules.

## Reproduction

Run in PowerShell from the repository root with FPC 3.2.2.

```powershell
New-Item -ItemType Directory -Force build-temp/simd219 | Out-Null
fpc -B -O3 -FcUTF8 -Fusrc -Fubenchmarks -FUbuild-temp/simd219 -FEbuild-temp/simd219 benchmarks/SimdDoubleEvidence.lpr
1..3 | ForEach-Object {
  .\build-temp\simd219\SimdDoubleEvidence.exe $_
  if ($LASTEXITCODE -ne 0) {throw 'benchmark failed'}
} | Tee-Object -FilePath build-temp/simd219/windows.txt
python benchmarks/summarize_simd.py build-temp/simd219/windows.txt
```

On Linux x86-64 use Bash and a monotonic clock.

```bash
set -euo pipefail
mkdir -p build-temp/simd219
uname -srmo
lscpu
fpc -iV
fpc -B -O3 -FcUTF8 -Fusrc -Fubenchmarks -FUbuild-temp/simd219 -FEbuild-temp/simd219 benchmarks/SimdDoubleEvidence.lpr
for run in 1 2 3; do
  ./build-temp/simd219/SimdDoubleEvidence "$run"
done | tee build-temp/simd219/linux.txt
python3 benchmarks/summarize_simd.py build-temp/simd219/linux.txt
```

Run the executable without arguments for the self-tests alone. For checked
tests replace `-O3` with `-O2 -gl -gh -Cr -Co -Ci -Sa` and use a separate
output directory.
