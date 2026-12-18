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

## Integrated library results

The [integrated runner](SimdDoubleIntegrated.lpr) calls the public
`MultiplyBlockedInto`, `MultiplyAutoInto` and `MultiplyParallelInto` entry
points. It requests four workers. The worker policy selects two for 64³
and four for the other shapes. All five shapes exceed the automatic
threshold. The comparison includes validation, dispatch, finite scans,
output writes and any thread startup. Input generation, allocation,
destination poisoning and reference comparisons occur outside timing.
Each measured output and warm-up must match `MultiplyInto` bit for bit.

The [driver](run_integrated_simd.py) compares separate FPC 3.2.2 `-B -O3`
builds with and without `-dMFP_DENSE_SSE2`. No dispatch probe is enabled.
Each build runs in three fresh processes. Run 2 reverses build order.
Within each process the four call types rotate through one warm-up and
seven samples per shape. Each platform contributed 210 rows. Each row has
`API,build,run,shape,sample,workers` followed by the blocked, automatic,
parallel and matched scalar times in milliseconds.

Each arrow shows **default → opt-in** for the same entry point. Times are
medians of three process medians. The last column compares the matched
scalar control with the integrated blocked call inside the opt-in process.
Ranges use the individual run ratios before rounding.

### Windows x86-64 integrated calls

Windows 11 Home build 26300, Intel Core i7-11800H.
[Raw Windows data](simd-integrated-win64-2.19.csv).

| M × K × N | Blocked ms | Automatic ms | Parallel ms | Scalar / opt-in blocked |
| --- | ---: | ---: | ---: | ---: |
| 64 × 64 × 64 | 6.181 → 0.615 | 6.166 → 0.596 | 3.986 → 1.004 | 1.46–1.69× |
| 127 × 129 × 65 | 25.061 → 2.603 | 24.847 → 2.514 | 9.519 → 2.434 | 1.46–1.68× |
| 256 × 256 × 256 | 526.991 → 35.815 | 529.721 → 34.669 | 149.714 → 13.275 | 1.79–1.94× |
| 512 × 128 × 256 | 534.189 → 40.603 | 500.942 → 36.340 | 156.947 → 17.200 | 1.78–1.90× |
| 128 × 512 × 256 | 523.605 → 51.147 | 511.821 → 47.961 | 159.931 → 20.445 | 1.56–1.86× |

### Linux x86-64 integrated calls

Ubuntu 26.04.1 LTS, kernel 7.0.0-1024-azure, AMD EPYC 9V45.
[Raw Linux data](simd-integrated-linux-2.19.csv) from the
[Linux job on b7a0efb](https://github.com/ikelaiah/mathlib-fp/actions/runs/50279688406/job/155082528078).

| M × K × N | Blocked ms | Automatic ms | Parallel ms | Scalar / opt-in blocked |
| --- | ---: | ---: | ---: | ---: |
| 64 × 64 × 64 | 3.438 → 0.437 | 3.404 → 0.425 | 1.836 → 0.265 | 1.51–1.56× |
| 127 × 129 × 65 | 13.472 → 1.631 | 13.405 → 1.619 | 6.086 → 0.839 | 1.54–1.55× |
| 256 × 256 × 256 | 203.964 → 18.282 | 202.756 → 13.958 | 88.875 → 7.640 | 1.69–2.62× |
| 512 × 128 × 256 | 202.041 → 19.369 | 203.660 → 19.561 | 87.983 → 7.217 | 1.74–2.59× |
| 128 × 512 × 256 | 203.032 → 21.065 | 201.472 → 15.046 | 87.648 → 8.862 | 1.54–2.57× |

### Interpretation and release checks

Across the three primary shapes, blocked speedups over default were
9.80–16.48× on Windows and 9.09–15.54× on Linux. Gains over matched scalar
were 1.56–1.94× and 1.54–2.62× respectively. Both targets met the 1.20×
and 1.10× criteria in every run. No measured shape triggered the 5%
slowdown review. The larger default ratios include direct pointer access.
Absolute times varied across processes. For example, the default Windows
256³ median ranged from 390 to 615 ms. The Linux runner used a different
CPU from Phase 1. Use these results for within-host comparisons only.

Parallel startup can cost more than it saves. On Windows the opt-in 64³
parallel call took 1.004 ms versus 0.615 ms for serial blocked. For 256³
on the same host, parallel took 13.275 ms versus 35.815 ms serial.

Run the following from the repository root to repeat the experiment or
validate archived results.

```text
python benchmarks/run_integrated_simd.py --compiler fpc
python benchmarks/run_integrated_simd.py --input benchmarks/simd-integrated-win64-2.19.csv
python benchmarks/run_integrated_simd.py --input benchmarks/simd-integrated-linux-2.19.csv
python tools/check_simd_mutations.py --compiler fpc
```

The [fault-injection checks](../tools/check_simd_mutations.py) first
require the enabled and simulated fallback controls to pass. They then
omit compensation, reverse the magnitude decision, omit the broadcast,
skip the tail, disable dispatch, bypass the CPU guard and ignore custom
block size, one fault per isolated build. Both platforms detected all
seven through `TestDoubleDispatch`. A compile error, crash or missing
test cannot count as detection. Release qualification retains the timing
log and CSV for review. Incorrect output or malformed samples fail the run.

## Phase 1 reproduction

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
