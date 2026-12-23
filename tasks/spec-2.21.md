# 2.21.0 Kalman filtering with missing observations

## Scope and decision

A position and velocity tracker receives three correlated sensor channels.
One can fail while the others keep reporting. Dropping the whole row loses
information, and filling an absent reading with zero changes the estimate.
An explicit mask should let the tracker follow the available readings,
advance across outages and resume corrections when sensors return.

The [roadmap](../docs/project/roadmap.md#kalman-filtering-with-missing-observations)
and [checklist](todo-2.21.md) define this additive extension to
`TMultivariateKalmanFilter`. Phase 1 verified the numerical contract with
a test adapter on Windows and Linux. Phase 2 integrates the two calls in
`TimeSeriesLib.StateSpace`. Preserve every released snapshot. Version 2.21.0 adds its own
[snapshot](../docs/reference/api/public-api-2.21.0.json). Exclude imputation, smoothing, nonlinear models, controls,
parameter fitting, new persistence formats and scalar API changes.

## Public API

`TKalmanObservationMask` is a dynamic array of Boolean.
`TKalmanObservationMasks` holds one such mask per measurement row.

```pascal
function UpdateMasked(const Measurement: TDoubleArray;
  const Mask: TKalmanObservationMask): TMaskedKalmanStep;
function ProcessMasked(const Measurements: IDenseDoubleMatrix;
  const Masks: TKalmanObservationMasks): TMaskedKalmanSeriesResult;
```

Each `TMaskedKalmanStep` pairs `ObservedIndices: TIntegerArray` with
`Values: TMultivariateKalmanStep`. Entry k of `Values.Innovation` and
row and column k of `Values.InnovationCovariance` belong to channel
`ObservedIndices[k]`. The covariance is `nil` when no channels are present.
`TMaskedKalmanSeriesResult` contains `Steps: TMaskedKalmanSteps`, a dynamic
array of these records in input order, and `LogLikelihood: Double`.

The filter borrows inputs for the call. Each step owns its arrays and
matrices independently of the filter, the inputs and other steps. Assigning
a result record to a second variable shares its managed fields under
normal Pascal assignment rules. A failed call preserves the filter state.
A separate `Predict` before a failed update remains committed.

## Behaviour

- A measurement and its Boolean mask have the full configured width m.
  True selects a finite value. Ignore the contents of unselected slots,
  including NaN and infinities. A nonfinite value never implies a mask.
  A batch of t rows requires exactly t masks of the same width.
- Preserve the [existing timing and ownership rules](../docs/guides/domains/time-series.md).
  A masked update corrects the current state without advancing time.
  Batch processing predicts once before each row, including the first.
  Explicit prediction followed by a masked update is the streaming equivalent.
  An empty batch of width m leaves the filter unchanged and contributes zero.
- For the ascending zero-based observed indices I, use the selected values,
  rows H[I,:] and principal covariance R[I,I], retaining correlations.
  Predict with A and Q as usual. With d observed channels, return the
  indices, d innovations v, d by d innovation covariance S, posterior
  mean and covariance, and the conditional log likelihood
  `-0.5 * (d * ln(2*pi) + ln(det(S)) + v' * solve(S,v))`.
  Batch diagnostics can have different widths per row. Sum the row
  contributions. Keep snapshots independent of subsequent filter changes.
- With no observed channels a correction is a no-op. Return the current
  state, empty indices and innovations, absent innovation covariance and
  exactly zero log likelihood. In a batch the predicted state is retained.
  With all channels present preserve existing results and validation.
- Reject invalid dimensions, nonfinite observed values, invalid covariances,
  failed innovation solves and nonfinite results with `EStateSpaceError`.
  No failed call may partially advance the state, even late in a batch.
  Keep the existing covariance checks, Cholesky solves, Joseph update and
  symmetry restoration. Do not introduce jitter or an explicit inverse.
- Keep only configuration and current state between calls. For n state
  variables, observation selection needs O(d*n + d²) additional storage
  plus indices. Each requested diagnostic snapshot uses O(n² + d²) space.
  Preserve existing entry points.

## Independent evidence

Use Python standard-library rational arithmetic to construct the joint
distribution of latent states and selected observations. For each prefix,
condition on all available readings with exact elimination. Compute
innovations from the distribution before appending the current readings.
Compute each likelihood increment from the difference of joint log
densities using at least 60 decimal digits for logarithms. Emit binary64
reference values in a deterministic Pascal include with an offline
`--check` mode. No Pascal output may seed expected values.

The Pascal feasibility program selects a reduced observation model and
uses the existing filter through its public API. Reconstructing a filter
to change dimensions is acceptable for this experiment. Production should
reuse the correction machinery and avoid repeated configuration validation.
The experiment establishes accuracy and semantics only.

## Phase 1 acceptance criteria

1. Exercise all eight masks for three channels, changing subsets, a
   noncontiguous correlated pair, consecutive all-missing rows, restoration
   of all channels, a full-data control and a direct update without prediction.
2. Compare every mean, covariance, innovation, innovation covariance,
   row likelihood and cumulative likelihood with the independent reference.
   Require finite results and absolute error at most
   `1e-11 * max(1, abs(reference))`. Check channel order and diagnostic
   dimensions exactly. Require symmetry and positive semidefiniteness
   within 1e-11 for the two-state fixture.
3. Compare the all-present path with the original batch and streaming
   calls. Verify exact prediction-only and no-op semantics, zero missing
   likelihood, ignored placeholders and recovery after the outage.
   Show that discarding the selected noise correlation changes the result.
4. Reject invalid row counts, mask widths, observed nonfinite values and
   invalid covariance. Check failure atomicity and a zero-row batch.
5. Regenerate the fixture twice, verify freshness and run checked and
   optimized Win64 builds with FPC 3.2.2. Require zero unfreed heap blocks
   in the checked run. Exercise Win32 if available. Record platform limits.
   Linux qualification and public API parity remain integration gates.

Keep generated executables, units and logs under `build-temp/kalman221/`.
Record commands, maximum errors and the integration decision in the
[checklist](todo-2.21.md).
