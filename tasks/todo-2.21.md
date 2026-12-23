# 2.21.0 masked Kalman filtering checklist

## Phase 1. Feasibility

- [x] Freeze the [scope, timing, diagnostics and acceptance criteria](spec-2.21.md) before implementation.
- [x] Generate independent joint Gaussian references and a reproducible offline Pascal fixture.
- [x] Exercise reduced observations using the existing multivariate filter outside production.
- [x] Check changing masks, correlated noise, prediction-only gaps, recovery and full-data parity.
- [x] Check validation, atomicity, numerical errors and heap traces. Record results and a decision.
- [x] Repeat the [feasibility checks on Linux x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/51316065702/job/158527157565) and compare all six error maxima with Windows.
- [x] Verify the change set preserves production code, API snapshots, package and release metadata.

## Phase 2. Public API and implementation

- [x] Finalize mask and result types, ownership, diagnostics and failure policy.
- [x] Implement opt-in step and batch calls with bounded working state.
- [x] Test the public API against the fixtures, existing calls and rollback cases.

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
tracker. The experiment rebuilt a smaller filter for each partial
observation. Phase 2 shares the existing correction routine. The experiment passed all
five [acceptance criteria](spec-2.21.md#phase-1-acceptance-criteria)
on the tested platforms. The following error table describes the adapter only.

The [generator](../tools/generate_masked_kalman_reference.py) produced
[21 reference steps](../tests/MaskedKalmanFixtures.inc) using standard-library
fractions and 70-digit decimal logarithms. Python 3.12.3 on Linux and
3.13.5 on Windows each reproduced the same fixture twice. All five
[reference tests](../tools/test_masked_kalman_reference.py) passed,
including analytic correlated and repeated observations.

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

### Cross-platform comparison

[PR #92](https://github.com/ikelaiah/mathlib-fp/pull/92) ran the
[Linux workflow](../.github/workflows/masked-kalman.yml) on Ubuntu 24.04
at [9f3428d](https://github.com/ikelaiah/mathlib-fp/commit/9f3428d4b08cf45297211f4cf0debb86a5209cbd).
The [job log](https://github.com/ikelaiah/mathlib-fp/actions/runs/51316065702/job/158527157565)
records the per-build errors and the shared fixture SHA-256
`81dae240f1cb2a6972aff9e19b141f997c5e6c8a0219d021c191250374b4d77f`.

With FPC 3.2.2, both x86-64 platforms passed checked and optimized
builds. Both checked heap traces reported zero unfreed blocks. Win32
passed a checked optimized build. The existing 1,124-test suite also
passed in [Linux CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/51316065539/job/158527158591)
and a separate Win64 `-O2` build. The table rounds maximum scaled errors
upward. The limit is 1e-11 per entry.

| Quantity | Linux x86-64 | Win64 | Win32 |
| --- | ---: | ---: | ---: |
| State mean | 1.01e-14 | 1.01e-14 | 3.50e-15 |
| State covariance | 5.56e-17 | 5.56e-17 | 5.56e-17 |
| Innovation | 1.32e-14 | 1.32e-14 | 3.78e-15 |
| Innovation covariance | 1.12e-16 | 1.12e-16 | 1.12e-16 |
| Row log likelihood | 1.07e-15 | 1.07e-15 | 1.20e-15 |
| Cumulative log likelihood | 2.14e-16 | 2.86e-16 | 1.80e-16 |

Checked and optimized maxima agreed on each x86-64 host. Only the
cumulative likelihood maximum differed between Linux and Win64.
All builds passed the exact all-present comparisons with their own
unmasked filter. Cross-platform comparisons use the numerical bound.

The largest absolute likelihood difference was 1.46e-11 rounded up.
The full-data control reaches a cumulative magnitude above 116,000.
The [predefined bound](spec-2.21.md#phase-1-acceptance-criteria) scales
by the larger of one and the reference magnitude.

## Phase 2 results

**Proceed to engineering qualification.** The [public API](spec-2.21.md#public-api)
adds `UpdateMasked` and `ProcessMasked` to the multivariate filter. Both
use the same Cholesky solves and Joseph update as complete observations.
No filter history is retained. Batch output owns a snapshot per row.

The [nine public API tests](../tests/TestMaskedKalman.pas) passed with
FPC 3.2.2 in the full 1,133-test suite on checked Win64, optimized Win64
(`-O3`) and Win32 (`-O2 -gl`). The checked Win64 run reported zero
unfreed blocks. A separate checked Win32 build also passed the nine tests.

- All 21 independent steps met the scaled 1e-11 bound. Full observations
  agreed exactly with existing calls. Changing masks, ignored nonfinite
  placeholders, prediction-only gaps and recovery matched the fixtures.
- Modifying inputs or snapshots left the filter and other rows intact.
  Copied filters advanced independently. A zero-row batch preserved state.
- Invalid dimensions, observed NaN or infinity, an ill-conditioned
  innovation solve and likelihood overflow preserved the starting state.
  Win32 exposed an overflow on the third contribution after two finite
  rows. Checking the sum before addition now raises `EStateSpaceError`
  and rolls back the whole batch.
- A temporary API preview retained all 3,401 declarations from 2.20.0
  and added 11 across five types, four fields and two methods in one unit.
  The released snapshots and version metadata remain unchanged.
- The five Python reference tests, fixture freshness, API decisions,
  numerical evidence and documentation checks passed.

## Reproduction

To run the public tests on Windows, build from the repository root in a
fresh directory. Use `-a` in place of the suite selector for all tests.

```powershell
$out = 'build-temp/kalman221/public'
New-Item -ItemType Directory -Force -Path $out | Out-Null
fpc -B -FcUTF8 -Fusrc "-FU$out" "-FE$out" -Ci -Cr -Co -Ct -Sa -gl -gh tests/TestRunner.lpr
& "$out/TestRunner.exe" --suite=TTestMaskedKalman --format=plain
```


For Linux x86-64, run the [workflow commands](../.github/workflows/masked-kalman.yml)
from the repository root. The `masked-kalman-linux` artifact contains
the checked and optimized logs and checked heap trace.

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
