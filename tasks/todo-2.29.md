# 2.29.0 execution checklist

## Planning

- [x] Review the [roadmap](../docs/project/roadmap.md), [comparison](../docs/guides/topics/comparison.md) and [2.28 measurements](../benchmarks/axis-permutation-2.28.md). GitHub listed no open issues, pull requests or milestones on 2026-12-31.
- [x] Reproduce the [three-channel baseline](plan-2.29.md#reproduce-on-v2280) with checked and optimized FPC 3.2.2 on v2.28.0. Verify the difference between total and within-trial variance.

## Phase 1 feasibility

- [x] Build a [private Pascal probe](../benchmarks/MultiAxisFeasibility.lpr) for direct traversal. Compare with `PermuteAxes`, `Reshape` and one-axis reduction. Include reshape alone for contiguous groups and chained means for equal-sized groups.
- [x] Enumerate ranks 1–4, extents 0–3 and every nonempty axis subset (4,340 shape/subset pairs). Exercise both `KeepDims` settings, reversed lists, singleton and all-axis cases, unequal extents and rank 32. Compare every shape and value with independent coordinate grouping and [NumPy](https://numpy.org/doc/stable/reference/generated/numpy.var.html) using explicit divisors on valid inputs.
- [x] Require exact agreement for the baseline table and centered data. Use rational sums and centered moments for cancellation, large offsets, tiny spreads and range boundaries. Apply the [2.27 error budget](../docs/releases/2.27.0/numerical-evidence.json) and separate relative checks for tiny nonzero results. Verify order independence and agreement with existing one-axis calls.
- [x] Test invalid lists, invalid records, scalars and nonfinite values. For [2,0,3], distinguish reducing [0,2] (no groups) from [0,1] (three empty groups). Test N = 1, output byte overflow after removing a zero extent and huge empty shapes without forming overflowing strides.
- [x] In checked and optimized builds inject wrong strides, reversed retained dimensions, averaged trial variances, the wrong sample divisor and lost compensation. Require each fault to fail a named check.
- [x] Profile [16,8,S] over [0,2] and [8,16,S] over [1,2] at S = 1,024 and 8,192 (1 and 8 MiB). Keep eight outputs. Separately vary output count to detect per-group allocations. Record peak extra bytes, allocation calls and median/range over at least five rotated timing batches per method. Require no input-sized temporary and no allocation per group.
- [x] Record [commands, compiler flags, hardware, error maxima, memory and timing results](../benchmarks/multi-axis-2.29.md). Apply the [decision criteria](plan-2.29.md#feasibility-decision) before committing to an API.

## Phase 2 API and implementation

- [x] Write the contract for axes, shapes, iteration order, errors, size limits, ownership and accuracy. Check FPC 3.2.2 overload and method-reference compatibility against existing consumers. Compare the API preview with all 3,480 [2.28 declarations](../docs/reference/api/public-api-2.28.0.json).
- [x] Implement the accepted scope in [AlgebraLib.NDArrays](../src/AlgebraLib.NDArrays.pas) with no new runtime dependencies. Add FPCUnit coverage, Example 65 and an output contract for per-channel centering and spread. Include a case where trial means differ.
- [x] Update the [array guide](../docs/guides/domains/algebra.md), [task index](../docs/guides/tasks.md), [examples](../examples/README.md), [capability inventory](../docs/reference/capabilities.md) and [library comparison](../docs/guides/topics/comparison.md) alongside the implementation.

## Phase 3 engineering evidence

- [x] Repeat reference, fault, timing and storage checks on Linux x86-64, Win64 and Win32. Compare existing single-axis behavior and performance with the baseline. Verify normal, optimized and checked suites, zero heap leaks, all examples, output contracts and clean Lazarus 4.8 consumers.
- [x] Publish reproducible measurements, numerical provenance and limitations. Integrate the targeted fault checks into release qualification and verify earlier version selection.

## Phase 4 release

- [x] Prepare the reviewed API snapshot, changelog, release notes, support matrix, package version and [evidence](../docs/releases/2.29.0/qualification.md).
- [x] Verify [hosted CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/52967779215), [extracted Linux and Windows archives](https://github.com/ikelaiah/mathlib-fp/actions/runs/52967771473), [checksums and offline documentation](https://github.com/ikelaiah/mathlib-fp/actions/runs/52970570949) on `95933809` before marking [PR #102](https://github.com/ikelaiah/mathlib-fp/pull/102) ready.
- [x] Follow [RELEASING.md](../RELEASING.md) through merge, [final CI on main](https://github.com/ikelaiah/mathlib-fp/actions/runs/52970823215), tagging `ed43ff27` and [stable publication](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.29.0). Verify [tagged qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/52971883554), [the published ZIP in a clean Lazarus profile](https://github.com/ikelaiah/mathlib-fp/actions/runs/52971919919), [deployment](https://github.com/ikelaiah/mathlib-fp/actions/runs/52971883497) and [both evidence bundles and live documentation](https://github.com/ikelaiah/mathlib-fp/actions/runs/52975158112).

Both source archives and the offline manual matched their SHA-256 files.
The README quick start and Examples 57–65 ran from both source archives
and GitHub's generated ZIP. The manual matched the independent build
across 12,244 entries. The tagged Windows FFT timing exceeded its advisory
threshold once. [Five repeat measurements](https://github.com/ikelaiah/mathlib-fp/actions/runs/52976117322)
passed, and three longer batches measured 1.39–1.47 times the baseline.
