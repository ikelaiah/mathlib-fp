# AVX2 in public Double matrix products

On the 256 × 256 × 256 product, `MultiplyBlockedInto` took about 8.45 ms
with AVX2 and 15.3 ms with SSE2 on the hosted Intel machine. The public
call includes validation and runtime dispatch. All five shapes met the
[integration criteria](../tasks/spec-2.33.md#integration-contract) on both
hosted machines. These are comparisons between builds of mathlib-fp.

## Measurement

The [runner](SimdDoubleIntegrated.lpr) preallocates contiguous matrices
and reuses the output. It fills the inputs with the same sine and cosine
functions as the [prototype study](avx2-2.33.md). Each output starts
poisoned. The runner compares every bit to `MultiplyInto` after timing.
Thread startup and joining are included for `MultiplyParallelInto`.
It requests four workers, with two effective workers on 64³ and four
on all other shapes. Blocked and automatic calls use one worker.

The [driver](run_integrated_simd.py) builds each executable independently
with FPC 3.2.2, `-B -O3 -FcUTF8` and one of `-dMFP_DENSE_SSE2` or
`-dMFP_DENSE_AVX2`. Run the following from the repository root.

```sh
python3 benchmarks/run_integrated_simd.py --avx2
python3 benchmarks/run_integrated_simd.py --avx2 --input benchmarks/avx2-integrated-linux-2.33.csv
```

Each file holds 210 rows. Fields are `API,build,run,MxKxN,sample,workers`
followed by milliseconds for blocked, automatic, parallel and paired scalar
calls. The driver alternates process order across three pairs, warms each
path and rotates the order over seven measurements. The tables give
the range of the three ratios of process medians, SSE2 time divided by
AVX2 time. Values above one favor AVX2. Operating system scheduling
and power policy were left at their defaults.

## Hosted results

[Ubuntu 24.04 x86-64, Intel Xeon 6975P-C](https://github.com/ikelaiah/mathlib-fp/actions/runs/53201884326) · [Samples](avx2-integrated-linux-2.33.csv)

| M × K × N | Blocked | Automatic | Parallel |
| --- | ---: | ---: | ---: |
| 64 × 64 × 64 | 1.453–1.506× | 1.425–1.518× | 1.225–1.263× |
| 127 × 129 × 65 | 1.461–1.470× | 1.449–1.480× | 1.270–1.342× |
| 256 × 256 × 256 | 1.805–1.811× | 1.807–1.808× | 1.604–1.627× |
| 512 × 128 × 256 | 1.807–1.814× | 1.805–1.810× | 1.645–1.693× |
| 128 × 512 × 256 | 1.733–2.376× | 1.727–2.378× | 1.498–1.768× |

[Win64, AMD EPYC 7763](https://github.com/ikelaiah/mathlib-fp/actions/runs/53201571989/job/164749685918) · [Samples](avx2-integrated-win64-2.33.csv)

| M × K × N | Blocked | Automatic | Parallel |
| --- | ---: | ---: | ---: |
| 64 × 64 × 64 | 1.523–1.615× | 1.582–1.664× | 1.193–1.330× |
| 127 × 129 × 65 | 1.522–1.561× | 1.541–1.563× | 1.024–1.148× |
| 256 × 256 × 256 | 1.874–1.972× | 1.881–1.970× | 1.597–1.601× |
| 512 × 128 × 256 | 1.948–1.960× | 1.949–1.954× | 1.605–1.653× |
| 128 × 512 × 256 | 1.613–1.853× | 1.617–1.861× | 1.411–1.572× |

## Variation and fallback

The [initial Linux VM](avx2-integrated-local-2.33.csv) used an AMD EPYC
9V74. The primary blocked products passed in all three process pairs.
Three individual comparisons need context. In run one the odd-width
control was slower in all three calls. In run two the parallel 256³
case was slower. In run three the 64³ serial calls were slower.
None repeated across all three runs or on the two hosted machines.
The variation limits predictions for short calls. Recheck performance
on the intended machine before changing a build.

The Win64 job passed. The initial Linux job in that workflow stopped
while emulating older CPUs. A [diagnostic run](https://github.com/ikelaiah/mathlib-fp/actions/runs/53201758471)
reported an x86-64-v3 requirement in the newer host's C runtime.
The Ubuntu 24.04 run above passed the public dispatch test on emulated
Nehalem, Sandy Bridge and Haswell. The native Windows and Linux runs
also caught all six targeted AVX2 faults. Emulation contributes no timing
data to these tables.
