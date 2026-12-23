# Reviewing 2.21.0

[PR #92](https://github.com/ikelaiah/mathlib-fp/pull/92) adds masked
corrections and batch processing to `TMultivariateKalmanFilter`.

- Compare the [2.20.0 snapshot](../../reference/api/public-api-2.20.0.json)
  with [2.21.0](../../reference/api/public-api-2.21.0.json). Five types,
  four fields and two methods are new.
- Review [timing and ownership](../../../tasks/spec-2.21.md#public-api).
  Results own independent snapshots. Assigning a snapshot record to another
  variable shares its managed fields. A separate successful prediction
  remains committed after a failed streaming correction.
- Check [joint Gaussian references](numerical-evidence-provenance.md)
  and [sensor recovery](workflow-qualification.md). A partial observation
  uses both axes of the selected measurement covariance.
- Review [batch and streaming memory](../../../benchmarks/masked-kalman-2.21.md)
  alongside the [performance contract](performance-evidence.json). The
  [qualification report](qualification.md) and [checklist](../../../tasks/todo-2.21.md)
  distinguish candidate evidence from publication.
