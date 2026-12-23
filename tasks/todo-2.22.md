# 2.22.0 fixed-interval Kalman smoothing checklist

## Phase 1. Feasibility

- [x] Define the [interval contract and acceptance criteria](spec-2.22.md) before implementation.
- [ ] Test exact joint conditioning, generate independent fixtures twice and check freshness.
- [ ] Exercise a test-only backward pass over the released multivariate filter.
- [ ] Verify numerical budgets, covariance properties, terminal parity, mask semantics and failure behavior.
- [ ] Run checked and optimized Windows builds, check leaks and measure history growth.
- [ ] Confirm that production, public snapshots, packages and version metadata are unchanged.
- [ ] Repeat on Linux x86-64 and compare results against all [Phase 1 gates](spec-2.22.md#phase-1-acceptance-criteria) before integration.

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
