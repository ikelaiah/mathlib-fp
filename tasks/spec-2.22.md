# 2.22.0 fixed-interval Kalman smoothing

## Objective and scope

A tracker loses all readings for two samples. The online filter can only
predict through the gap. Once sensors return, an offline analysis can use
those later measurements to revise earlier positions and uncertainties.
Implement the [roadmap workflow](../docs/project/roadmap.md#fixed-interval-state-smoothing)
for the dense multivariate linear Gaussian model, with complete or explicitly
masked readings. Return state means and marginal covariances in time order.

Keep filtering and forecasting unchanged. Exclude imputation, fixed-lag
streaming, nonlinear models, EM, parameter fitting, persistence and scalar
API changes. Phase 1 used only test and benchmark code. Phase 2 integrates
the validated backward pass in `TimeSeriesLib.StateSpace`.

## Public API

Call these methods on an initialized `TMultivariateKalmanFilter`.

```pascal
function Smooth(const Measurements: IDenseDoubleMatrix): TKalmanSmoothingResult;
function SmoothMasked(const Measurements: IDenseDoubleMatrix;
  const Masks: TKalmanObservationMasks): TKalmanSmoothingResult;
function SmoothingHistoryBytes(const StepCount: SizeInt): SizeInt;
```

For T measurement rows of the configured width and n state components,
`TKalmanSmoothingResult.StateMeans` is a T by n `IDenseDoubleMatrix`.
`StateCovariances` is a `TDenseDoubleMatrixArray` of T independent n by n
matrices, including the terminal filtered covariance when T is positive.
An empty result has a zero-row matrix with n columns. Assigning a result
record shares its managed fields under normal Pascal assignment rules.
Inputs are borrowed for the call. No likelihood or innovations are returned.

`SmoothingHistoryBytes(T)` returns zero for T = 0, otherwise
`(2*T-1) * (n+n*n) * SizeOf(Double)`. Negative or unrepresentable sizes
and an uninitialized filter raise `EStateSpaceError`. Both queries perform
this check before allocating history. Callers can compare the estimate
with their budget first. It does not reserve memory.

## Interval contract

- Start from the supplied filter state. Predict before every row, including
  the first. Return one state per row, excluding the initial prior. The
  output at row k conditions on every observed value in the interval.
- Inherit the [2.21 mask rules](spec-2.21.md#behaviour). Select the joint
  noise submatrix, ignore hidden placeholders and predict through outages.
  An entirely missing interval has the forward prediction trajectory.
  Complete observations and all-true masks must agree.
- Treat smoothing as a query. Preserve the caller's filter and inputs on
  success and failure. Return independent snapshots without cross-row or
  filter aliases. No history persists in the live filter.
- An empty interval returns no states. A single row and the last row of
  any nonempty interval copy the filtered moments exactly. Neither needs
  a backward solve. Reject invalid shapes, nonfinite observed data,
  nonfinite results or a failed required solve with `EStateSpaceError`.
  Never return a partial trajectory.

## Numerical design

Use the existing prediction and Joseph correction. For each k from T-2
down to zero, let `f` denote filtered moments at k, `p` the prediction at
k+1 before correction and `s` the smoothed moments at k+1. A is the
transition matrix. Solve for the transpose of the Rauch-Tung-Striebel gain.

```text
P_p J' = A P_f
m_k = m_f + J (m_s - m_p)
P_k = P_f + J (P_s - P_p) J'
```

Use a Cholesky solve. Restore symmetry only for roundoff. Reject a singular
predicted covariance required by the backward pass. Never invert, add jitter
or clip eigenvalues. A singular final filtered covariance alone is valid.

Store filtered states and the next predictions needed for the sweep.
Overwrite consumed filtered slots with the output. Discard innovations,
gains and sensor selections after use. For T rows and n state components
the history holds at most `T + max(0,T-1)` mean/covariance pairs. Report
the binary64 payload before allocation, with checked arithmetic, separately
from handles, allocator overhead and temporary workspaces. Budget
O(T n²) retained numeric storage and O(T n³) backward work. Measure peak
heap independently.

## Phase 1 acceptance criteria

1. Reuse the 2.21 two-state, three-sensor model and rational joint moment
   builder. Condition the full latent trajectory on all selected readings
   in one elimination, independently of RTS and Pascal. Verify against a
   hand-solvable model, forward terminal moments and repeated generation.
   Emit deterministic binary64 Pascal data in `tests/KalmanSmoothingFixtures.inc`.
2. Run `benchmarks/KalmanSmoothingFeasibility.lpr` against the current
   public filter. Cover all eight masks, correlated nonadjacent channels,
   consecutive gaps, recovery, complete data, leading and trailing gaps,
   wholly absent readings and zero/one row. Changing hidden placeholders
   must have no effect. Show a later reading revises a gap estimate.
3. Check every smoothed mean and covariance element for finiteness and
   absolute error at most `1e-11 * max(1, abs(reference))`. Require symmetry
   within `1e-11` and minimum eigenvalue at least `-1e-11` for both the
   smoothed covariance and filtered minus smoothed covariance on these
   fixtures. Check exact terminal parity, singular solve failure and
   unchanged caller state on success and late failure.
4. Run checked and optimized FPC 3.2.2 builds on Win64, plus Win32 where
   available. Require zero unfreed blocks under heap tracing. In fresh
   optimized processes measure peak Pascal heap for 1,000 and 10,000
   rows of the repeating dropout sequence. Require at most 11-fold growth
   for ten times the rows. Record the payload and measurement boundaries.
5. Repeat on Linux x86-64 before production integration. Record maximum
   errors, memory results, limitations and decision in the
   [checklist](todo-2.22.md). Keep `src/`, CI, public snapshots, packages
   and version metadata unchanged during local feasibility.

## Reproduction

From the repository root use Python 3.11+ with its standard library and
Free Pascal. Omit `--check` to regenerate. Use fresh build directories.

```powershell
python tools/test_kalman_smoothing_reference.py
python tools/generate_kalman_smoothing_reference.py --check
$out = 'build-temp/smoothing222/checked'
New-Item -ItemType Directory -Force -Path $out | Out-Null
fpc -B -FcUTF8 -Fusrc -Fitests "-FU$out" "-FE$out" -Ci -Cr -Co -Ct -Sa -gh -gl benchmarks/KalmanSmoothingFeasibility.lpr
& "$out/KalmanSmoothingFeasibility.exe"
```

For the optimized build use `-O3` in place of the check and trace flags.
Run the executable without arguments for accuracy and separately with
`1000` and `10000` for heap measurements. Use the repository's Pascal
naming and existing dense matrix operations. For the public API, compile
`tests/TestRunner.lpr` with the same flags and run the executable with
`--suite=TTestKalmanSmoothing --format=plain`, or `-a` for all suites.
