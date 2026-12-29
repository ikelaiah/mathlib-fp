# mathlib-fp 2.22.0 release candidate

**Fixed-interval Kalman smoothing** lets you revisit a recorded trajectory
after sensors recover. [Example 58](../../../examples/58_historical_trajectory.pas)
tracks a cart through two missed readings. At three seconds the filter
estimates 3.2625 m. With the reading at four seconds, the smoother revises
that earlier position to 4.0221 m and its standard deviation falls from
1.1713 m to 0.4165 m.

## Choosing a call

- Use `TMultivariateKalmanFilter.Smooth` for complete observations.
- Use `SmoothMasked` with the same Boolean masks as `ProcessMasked` for
  partial readings and outages. Hidden values are ignored.
- Call `SmoothingHistoryBytes` to estimate numeric history before a run.
  Allow extra space for temporary matrices, handles and allocator overhead.

Both queries return a `TKalmanSmoothingResult` containing time-ordered
`StateMeans` and independent marginal `StateCovariances`. Each observation
row follows one prediction. The last state agrees exactly with filtering.
The live filter remains unchanged, including when a query fails.

## Limits and compatibility

The dense linear Gaussian smoother stores history proportional to the
interval length and the square of the state dimension. A backward step
requires a positive definite predicted covariance. A failed solve raises
`EStateSpaceError` without returning a partial trajectory. Fixed-lag
streaming, imputation and parameter fitting remain outside this release.

Existing callers need no changes. The [API reference](../../reference/api/reference-2.22.0.md)
adds six declarations in one unit. See the [workflow](workflow-qualification.md),
[measurements](../../../benchmarks/kalman-smoothing-2.22.md) and
[qualification status](qualification.md). [2.21.0](../2.21.0/release-notes.md)
remains the published stable release.
