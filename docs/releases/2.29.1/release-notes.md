# mathlib-fp 2.29.1 release candidate

## Small gamma and chi-squared probabilities

For a chi-squared statistic of 100 with two degrees of freedom, 2.29.0
returned zero. The upper tail is about 1.92875 × 10⁻²². This patch returns
that value from `TProbabilityKit.ChiSquaredSurvival` and from the
[contingency test](workflow-qualification.md). It also corrects
`TProbabilityKit.GammaSurvival`, including small shapes for which the
lower tail rounds to one.

Existing calls and result records keep the [2.29.0 API](../../reference/api/reference-2.29.0.md).
Programs that test for an exact zero may now observe a small positive
value. Keep the default `ADecimals = -1` and use scientific notation as in
[Example 7](../../../examples/07_probability.pas). Rounding to a fixed
number of decimal places can still erase the tail.

This patch retains the existing input validation, iteration limit and
`Double` range. It adds no log-probability API. See the
[accuracy checks](numerical-evidence-provenance.md) and
[qualification procedure](qualification.md).
