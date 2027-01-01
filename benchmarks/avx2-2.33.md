# AVX2 feasibility for compensated Double products

**Proceed to integration experiments.** The prototype cleared the
[predeclared 1.20× threshold](../tasks/spec-2.33.md) on all five shapes
on both hosts. Every measured product matched `MultiplyInto` bit for bit.
All four paths used zero extra heap allocations in the prepared-output
probe. These measurements cover the prototype. See the [public API results](avx2-integrated-2.33.md) for the opt-in library build.

## Results

Both hosts reported an AMD EPYC 9V74 80-Core Processor. The Linux VM
ran Debian 13, kernel 6.18.64, and the [Win64 runner](https://github.com/ikelaiah/mathlib-fp/actions/runs/53199483304)
reported Windows build 26100. Both used FPC 3.2.2, default scheduler
affinity and host-managed clocks. Linux wall times varied considerably
between samples. Compare paired ratios within each process. These results
cover one CPU model and one prepared, single-worker operation. They do
not establish a general speedup over another library or predict
multiworker scaling.

### Linux x86-64

[Raw Linux samples](avx2-linux-2.33.csv)

| M × K × N | Blocked / AVX2 | Scalar / AVX2 | SSE2 / AVX2 |
| --- | ---: | ---: | ---: |
| 64 × 64 × 64 | 25.58–35.05× | 2.68–3.84× | 2.09–2.51× |
| 127 × 129 × 65 | 20.23–22.84× | 2.60–3.73× | 1.77–2.35× |
| 256 × 256 × 256 | 29.58–34.27× | 3.73–3.95× | 1.99–2.07× |
| 512 × 128 × 256 | 33.21–44.62× | 4.02–5.01× | 2.15–2.40× |
| 128 × 512 × 256 | 18.98–24.51× | 2.99–3.59× | 1.53–1.78× |

### Windows x86-64

[Raw Windows samples](avx2-win64-2.33.csv)

| M × K × N | Blocked / AVX2 | Scalar / AVX2 | SSE2 / AVX2 |
| --- | ---: | ---: | ---: |
| 64 × 64 × 64 | 18.54–18.61× | 2.59–2.61× | 1.49–1.52× |
| 127 × 129 × 65 | 20.50–20.61× | 2.75–2.79× | 1.55–1.56× |
| 256 × 256 × 256 | 30.18–30.23× | 3.68–3.74× | 1.915–1.921× |
| 512 × 128 × 256 | 33.43–33.58× | 3.96–4.02× | 1.90–1.94× |
| 128 × 512 × 256 | 26.19–26.66× | 3.32–3.37× | 1.77–1.79× |

## Workload and method

One worker computes `C = A × B` in Double precision. All four calls
reuse a prepared contiguous destination. Timing includes validation,
dispatch and the full product. [Blocked Pascal](../src/AlgebraLib.DenseKernels.pas)
uses `MultiplyBlockedInto` with its default block size. The other three
calls share the [prototype wrapper](SimdDoublePrototype.pas) with matched
pointer access, finite checks and overlap handling. This isolates the
benefit of wider vectors from the savings due to cheaper element access.
SSE2 uses the [shipping two-column routine](../src/AlgebraLib.DenseSSE2.inc).

The [four-column prototype](../src/AlgebraLib.DenseAVX2.inc) broadcasts one left element,
loads four adjacent right elements without requiring alignment and
keeps four independent sums and corrections. Integer shifts on 256-bit
lanes implement the absolute-magnitude comparison. The final pair uses
SSE2 and the last odd column uses scalar Pascal. No packing, FMA or
horizontal reduction changes the order of the inner sum. The assembly
uses volatile vector registers on both ABIs and clears upper lanes
before returning.

Inputs follow the [2.19 sine and cosine formulas](SimdDoubleCommon.inc).
All timed calls overwrite a poisoned destination and must match
`MultiplyInto` bit for bit. A separate allocation probe checks each path
after timing. Each process rotates the execution order, keeps the first
call separate and records seven warm samples. The first call is per
shape after self-tests, so it does not measure library startup.

Each CSV row contains `AVX,run,MxKxN,sample,setup,blocked,scalar,SSE2,AVX2`.
Times are milliseconds. Setup includes input generation and allocation of
the two operands and destination. It repeats on each row for that shape.
Sample zero is the first call. Within each process take the median of the
seven paired baseline / AVX2 ratios. Tables show their range over three
fresh processes. The [decision rule](../tasks/spec-2.33.md) requires
at least 1.20× over each control on the square and a common rectangle.

## Dispatch and correctness

The benchmark checks CPUID leaf availability, XSAVE, OSXSAVE and AVX
before reading XCR0. It requires XMM and YMM state and the AVX2 feature
bit. Failure selects SSE2 on x86-64. The runner tests each missing
prerequisite, confirms both native and forced dispatch and refuses to
time a fallback as AVX2.

The checked and optimized self-tests cover 144 inner-dimension and
width pairs including zero, widths one through seven and block edges.
They exercise offset and strided views, overlapping output, wrong shapes,
nonfinite input, mixed scales, cancellation, signed zero and rounding
modes. The checked profile uses `-O2 -gl -gh -Cr -Co -Ci -Sa`.

A [QEMU 10.2.1 run](https://github.com/ikelaiah/mathlib-fp/actions/runs/53199979594)
confirmed fallback on Nehalem and Sandy Bridge and AVX2 dispatch on
Haswell. The [first diagnostic](https://github.com/ikelaiah/mathlib-fp/actions/runs/53199799346)
failed the overflow test even on scalar Pascal. A separate scalar
`1e300 × 1e300` trapped natively but returned infinity under each emulated
CPU. Only the emulator run masked overflow for the remaining bitwise
checks. Use native targets for exception behavior. No emulated timings
enter the comparison.

## FFT timer check

The tagged 2.32.0 Win64 FFT measurement averaged 6.2 ms per transform
against 3.0 ms for a copy plus in-place FFT. A short repeat even reported
a zero baseline. The [benchmark runner](PerformanceBenchmarks.pas) now
uses the [spectral counter](SpectralPlanBenchmarks.pas) for both large
FFT rows. It retains five warm calls, includes the same allocations
and emits fractional milliseconds. Other legacy operations still use
the millisecond clock.

All three fresh performance runs on each host passed the 34-row
[2.32.0 contract](../docs/releases/2.32.0/performance-evidence.json),
including the checksum and allocation checks. The study rejected any
zero cold or warm FFT duration. For example, the first Windows run
measured 13.470 ms for the five baseline calls and 19.025 ms for five
transforms, a ratio of 1.41×. The first Linux run measured 39.014 ms
and 46.681 ms, respectively. This change improves time resolution.
The FFT algorithm is unchanged. Update the timer description when
creating the 2.33 performance manifest.

## Reproduce

Run from the repository root with Python 3 and FPC 3.2.2 on x86-64
Linux or Windows. Use a separate work directory per host. The study
defines `MFP_STUDY_AVX2` only for the benchmark, leaving the production
build portable. The timing profile uses `-B -O3 -FcUTF8`, with no global
AVX code generation. Matrix timestamps use `CLOCK_MONOTONIC` on Linux
and `QueryPerformanceCounter` on Windows.

```sh
python3 benchmarks/avx2_study.py --compiler fpc --work-dir build-temp/avx2-study
python3 benchmarks/avx2_study.py --summarize benchmarks/avx2-linux-2.33.csv benchmarks/avx2-win64-2.33.csv
python3 tools/test_avx2_study.py
```

The first command writes `matrix.csv` and three full performance reports
under the work directory. The second prints process medians and evaluates
the common shapes across the supplied panels. On a host without AVX2,
run the compiled `SimdDoubleEvidence` without arguments for correctness
and dispatch checks only.
