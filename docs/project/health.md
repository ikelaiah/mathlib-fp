# Release maintenance view

Counts for 2.22.0. The development branch also contains
[Example 59](../../examples/59_polyphase_resampling.pas) and the
[2.23.0 resampling API](../guides/domains/engineering.md#filtered-sample-rate-conversion).
They are excluded from the released counts below.

Counts describe the current source/API and curated capability inventory.
They are not a scorecard or a substitute for numerical and platform evidence.

- Units and declaration rows come from the [current API snapshot](../reference/api/public-api-2.22.0.json).
- Stable families come from [capabilities.json](../reference/capabilities.json); zero means this curated inventory has no separately measured family for that domain.
- Example counts use domain labels in [examples/README.md](../../examples/README.md); shared examples may count in more than one domain.
- Qualification status is in the [2.22.0 report](../releases/2.22.0/qualification.md).

| Domain | Stable capability families | Units | Public API rows | Runnable examples | Important limitations |
| --- | ---: | ---: | ---: | ---: | --- |
| AlgebraLib | 14 | 14 | 1217 | 14 | Optional SSE2 for contiguous Double products on Windows and Linux x86-64. Sparse fill is data dependent. Partial eigensystems target largest magnitude |
| CombinatoricsLib | 0 | 1 | 45 | 2 | Exact factorial and binomial coefficients capped at 131,072 bits |
| EngineeringLib | 4 | 8 | 505 | 7 | Periodic Haar, Db2, Db4 and Db8 only. DCT-II/III and wavelets use one-dimensional double arrays |
| FinanceLib | 0 | 3 | 71 | 2 | Documented rate/time conventions and bounded numerical models |
| GeometryLib | 0 | 1 | 133 | 1 | Zero/non-finite normalization and degenerate constructions follow explicit contracts |
| InterchangeLib | 2 | 1 | 18 | 2 | Selected adapters including GLM/PLS prediction; no arbitrary model/decomposition graphs |
| MLLib | 4 | 3 | 189 | 7 | Truncated PCA needs finite dense data and sufficient rank. The iteration limit can prevent convergence. PLS regression supports one response |
| MathBase | 8 | 11 | 310 | 16 | Bounded exact integers and rationals alongside function-specific real domains |
| NumericsLib | 4 | 4 | 310 | 6 | Dense SDIRK2 stiff ODE baseline; no DAEs, mass matrices or sparse stiff systems |
| OptimizationLib | 3 | 3 | 166 | 4 | Finite-box heuristic global search and local/dense constrained baselines; no mixed-integer or global-optimality certificates |
| ProbabilityLib | 0 | 1 | 76 | 2 | Documented distribution parameter/domain conventions and finite scalar arithmetic |
| StatsLib | 3 | 4 | 245 | 9 | Bernoulli/Poisson GLMs with offsets/exposure and integer frequencies; no analytic weights, regularization or robust covariance; moderate dense data |
| TimeSeriesLib | 3 | 2 | 133 | 6 | Fixed-interval smoothing requires dense observations and positive definite predictions for backward solves. No imputation |

The snapshot contains 56 units and 3,418 declarations. The example catalogue
contains 59 programs.
Declarations include advanced, compatibility and specialization support; they
are not a count of recommended application entry points.

## Current evidence

See the [numerical catalogue](../releases/2.22.0/numerical-evidence.json),
[workflow qualification](../releases/2.22.0/workflow-qualification.md),
[performance contract](../releases/2.22.0/performance-evidence.json), and
[support matrix](support.md). The [historical 1.9.9 provenance audit](../releases/1.9.9/provenance-audit.md)
remains frozen evidence for its own baseline; new numerical families carry
their own cited provenance and validation in the current release.
