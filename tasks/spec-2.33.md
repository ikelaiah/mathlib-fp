# 2.33.0 feasibility decision

Study one worker multiplying prepared, contiguous Double matrices. Keep
the prototype in benchmarks. The [roadmap](../docs/project/roadmap.md#next-release-2330--avx2-feasibility)
requires a complete operation including validation and dispatch before
considering an accelerated build. No new public signatures are proposed.

## Phase 1 protocol fixed before timing

Reuse the [2.19 inputs and controls](spec-2.19.md). Compare the default
blocked Pascal call, pointer-based paired Pascal control, existing SSE2
kernel and proposed AVX2 path with identical inputs and a reused output.
Include all finite, shape, layout and overlap checks. The SIMD paths use
the same benchmark wrapper. Count allocations separately. No packing.
Record setup and first calls separately, then rotate paths over seven warm
samples in each of three processes with FPC 3.2.2 -O3 on Linux x86-64
and Win64. Keep raw paired samples and report the range across processes
of median paired speedups. Use a monotonic high-resolution timer.

- Require at least 1.20× over SSE2 and over both Pascal controls on
  256×256×256 and at least one common rectangle (512×128×256 or
  128×512×256) in every process on each target. Check the 64³ and
  127×129×65 controls too. Investigate any median slowdown over 5%
  and exclude losing shapes. Require no extra allocations over SSE2.
- Require bitwise equality with `MultiplyInto` after every measured call.
  Preserve increasing K, separate multiply and add, compensated summation,
  signed zero and the floating-point settings. Check tails, offset views,
  aliases, nonfinite rejection before writes, empty shapes and cancellation.
- Require CPUID support for AVX, XSAVE, OSXSAVE and AVX2 and XCR0 enabling
  both XMM and YMM before executing AVX2. Verify forced fallback and
  each missing prerequisite. Never time fallback as AVX2.
- Only advance to integration after the paired study passes. Repeat
  qualification through the real public API, including worker paths and
  unsupported CPUs, before considering release. Preserve portable defaults.

## Timing reliability

Repeat the two 65,536-point FFT measurements with the spectral benchmark
timer. Retain five warm calls, setup, allocation limits and checksums from
the [2.32 performance contract](../docs/releases/2.32.0/performance-evidence.json).
Check for nonzero elapsed times across three fresh processes on each host.
The [2.32 repeat](https://github.com/ikelaiah/mathlib-fp/actions/runs/53136462904)
recorded a zero baseline with the old Windows timer. Investigate any
advisory above 2× independently of the matrix decision.

## Phase 1 decision

**Advance to Phase 2.** [Five paired shapes on both hosts](../benchmarks/avx2-2.33.md)
cleared the timing and correctness requirements. The next experiment
should integrate the four-column loop behind an opt-in build flag,
retain the portable default and qualify the real serial and parallel
entry points. Preserve caller-selected tiling, views and overlap rules.
Keep the existing SSE2 option usable on machines without AVX2. Investigate
a second processor family before broadening the performance claim.

## Integration contract

`MFP_DENSE_AVX2` opts Linux x86-64 and Win64 into a four-column
path with SSE2 pairs and a single-column Pascal tail. The flag also
enables the existing SSE2 fallback. Both flags together have the same
effect. Require the existing SSE2 path conditions including default
tiling, contiguous storage and a nonempty reduction. Detect CPU and
OS support once at unit initialization. Worker threads read immutable
capabilities and keep their own accumulators. Keep the public signatures,
validation, temporary for overlap and worker selection unchanged.

Compare separate optimized public builds with SSE2 and AVX2 enabled,
using the [integrated protocol](../benchmarks/run_integrated_simd.py).
For each of three fresh process pairs, require a median blocked speedup
of at least 1.20× over SSE2 and 1.10× over paired scalar on the square
and at least one common rectangle. Inspect all automatic and parallel
results and repeat any slowdown above 5%. A machine without AVX2 can
qualify fallback correctness but cannot give an AVX2 timing.
