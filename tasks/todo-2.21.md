# 2.21.0 masked Kalman filtering checklist

## Phase 1. Feasibility

- [x] Freeze the [scope, timing, diagnostics and acceptance criteria](spec-2.21.md) before implementation.
- [ ] Generate independent joint Gaussian references and a reproducible offline Pascal fixture.
- [ ] Exercise reduced observations using the existing multivariate filter outside production.
- [ ] Check changing masks, correlated noise, prediction-only gaps, recovery and full-data parity.
- [ ] Check validation, atomicity, numerical errors and heap traces. Record results and a decision.
- [ ] Verify the change set preserves production code, API snapshots, package and release metadata.

## Phase 2. Public API and implementation

- [ ] Finalize mask and result types, ownership, diagnostics and failure policy.
- [ ] Implement opt-in step and batch calls with bounded working state.
- [ ] Test the public API against the fixtures, existing calls and rollback cases.

## Phase 3. Engineering qualification

- [ ] Add targeted mutations, a sensor-dropout example and performance and memory measurements.
- [ ] Update the engineering guides, capability inventory and numerical evidence.
- [ ] Verify Windows and Linux agreement and Win32 compatibility.

## Release candidate and publication

- [ ] Align version metadata, release documentation and API snapshots.
- [ ] Run clean-archive qualification and review the evidence.
- [ ] Promote, merge, verify main CI, publish and verify downloads.
