# 2.19.0 SIMD dense multiplication feasibility

[Released in 2.19.0](../docs/releases/2.19.0/qualification.md#published-release)
after the Double prototype passed the activation criteria. The existing
[parallel contract](spec-2.15.md) applies to builds that opt into SIMD.
The public API is unchanged.

## Question

Can a caller with a single CPU thread multiply prepared dense matrices
faster while retaining compensated sums? Test contiguous real Double first
on x86-64 with FPC 3.2.2. Start with SSE2, two adjacent output columns per
vector. Evaluate AVX2 separately only if wider vectors warrant the cost.
Keep all four scalar kinds available with the existing Pascal implementation.

## Measurements and decision rule

The [baseline](../benchmarks/simd-baseline-2.19.md) identifies the workload.
Profile the inner loop separately from setup, validation and copying. Compare
these implementations in one benchmark executable under `benchmarks/`.

1. Existing serial `MultiplyBlockedInto` with the default block size.
2. Scalar Pascal with the same contiguous pointer access, column grouping,
   loop order, reductions and tails as the vector code.
3. An in-tree SIMD prototype with separate multiply and add instructions.

Use identical prepared inputs and destinations. Exclude data generation and
oracle checks from timing. Include validation, dispatch and any packing in
end-to-end numbers. Report kernel-only numbers separately. Warm each path,
rotate run order and retain at least seven samples per path in each of three
fresh processes. Record CPU, OS, compiler flags, raw timings and medians.

Primary cases are 256×256×256, 512×128×256 and 128×512×256 (M×K×N).
Use 64×64×64 and 127×129×65 as small and tail controls. Compare hot and
larger working sets and vary arithmetic versus loads to establish whether
computation limits throughput. Timing the current API alone cannot show this.

Activation threshold per target, agreed before seeing SIMD timings:
on the square and at least one common rectangular case in every process,
require median end-to-end speedups of at least 1.20× over blocked Pascal
and 1.10× over the matched scalar control. Investigate any slowdown above
5% on the other cases and exclude losing shapes from dispatch. Require
compute-bound evidence and repeat on Windows and Linux x86-64 before claiming
both targets. Defer SIMD if gains come solely from cheaper matrix access.

## Numerical and integration contract

Follow the ObjFPC style of [DenseKernels](../src/AlgebraLib.DenseKernels.pas).
Each lane preserves increasing K and the existing magnitude comparison in
`AddCompensated`. The scalar reference is

```pascal
for K := KBlock to KEnd - 1 do
  AddCompensated(A[I, K] * B[K, J], Sum, Correction);
Work[I, J] := Sum + Correction;
```

Require bitwise equality to the corresponding blocked result for finite
outputs under the same floating-point settings, including signed zero.
Also compare against `MultiplyInto` and retain existing FPCUnit accuracy
checks. Never replace compensation with a horizontal reduction or FMA.
Check cancellation, mixed scales, odd tails, block boundaries, offset
views, empty and aliased matrices, invalid shapes, nonfinite inputs and
arithmetic exceptions. Preserve validation before writes, temporary storage
for overlap, floating-point state and bitwise serial/parallel parity.

The [opt-in build](../docs/project/support.md) uses `-dMFP_DENSE_SSE2`
and checks the CPU before entering the shared two-column kernel. Keep
nondefault block sizes on the original path to honor caller-selected
tiling. Require OS support for vector state if using AVX. Fall back safely
for unsupported CPUs, disabled builds, non-x86-64, unsupported scalar kinds
and noncontiguous layouts. Never assume aligned view pointers. Leave
`MultiplyInto` independent as the oracle. No external BLAS, auto-tuning,
new dependencies, ARM assembly or changes to threading policy.

## Verification

Run the [baseline commands](../benchmarks/simd-baseline-2.19.md) and these
PowerShell commands from the repository root. Repeat the dense tests for
each build configuration with a separate unit output directory. Add
`-dMFP_DENSE_SSE2` for integration tests. In instrumented builds,
`-dMFP_TEST_SIMD` enables a thread-local test probe in `tests/`.
Add `-dMFP_TEST_NO_SSE2` to that configuration to simulate a negative CPU
check. Neither test define is needed by applications.

```powershell
New-Item -ItemType Directory -Force build-temp/simd219/tests | Out-Null
fpc -B -O3 -FcUTF8 -Fusrc -Futests -FUbuild-temp/simd219/tests -FEbuild-temp/simd219/tests tests/TestRunner.lpr
./build-temp/simd219/tests/TestRunner.exe --suite=TDenseMatrixTest --format=plain
./build-temp/simd219/tests/TestRunner.exe --suite=TAppliedNumericsTest --format=plain
./build-temp/simd219/tests/TestRunner.exe --suite=TParallelMultiplyTest --format=plain
python tools/check_docs.py
git diff --check
```

Review the evidence before expanding scalar coverage or changing the
library. Record qualified targets and limitations in the support matrix
under `docs/` before release. A failed experiment closes with measurements
and a deferral decision.

## Activation checklist

- [x] Record the Win64 serial baseline, compiler listing observations and existing test results.
- [x] Review the proposed workload, thresholds and numerical contract.
- [x] Implement matched scalar and SSE2 Double prototypes under `benchmarks/`.
- [x] Verify bitwise parity against both references on Win64.
- [x] Measure compensation cost at fixed loads and compare [Win64 timings](../benchmarks/simd-2.19.md).
- [x] Repeat parity checks and three-process timing comparisons on [Linux x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/50273749350/job/155062349362).
- [x] [Review the evidence](../benchmarks/simd-2.19.md#phase-1-decision) and accept contiguous Double SSE2 for opt-in integration on Windows and Linux x86-64.
- [x] Integrate the opt-in Double kernel with runtime detection and a compensated scalar tail.
- [x] Compare serial, automatic and parallel results with the portable oracle, including custom blocks, aliases, offset views and strided fallback.
- [x] Verify Win64 dispatch, simulated missing SSE2 and Win32 fallback with the option defined.
- [x] Compare [integrated API timings](../benchmarks/simd-2.19.md#integrated-library-results) on Windows and Linux x86-64 with bitwise validation.
- [x] Detect seven isolated arithmetic and dispatch faults on each target, with enabled and fallback controls.
- [x] Document the build option, numerical behavior, layout restrictions and parallel trade-offs in the [engineering guide](../docs/guides/domains/portable-performance.md#opt-in-sse2-double-multiplication).
- [x] Prepare 2.19 release gates for the opt-in suite, mutation detection, evidence validation and integrated measurements.
- [x] Align candidate metadata and release documents and regenerate the 2.19.0 API snapshot without changing 2.18.0.
- [x] Complete [candidate qualification](../docs/releases/2.19.0/qualification.md) on Win64, Linux x86-64 and the Win32 secondary profile, including packaging and support evidence.
- [x] Promote stable metadata, update the support window and move the roadmap to 2.20.0.
- [x] Merge [PR #90](https://github.com/ikelaiah/mathlib-fp/pull/90), verify main, tag and publish 2.19.0.
- [x] Verify the [three checksums and extracted consumers](../docs/releases/2.19.0/qualification.md#published-release) and confirm the live documentation version.

The local FPC 3.2.2 compatibility run passed all 1,116 tests in each of
six configurations. Win64 covered optimized default, optimized opt-in
with and without the probe, simulated missing SSE2 and checked opt-in
with heap tracing (zero unfreed blocks). Win32 covered opt-in with the
probe and verified the Pascal fallback. The public API snapshot is unchanged.
