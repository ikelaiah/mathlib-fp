# Direct log upper tails for 2.30

[The reporting example](../docs/project/roadmap.md#a-p-value-that-disappears)
needs the natural logarithm of a survival probability after binary64
underflow. Keep the statistic and degrees of freedom in the existing
contingency record. Add two static, unrounded scalar functions to
`TProbabilityKit` in `ProbabilityLib.Distributions`.

- `GammaLogSurvival(const X, Alpha, Beta: Double): Double` returns
  ln Q(Alpha, Beta × X). Beta is **rate**.
- `ChiSquaredLogSurvival(const X: Double; DF: Integer): Double` returns
  ln Q(DF/2, X/2). Odd degrees use real division.

Q is the [regularized upper incomplete gamma](https://dlmf.nist.gov/8.2).
Reuse the existing [series](https://dlmf.nist.gov/8.7) and
[continued fraction](https://dlmf.nist.gov/8.9). No new runtime dependencies,
state, returned storage, indexing or mutations. Use constant stack space and
keep the 10,000 iteration limit. Validate finite X and positive finite shape
and rate or positive DF before returning zero for X ≤ 0. Raise
`EProbabilityError` for invalid parameters, a positive scaled argument
outside binary64 range, nonconvergence or invalid numerical results.
Do not compute ln of the rounded ordinary result. Existing methods,
decimal rounding and inference records retain their contracts.

Require finite nonpositive results, absolute log error ≤ 2e-11 on the
reference grid, ordered −800 and −1000, and agreement within 2e-11
with ln of a normal ordinary tail. Include small shapes, points around
the switch, rate scaling and near-one tails. Log results can round to zero
when the lower tail is too small. Outside the grid no uniform absolute
error is promised. Test Linux x86-64 and Windows x86-64 and i386 with FPC
3.2.2 in checked and optimized modes. Keep the ordinary-tail regression
grid. Inverse tails, other distributions and survival modelling are deferred.
