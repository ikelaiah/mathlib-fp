# Supported platform matrix

## Version 2.35.0 support for repeated Double solves

[Repeated linear solves](../guides/domains/dense-linear-algebra.md#solve-repeated-systems)
use direct indexing for contiguous Double factor and result storage on
Linux x86-64 and Win64. No compiler option is required. Win32, other
scalar types and noncontiguous result storage retain indexed substitution.
See the [qualification record](../releases/2.35.0/qualification.md).

## Version 2.34.0 support for reusable Double workers

[Reusable Double workers](../guides/domains/portable-performance.md#reuse-workers-for-double-products)
use the Free Pascal thread manager. On Unix put `cthreads` first in
the program's uses list. Without a manager the team runs on the caller
alone. The same API works in portable, SSE2 and AVX2 builds. See the
[qualification record](../releases/2.34.0/qualification.md).

## Version 2.33.0 support for AVX2 products

[AVX2 Double products](../guides/domains/portable-performance.md#opt-in-avx2-double-multiplication)
require an explicit `-dMFP_DENSE_AVX2` rebuild. The following paths apply
to eligible contiguous products with default tiling.

| Build and runtime | Selected path |
| --- | --- |
| Linux x86-64 or Win64 with SSE2, AVX, XSAVE, OSXSAVE, AVX2 and XCR0 bits 1 and 2 enabled | Four columns per iteration, then a pair and a scalar when needed |
| Linux x86-64 or Win64 with SSE2 but missing a wider-vector prerequisite | Two columns per iteration and a scalar tail |
| Win32, other targets, missing SSE2 or neither option enabled | Portable Pascal |

Enabling both options selects the widest supported path. Existing
SSE2-only builds retain their previous behavior. See
[qualification](../releases/2.33.0/qualification.md).

## Version 2.32.0 support for channel views

[Channel views](../releases/2.32.0/workflow-qualification.md) retain a
managed Double array and use SizeInt indices. The caller coordinates any
concurrent writes. See [qualification](../releases/2.32.0/qualification.md).

## Version 2.31.0 support for real vector transforms

[Real vector transforms](../releases/2.31.0/workflow-qualification.md)
use contiguous Double inputs. Paired validation of real `AxpyInto`
targets Linux x86-64 and Win64. Win32 retains separate validation passes.
See [qualification](../releases/2.31.0/qualification.md).

## Version 2.30.0 support for log probabilities

[Log upper tails](../releases/2.30.0/workflow-qualification.md) retain
the existing FPC 3.2.2 and Lazarus 4.8 requirements.
See [qualification](../releases/2.30.0/qualification.md).

## Version 2.29.1 support for small upper tails

The [small p-value correction](../releases/2.29.1/workflow-qualification.md)
keeps the 2.29.0 platform and compiler requirements. See the
[per-target evidence](../releases/2.29.1/qualification.md).

## Version 2.29.0 support for multi-axis statistics

[Channel statistics](../releases/2.29.0/workflow-qualification.md) use
all selected axes of a finite Double array. See the
[engineering results](../../benchmarks/multi-axis-2.29.md#engineering-results)
and [qualification](../releases/2.29.0/qualification.md).

## Version 2.28.0 support for axis permutation

[Reorder recordings](../releases/2.28.0/workflow-qualification.md) on immutable
Double arrays. See [copy and allocation measurements](../../benchmarks/axis-permutation-2.28.md)
and [qualification](../releases/2.28.0/qualification.md).

## Version 2.27.0 support for single-axis array reductions

The [trial centering workflow](../releases/2.27.0/workflow-qualification.md)
reduces one axis of finite Double values. See the [measurements on Linux,
Win64 and Win32](../../benchmarks/array-reductions-2.27.md#phase-3-engineering-evidence)
and [qualification results](../releases/2.27.0/qualification.md).

## Version 2.26.0 support for multidimensional arrays

The [calibration workflow](../releases/2.26.0/workflow-qualification.md)
uses Double arrays with positive-step copying slices and trailing-axis
broadcasting. See [Linux, Win64 and Win32 measurements](../../benchmarks/arrays-2.26.md)
and the [qualification results](../releases/2.26.0/qualification.md).

## Version 2.25.0 support for FIR design and response

The [FIR workflow](../releases/2.25.0/workflow-qualification.md) covers
low-pass design with 3 to 16,385 odd taps and complex response queries
on finite real coefficients. See the [reference measurements](../../benchmarks/fir-2.25.md)
and [qualification results](../releases/2.25.0/qualification.md).

## Version 2.24.0 support for streaming DSP checkpoints

[Streaming DSP checkpoints](../releases/2.24.0/workflow-qualification.md)
cover SOS cascades and fixed-ratio polyphase resampling. Preserve the
input position and committed output separately. See the [measurements](../../benchmarks/checkpoints-2.24.md)
for storage bounds and cross-target drift, and the
[qualification report](../releases/2.24.0/qualification.md) for platform coverage.

## Version 2.23.0 support for rational polyphase resampling

[Filtered rate conversion](../releases/2.23.0/workflow-qualification.md)
supports real Double input on a fixed sample grid. Each reduced factor
must be at most 512. The [measurements](../../benchmarks/resampling-2.23.md)
describe the tested frequency range and [qualification](../releases/2.23.0/qualification.md)
records platform coverage.

## Version 2.22.0 support for fixed-interval Kalman smoothing

[Fixed-interval smoothing](../releases/2.22.0/workflow-qualification.md)
uses the dense Double filter with FPC 3.2.2 and requires no build flag.
The [engineering runs](../../benchmarks/kalman-smoothing-2.22.md) include
Win64 and Linux x86-64 measurements. Win32 has functional coverage.
See the [qualification report](../releases/2.22.0/qualification.md) for
archive verification, package builds and the Windows timing review.

## Version 2.21.0 support for masked Kalman filtering

The [sensor-dropout workflow](../releases/2.21.0/workflow-qualification.md)
uses the dense Double filter without a build define. The
[benchmark comparison](../../benchmarks/masked-kalman-2.21.md) covers
Win64 and Linux x86-64. Win32 has functional coverage only.
See the [qualification record](../releases/2.21.0/qualification.md)
for archive and package checks.

## Version 2.20.0 support for truncated PCA

The [truncated PCA workflow](../releases/2.20.0/workflow-qualification.md)
uses the existing Double matrix implementation without a build define.
The [qualification record](../releases/2.20.0/qualification.md) distinguishes
x86-64 comparisons with full SVD from Win32 functional tests.

## Version 2.19.0 support for Double multiplication

See the [qualification record](../releases/2.19.0/qualification.md).

Rebuild the library and application with `-B -dMFP_DENSE_SSE2` to opt in.
Use separate unit output directories for each configuration. The default
build uses the existing Pascal kernels.

| Build | Double multiplication |
| --- | --- |
| Windows or Linux x86-64, option enabled | Check CPUID leaf 1 EDX bit 26 at initialization. Use SSE2 for eligible products when present. |
| Win32 and other targets, or CPU check fails | Retain the Pascal implementation even with the option defined. |

The fast path applies to `MultiplyBlockedInto`, `MultiplyParallelInto` and
the blocked branch of `MultiplyAutoInto` with the default block size (32).
It requires nonempty contiguous operands, a contiguous work destination
and at least two output columns. Aliased destinations still use a temporary.
Strided work, custom block sizes and other scalar kinds retain the original
code. `MultiplyInto` remains the portable reference.

Each lane accumulates in increasing inner-index order with the same
compensation as Pascal. Odd final columns use scalar compensation.
No FMA or horizontal reduction is used. The numerical contract is bitwise
equality for finite results under the same floating-point settings.

## Released versions

Version 2.18.0 adds cosine and periodic wavelet plans on
the existing targets. The [candidate qualification record](../releases/2.18.0/qualification.md)
tracks local and hosted checks.

Version 2.17.0 adds bounded exact integers and rationals. See the
[qualification record](../releases/2.17.0/qualification.md) for the test
profiles and release evidence.

Version 2.15.0 adds opt-in parallel dense multiplication. The
[qualification record](../releases/2.15.0/qualification.md) records all
153 local Windows gates, successful hosted Linux/Windows CI,
and both checksummed clean-archive profiles on 2026-11-04. Linux passed
152 gates with new outbound connections blocked; Windows
passed 153 gates from its verified ZIP. Unix programs need a thread
manager such as `cthreads` before `MultiplyParallelInto` can use more than
one worker; without one it runs serially.
The retained 2.6.0 Linux/Windows clean-archive qualification passed on
2026-10-13. Version 2.6.0 added stable SOS IIR filtering and 2.5.0
added reusable FFT/STFT plans and inverse STFT.
Version 2.4.0 added reusable
sparse-direct symbolic analysis and minimum-degree ordering while retaining
the Free Pascal source and standard RTL/FCL runtime. The dense real-double
SDIRK2 stiff ODE path is unchanged. The
machine-readable source for this matrix is
[`portability-evidence-1.9.6.json`](../portability-evidence-1.9.6.json); the
[evidence report](../releases/1.9.6/portability-evidence.md) explains the unchanged target
contract and audit. The 1.9.7
[migration rehearsal](../releases/1.9.7/migration-rehearsal.md) adds source/package
consumer evidence, and the 1.9.8
[representative workflow qualification](../releases/1.9.8/workflow-qualification.md) adds
multi-domain end-to-end workflow evidence without expanding the supported
target matrix. The 1.9.9
[convergence gate](../releases/1.10.0/capability-manifest.md) closed the 1.10.0 handoff,
and the frozen 1.10.0 baseline adds no target-matrix change.

## Support tiers and current evidence

The 2.20.0 tag passed both hosted
[clean-archive profiles](https://github.com/ikelaiah/mathlib-fp/actions/runs/51308512721).
See the [qualification record](../releases/2.20.0/qualification.md)
for checksums, secondary coverage and the local timing review.

| Tier | Compiler | OS / CPU | Pointer width | `Single` / `Double` / `Extended` storage | Last retained successful evidence | Exact profile |
| --- | --- | --- | --- | --- | --- | --- |
| Primary | FPC 3.2.2 | Windows x86-64 | 64-bit | 4 / 8 / 8 bytes | 2.20.0 tagged clean-archive qualification, 2026-12-23 | P-Windows |
| Primary | FPC 3.2.2 | Linux x86-64 | 64-bit | 4 / 8 / 10 bytes | 2.20.0 tagged clean-archive qualification, 2026-12-23 | P-Linux |
| Secondary | FPC 3.2.2 | Windows i386 | 32-bit | 4 / 8 / 10 bytes | [2.20.0 suite and package](https://github.com/ikelaiah/mathlib-fp/actions/runs/51307222642/job/158496867399), 2026-12-23 | S-Win32 |

Evidence dates and refs apply to the listed configurations.

### Exact profiles

- **P-Windows:** normal, `-O3`, runtime-checked/heap-traced tests; all examples
  and output contracts; documentation, generated site, extracted offline HTML,
  numerical mutation, performance, and portability gates; Lazarus package;
  checksummed clean ZIP verified by the qualification driver from the extracted
  archive (no machine-level outbound block: the GitHub hosted runner
  disconnects when outbound is blocked).
- **P-Linux:** the same full profile except the Lazarus package, which is not a
  Linux release claim; checksummed clean `tar.gz` with new outbound connections
  blocked and the driver's network-isolated challenge.
- **S-Win32:** `-O2` full tests, the native ABI/binary portability probe and
  source/package audit, and the Lazarus package. This tier does not imply the
  primary documentation, benchmark, or heap-traced profile.

Primary normal checks run on pushes to `main` and pull requests targeting
`main`. The complete primary archive profiles run on demand, for each
qualifying published release tag, and weekly to detect drift before a release
candidate.

## Explicitly unqualified targets

macOS/ARM64, Linux/ARM64, other Unix variants, and other compiler versions may
compile, but are not release-qualified. No ABI, numerical, archive, package, or
support claim is extrapolated for them. macOS/ARM64 will be added only when a
maintainable runner provides repeatable native probe, numerical, and clean-
archive evidence.

## ABI and portability limits

- `Single` and `Double` are IEEE binary32 and binary64 on the qualified
  targets. `Extended` is a `Double` alias on Win64 and the 80-bit x87 format on
  the qualified Linux x86-64 and Windows i386 targets. Typed dense and sparse
  storage deliberately excludes `Extended` in 1.9.
- Dimensions use `SizeInt`; allocation products are checked before allocation.
  Practical dimensions remain bounded by address space and available memory,
  especially on the Win32 secondary tier.
- Versioned binary interchange writes explicit little-endian fields and scalar
  payloads and never writes Pascal record layouts. The native probe checks the
  exact one-element fixture on every qualified target.
- Invariant interchange supplies its own decimal separator. Human-oriented
  unit-conversion string parsing follows the process numeric locale, as
  documented in `EngineeringLib.UnitConversion`; callers needing portable
  interchange should use the invariant APIs.
- Stable source units do not load DLLs/shared objects, import networking or
  process units, declare foreign calling conventions, or require generated
  source. The Lazarus package requires only FCL.

## Installing without network access

Download a source archive and its published SHA-256 while online, transfer both
files to the offline machine, verify the checksum, and extract the archive.
Adding `src/` to the FPC unit path is sufficient; no configure or generation
step is required. The release page also provides a separately checksummed
offline HTML ZIP generated from the same tagged documentation. Extract it and
open the `index.html` inside its top-level documentation directory.

The release qualification workflows perform these same checksum, clean-
extraction, direct-source, representative-workflow, documentation, and package
checks after toolchain installation. Linux runs them with new outbound
connections blocked, and the release driver actively challenges that policy,
failing if a new outbound connection succeeds. Windows runs the same full gate
battery from the extracted clean ZIP and verifies its checksum, but it cannot
machine-block outbound traffic without disconnecting the hosted runner, so it
does not attempt that block.
