# Reviewing 2.20.0

[PR #91](https://github.com/ikelaiah/mathlib-fp/pull/91) introduces a
bounded partial fit and a reusable transform in `MLLib.Analysis`.

- Compare the [2.19.0 snapshot](../../reference/api/public-api-2.19.0.json)
  with [2.20.0](../../reference/api/public-api-2.20.0.json). The additions
  comprise two exceptions, two records, ten fields and two class methods.
- Check [model ownership and solver limits](../../guides/domains/machine-learning.md#truncated-pca).
  Model copies share managed data. The fit uses local deterministic starts
  and preserves the caller’s random state. Tied directions may rotate.
- Review the [independent measurements](../../../benchmarks/truncated-pca-2.20.md)
  alongside the [numerical catalogue](numerical-evidence.json). The standard
  [performance contract](performance-evidence.json) retains the full PCA
  workloads for regression checks.
- Follow the [sensor workflow](workflow-qualification.md) and
  [qualification report](qualification.md). The [checklist](../../../tasks/todo-2.20.md)
  tracks release promotion and publication separately.
