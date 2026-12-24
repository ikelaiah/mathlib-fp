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

- [ ] Finalize complete and masked calls, result ownership, failure policy and memory preflight.
- [ ] Implement smoothing in the state-space unit and retain bounded streaming state.
- [ ] Add FPCUnit coverage for fixtures, invalid inputs, singular predictions, aliasing and rollback.
- [ ] Check compatibility with existing filter and forecast callers and run the full suite.

## Phase 3. Engineering

- [ ] Add targeted mutations and measure integrated time, allocation and peak heap on Windows and Linux.
- [ ] Demonstrate filtering, forecasting and historical reconstruction during a sensor outage.
- [ ] Update engineering documentation, numerical evidence, capability inventory and examples.

## Release candidate and publication

- [ ] Align metadata, release notes and the additive API snapshot.
- [ ] Qualify clean archives on Windows and Linux and verify documentation and packages.
- [ ] After approval, merge, verify main, tag and publish from the tested commit.
- [ ] Verify downloads, checksums, tagged qualification and live documentation. Advance the roadmap.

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
