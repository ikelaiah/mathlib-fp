# 2.21.0 masked Kalman filtering checklist

## Phase 1. Feasibility

- [x] Freeze the [scope, timing, diagnostics and acceptance criteria](spec-2.21.md) before implementation.
- [x] Generate independent joint Gaussian references and a reproducible offline Pascal fixture.
- [x] Exercise reduced observations using the existing multivariate filter outside production.
- [x] Check changing masks, correlated noise, prediction-only gaps, recovery and full-data parity.
- [x] Check validation, atomicity, numerical errors and heap traces. Record results and a decision.
- [x] Verify the change set preserves production code, API snapshots, package and release metadata.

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

## Phase 1 results

**Proceed to public API design.** The [standalone adapter](../benchmarks/MaskedKalmanFeasibility.lpr)
matched independent joint conditioning for this two-state, three-channel
tracker. Partial observations currently require creating a smaller filter
and resetting the full state in the experiment. The production design
should share the existing correction routine. These runs establish
numerical feasibility on Windows. Linux, performance, production error
handling and allocation bounds remain open.

The [generator](../tools/generate_masked_kalman_reference.py) produced
[21 reference steps](../tests/MaskedKalmanFixtures.inc) using Python 3.13
standard-library fractions and 70-digit decimal logarithms. Two runs
produced byte-identical output. All five [reference tests](../tools/test_masked_kalman_reference.py)
passed, including analytic correlated and repeated observations.

- Ten dropout rows exercise all eight masks. Repeating with NaN and
  positive and negative infinity in hidden slots also passed. Each of
  two consecutive outages preserved the prediction and contributed zero.
  Restoring all sensors reduced predicted position variance from
  0.93283997 to 0.15608116.
- Ten all-present rows use the same inputs, treating even the large finite
  placeholders as real observations. Streaming and batch means,
  covariances, innovations and total likelihood matched the original
  batch call exactly on the tested builds.
- A direct update selected channels 0 and 2 without prediction.
  Removing their noise correlation changed the position by 0.00230550.
  Bad dimensions, observed NaN and infinity, and indefinite measurement
  covariance were rejected. Failed batches preserved the original state.
  A zero-row batch returned zero likelihood without advancing time.

FPC 3.2.2 passed checked and optimized Win64 and checked optimized Win32.
The checked Win64 heap trace reported zero unfreed blocks. All 1,124
existing tests also passed in a separate Win64 -O2 build. The table
rounds maximum scaled errors upward. The limit is 1e-11 per entry.

| Quantity | Win64, both builds | Win32 |
| --- | ---: | ---: |
| State mean | 1.01e-14 | 3.50e-15 |
| State covariance | 5.56e-17 | 5.56e-17 |
| Innovation | 1.32e-14 | 3.78e-15 |
| Innovation covariance | 1.12e-16 | 1.12e-16 |
| Row log likelihood | 1.07e-15 | 1.20e-15 |
| Cumulative log likelihood | 2.86e-16 | 1.80e-16 |

The largest absolute likelihood difference was 1.46e-11 rounded up.
The full-data control reaches a cumulative magnitude above 116,000.
The [predefined bound](spec-2.21.md#phase-1-acceptance-criteria) scales
by the larger of one and the reference magnitude.

## Reproduction

From the repository root in PowerShell, use the Win64 compiler on PATH.
Omit `--check` to regenerate the fixture. Use a fresh output directory for
each build.

```powershell
python tools/test_masked_kalman_reference.py
python tools/generate_masked_kalman_reference.py --check
$out = 'build-temp/kalman221/checked'
New-Item -ItemType Directory -Force -Path $out | Out-Null
fpc -B -FcUTF8 -Fusrc -Fitests "-FU$out" "-FE$out" -Ci -Cr -Co -Ct -Sa -gh -gl benchmarks/MaskedKalmanFeasibility.lpr
& "$out/MaskedKalmanFeasibility.exe"
```

For optimized Win64 replace the check and trace flags with `-O3`.
For Win32 use the i386 compiler and `-O2 -Ci -Cr -Co -Sa -gl`.
Require `Masked Kalman feasibility: PASS` and a zero exit code.
