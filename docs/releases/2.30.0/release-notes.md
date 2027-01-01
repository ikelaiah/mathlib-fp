# mathlib-fp 2.30.0 release candidate

Use `TProbabilityKit.GammaLogSurvival` and `ChiSquaredLogSurvival` to report
natural log probabilities directly. [Example 7](../../../examples/07_probability.pas)
distinguishes two contingency tables even when both ordinary p-values
round to zero. The answers are −800 and −1000.

The [guide](../../guides/domains/probability.md#report-log-probabilities)
explains rate scaling, parameter errors and numerical limits. Existing
ordinary functions and inference records are unchanged. See the
[API](../../reference/api/reference-2.30.0.md), [qualification](qualification.md)
and [vector study](../../../benchmarks/vector-2.30.md). Vector measurements
are exploratory. There is no new runtime dependency.
