# Numerical evidence for 2.29.1

The [catalogue](numerical-evidence.json) retains the [2.29.0 evidence](../2.29.0/numerical-evidence-provenance.md)
and records the existing gamma and chi-squared survival functions as a
separately tested family.

## Algorithm

For gamma shape `a` and rate `b`, evaluate the regularized upper ratio
`Q(a, b*x)`. For a chi-squared variable use `Q(df/2, x/2)`.
See [DLMF 8.2](https://dlmf.nist.gov/8.2) for definitions and
[8.9](https://dlmf.nist.gov/8.9) for continued fractions.

For scaled argument `z` at least `a + 1`, return the continued fraction's
upper probability directly. Subtracting it from one twice can lose all
significant digits. For smaller arguments, the ordinary series gives
the lower ratio. Its complement is well conditioned for the tested
shapes at or above 1/8.

For shapes below 1/8 the upper tail can be tiny even near zero. Use the
continued fraction from `max(z, 1)`. When `0 < z < 1` add the integral
of `t^(a-1) exp(-t)` from `z` to 1 before dividing by gamma. Expanding
`exp(-t)` gives terms `(-1)^n (1 - z^(a+n)) / (n! (a+n))`. The terms
alternate and decrease in magnitude. After n = 20 the next term has
magnitude below `1/(21! × 21)`. The leading term tends to `-ln(z)`
as the shape approaches zero.

For a very small upper ratio, adding the log scale to a large negative
argument can round away significant bits. The Win64 probe exposed a
16-spacing error for `GammaSurvival(700, 0.01, 1)`. When the log factor
is below −680 and the separate scale is safe to exponentiate (log scale
below 700), multiply by `exp(-z/2)` twice. Apply the scale and fraction
before the second multiplication to avoid premature underflow. The
regression test checks the resulting binary64 value against 305695686376746
multiples of 2⁻¹⁰⁷⁴, with one spacing of tolerance.

## Reproduce the accuracy checks

Run `python3 benchmarks/check_gamma_tails.py` with FPC 3.2.2 and
mpmath 1.3.0 installed for the reference calculation. Use `--compiler`
to select another FPC installation. The [driver](../../../benchmarks/check_gamma_tails.py)
computes independent regularized upper incomplete gamma values at
80 decimal digits before conversion to binary64. The library and
its regression tests require only Free Pascal.

Each checked and optimized run covers 567 gamma calls and 297
chi-squared calls. The 21 shapes range from 10⁻²⁵⁰ to 500. Arguments
include both sides of 1 and `a + 1`, the far upper tail and underflow.
Require a result in [0, 1], relative error at most 2 × 10⁻¹² for normal
references, at most one binary64 spacing for subnormals, and agreement
on zero versus positive. These bounds apply to this grid. They do not
cover all finite parameters, overflow in the rate product, or arbitrary
shapes near the convergence limit.

The [FPCUnit cases](../../../tests/TestProbabilityLib.pas) also check
the exponential identity, rate scaling, monotonicity near the switch,
invalid inputs, rounding and nonconvergence. Two fault injections restore
the double subtraction and disable the small-shape branch separately.
The [contingency test](workflow-qualification.md) checks the downstream
effect. A CDF and survival sum of one alone would accept the old result.
