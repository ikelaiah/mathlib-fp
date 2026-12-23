# mathlib-fp 2.21.0 release candidate

A missing velocity reading no longer forces a tracker to discard the
position readings in the same row. The dense multivariate Kalman filter
accepts a Boolean mask for each observation. The two new calls are opt-in.
The published stable release remains [2.20.0](../2.20.0/release-notes.md).

## Choosing a call

- Use `UpdateMasked` to correct the current state. For streaming data,
  call `Predict` before each new time step. With every channel missing,
  correction leaves the state unchanged.
- Use `ProcessMasked` to predict before each matrix row, including the
  first. Missing rows keep the prediction and contribute zero likelihood.
  Each row has its own state, covariance and innovation diagnostics.
  If a row fails, the filter rolls back the whole batch.

Pass full-width readings and masks. A true flag requires a finite reading.
The selected sensors retain their noise correlations. Map the compact
innovations back to the original channels using `ObservedIndices`.
[Example 57](workflow-qualification.md) follows a two-step outage and
shows how position uncertainty changes when sensors recover.

## Compatibility and limits

The [API reference](../../reference/api/reference-2.21.0.md) retains all
3,401 published declarations and adds 11 in `TimeSeriesLib.StateSpace`.
No new dependency, compiler option or migration is required. The shared
multivariate correction now rejects nonfinite innovations, posterior values
and row likelihoods with `EStateSpaceError`. The scalar API is unchanged.

Missing observations require explicit masks. The model is linear,
time-invariant and Gaussian. It does not impute readings, smooth earlier
states or estimate parameters. For long runs with no history requirement,
stream the observations to avoid retaining every snapshot.

See the [guide](../../guides/domains/time-series.md#missing-observations),
[performance measurements](../../../benchmarks/masked-kalman-2.21.md)
and [qualification report](qualification.md).
