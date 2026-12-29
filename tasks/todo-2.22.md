# 2.22.0 fixed-interval Kalman smoothing checklist

## Phase 1. Feasibility

- [x] Define the [interval contract and acceptance criteria](spec-2.22.md) before implementation.
- [x] Test exact joint conditioning, generate independent fixtures twice and check freshness.
- [x] Exercise a test-only backward pass over the released multivariate filter.
- [x] Verify numerical budgets, covariance properties, terminal parity, mask semantics and failure behavior.
- [x] Run checked and optimized Windows builds, check leaks and measure history growth.
- [x] Confirm that production, public snapshots, packages and version metadata are unchanged.
- [x] Repeat on [Linux x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/51471939193/job/159063034441) and compare results against all [Phase 1 gates](spec-2.22.md#phase-1-acceptance-criteria) before integration.

## Phase 2. Public API and implementation

- [x] Finalize the [complete and masked calls, ownership, failure policy and memory preflight](spec-2.22.md#public-api).
- [x] Implement [smoothing](../src/TimeSeriesLib.StateSpace.pas) without adding history to the streaming filter.
- [x] Add [FPCUnit coverage](../tests/TestKalmanSmoothing.pas) for fixtures, invalid inputs, singular predictions, aliasing and rollback.
- [x] Check compatibility with existing filter and forecast callers and run the full suite.

## Phase 3. Engineering

- [x] Detect [17 targeted faults](../tools/check_kalman_smoothing_mutations.py) and measure [time, allocation and peak heap](../benchmarks/kalman-smoothing-2.22.md) on Win64 and Linux x86-64.
- [x] Demonstrate filtering, forecasting and historical reconstruction in [Example 58](../examples/58_historical_trajectory.pas).
- [x] Update the [backward equations](../docs/guides/domains/applied-numerics.md#fixed-interval-backward-pass), [workflow guide](../docs/guides/domains/time-series.md#reconstructing-a-carts-path), numerical evidence, [capability inventory](../docs/reference/capabilities.json) and example output checks.

## Release candidate and publication

- [x] Align candidate metadata, [release notes](../docs/releases/2.22.0/release-notes.md) and the [additive API snapshot](../docs/reference/api/public-api-2.22.0.json).
- [x] Record [local Linux checks](../docs/releases/2.22.0/qualification.md#local-linux-checks) for the [release plan](plan-2.22.md).
- [x] Qualify [907e0e9](../docs/releases/2.22.0/qualification.md#candidate-results) from clean archives. [183 Linux and 184 Windows checks](https://github.com/ikelaiah/mathlib-fp/actions/runs/52454669949) passed.
- [x] [Verify the evidence and documentation ZIPs](../docs/releases/2.22.0/qualification.md#artifact-verification), run Example 58 through a clean Win64 Lazarus profile and review the [FFT advisory](../docs/releases/2.22.0/qualification.md#windows-fft-timing-review).
- [x] Mark [PR #93](https://github.com/ikelaiah/mathlib-fp/pull/93) ready for review, prepare stable metadata and leave [2.23.0 scope open](https://github.com/ikelaiah/mathlib-fp/blob/v2.22.0/docs/project/roadmap.md#next-release-2230--scope-under-review).
- [x] Confirm publication on 2026-12-29 and [2.21.x support through 2027-06-29](../SECURITY.md#security-support-window).
- [x] Merge as `34b8a6c`, verify [main CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/52474186504) and publish [v2.22.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.22.0) from that commit.
- [x] Verify all six downloads, [tag qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/52475408284), [both evidence bundles](https://github.com/ikelaiah/mathlib-fp/actions/runs/52477523958) and the [live documentation and package consumer](https://github.com/ikelaiah/mathlib-fp/actions/runs/52476263637).

## Phase 1 feasibility results

**All five gates passed. Proceed to public API design.** The
[test program](../benchmarks/KalmanSmoothingFeasibility.lpr) uses the
released filter and a Cholesky solve per backward step. These results
apply to a two-state, three-channel tracker. They do not qualify a public
API or establish a general memory limit.

The [generator](../tools/generate_kalman_smoothing_reference.py) conditions
all latent states together using rational arithmetic. Python 3.13.5 on
Windows and 3.12.3 on Linux each generated the same
[28 reference states](../tests/KalmanSmoothingFixtures.inc) twice
with SHA-256 `f730e05f84afc72a04e28550ff199f30ad39a95dbbb5db49935ec42617aa33c7`.
Freshness, the [six smoothing tests](../tools/test_kalman_smoothing_reference.py)
and all five existing masked-reference tests passed. A forward-only control
failed on the first dropout trajectory mean, as expected.

| FPC 3.2.2 build | Max absolute mean error | Max absolute covariance error | Max scaled error |
| --- | ---: | ---: | ---: |
| Win64 checked | 9.215e-15 | 3.331e-16 | 9.215e-15 |
| Win64 optimized | 9.215e-15 | 3.331e-16 | 9.215e-15 |
| Win32 checked with `-O2` | 7.105e-15 | 5.551e-16 | 3.664e-15 |
| Linux x86-64 checked | 9.215e-15 | 3.331e-16 | 9.215e-15 |
| Linux x86-64 optimized | 9.215e-15 | 3.331e-16 | 9.215e-15 |

All three checked runs reported zero unfreed heap blocks. All five builds
passed the `1e-11` error, symmetry and eigenvalue checks. Complete and
all-present paths agreed exactly, as did the final filtered and smoothed
states. Replacing hidden readings with NaN or either infinity had no
effect. Empty, single, leading and trailing gap and all-missing intervals
passed. A singular prediction was accepted for a single row and rejected
when needed for a solve. Both that failure and a nonfinite final reading
left the caller's state unchanged.

At zero-based dropout row 8, the last reading revised the position from
6.35177335 to 7.32872066 and reduced its variance from 0.61417601 to
0.14070742. The smoothed covariance and the reduction from the filtered
covariance were positive semidefinite within the specified tolerance.

| Rows | Numeric history bytes | Additional peak bytes | Retained output bytes |
| ---: | ---: | ---: | ---: |
| 1,000 | 95,952 | 677,216 | 336,064 |
| 10,000 | 959,952 | 6,725,216 | 3,360,064 |

The optimized Win64 and Linux x86-64 runs reported identical byte counts.
Each measurement used a fresh process with prebuilt inputs and filter.
Peak and retained bytes are Pascal heap usage above
that baseline. Numeric history counts only the `2T-1` mean and covariance
pairs. Actual peak includes matrix storage overhead and temporary objects.
Peak grew 9.93 times for ten times the rows, below the 11-fold limit.
Size checks rejected overflow before allocation.

The existing Win64 suite passed all 1,133 tests with runtime checks and
zero unfreed blocks. The compiler reported five existing managed-result
warnings in `TestNumericalModelling.pas`. The standalone prototype compiled
without warnings. Documentation, API decisions, numerical evidence and
Ruff checks passed.

Follow the [reproduction commands](spec-2.22.md#reproduction) for each
build. Use the i386 compiler with the checked flags plus `-O2` for Win32.
The [Linux workflow](../.github/workflows/kalman-smoothing.yml) on
[draft PR #93](https://github.com/ikelaiah/mathlib-fp/pull/93) ran the
same checks at [4081366](https://github.com/ikelaiah/mathlib-fp/commit/4081366b3c1fa4b93942662263275dbffb788558).
The `kalman-smoothing-linux` artifact contains both numerical logs, the
checked heap trace and both optimized memory measurements.

## Phase 2 integration results

`Smooth` and `SmoothMasked` reuse the current prediction and Joseph
correction routines. Each backward step uses one Cholesky factorization
for the gain. The caller keeps the initial filter and receives independent
rows. [History preflight](../docs/guides/domains/time-series.md#fixed-interval-kalman-smoothing)
reports the numeric payload. Tests cover the largest representable interval
and reject the next size without allocating it.

All nine public tests passed with FPC 3.2.2 on checked Win32 and on checked
and optimized Win64. Both Win64 profiles passed all 1,142 tests. The checked
Win32 smoothing run and full Win64 run reported zero unfreed blocks.
All 13 existing masked-filter mutations were detected. The
[Linux workflow](../.github/workflows/kalman-smoothing.yml) also runs the
public suite in both profiles and checks its heap trace separately.

All 28 fixture states met the Phase 1 budgets. Complete and all-present
queries agreed exactly, and the final moments matched forward filtering.
Tests verified input and result ownership, a one-dimensional random walk,
invalid masks, a late nonfinite reading, prediction overflow and a singular
backward solve. Failed assignments preserved the preceding result.

Comparing current interfaces to the 2.21.0 snapshot preserved all 3,412
declaration identities, including all 131 compatibility entries. The six
additions are three methods, one result type and two fields. The release
snapshot remains frozen until candidate preparation.

## Phase 3 engineering results

On Win64 and [Linux x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/51678585351/job/159748190390)
the unmodified control passed. Each isolated fault produced one assertion
failure in its selected test. The 17 cases cover backward indexing and
gain construction, residuals, covariance propagation, masks, complete
channels, snapshot ownership, terminal parity, failed calls and history
size limits. The 2.22.0 qualification path now runs the independent
reference tests, fixture check and smoothing mutations.

The [Win64](../benchmarks/kalman-smoothing-win64-2.22.json) and
[Linux](../benchmarks/kalman-smoothing-linux-2.22.json) reports matched on
the sampled means and covariances and on peak and retained bytes in all
ten cases. Allocation counts differed by platform. At 10,000 rows with
dropouts, smoothing used 6,165,248 additional peak bytes and retained
2,800,288 bytes. Median time per row was 23.668 microseconds on Win64 and
10.729 on Linux. See the [method and reproduction commands](../benchmarks/kalman-smoothing-2.22.md#reproduction).

The cart example passed its output contract with zero unfreed blocks on
checked Win32 and Win64. At three seconds the later reading revised the
position estimate from 3.2625 m to 4.0221 m and reduced the standard
deviation from 1.1713 m to 0.4165 m. The full checked Win64 suite passed
all 1,142 tests with zero unfreed blocks. The spectral and wavelet/DCT
runners also passed using the shared allocation counter.
