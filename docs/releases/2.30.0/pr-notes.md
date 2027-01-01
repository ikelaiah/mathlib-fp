# Reviewing the 2.30.0 candidate

- Compare the [two new declarations](../../reference/api/reference-2.30.0.md)
  with the [prior snapshot](../../reference/api/public-api-2.29.0.json).
  Review the [contract](../../../tasks/spec-2.30.md) and check the
  [contingency workflow](workflow-qualification.md).
- Inspect the [small-shape and fraction branches](../../../src/ProbabilityLib.Distributions.pas).
  Verify that the ordinary [2.29.1 tail budget](../2.29.1/numerical-evidence-provenance.md)
  still passes. Run both [reference sweeps](numerical-evidence-provenance.md).
- Review the [measurement protocol](../../../benchmarks/competitive.md)
  separately from release qualification. No direct MtxVec results are claimed.
- Track outstanding checks in the [release checklist](../../../tasks/todo-2.30.md).
