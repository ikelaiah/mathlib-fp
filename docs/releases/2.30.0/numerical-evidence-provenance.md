# Numerical evidence for 2.30.0

The [catalogue](numerical-evidence.json) retains the
[2.29.1 budgets](../2.29.1/numerical-evidence-provenance.md). The existing
small-shape mutation now targets the shared upper-tail selector. The two
new faults remove the logarithm of the fraction and ignore the gamma rate.

For [regularized gamma Q](https://dlmf.nist.gov/8.2), set z = rate × X.
On the [continued fraction](https://dlmf.nist.gov/8.9) branch, accumulate
a ln z − ln Γ(a) − z + ln H directly, where H is the converged fraction.
For shape below 1/8 and z below one, take the log of the integral split
at one before normalizing. When z raised to the shape is below 1/2 in
this region, use the lower series and `LnXP1(-P)` instead. This preserves
logs close to zero. Ordinary probabilities retain the previous arithmetic.

## Regeneration

With mpmath 1.3.0 as a development dependency, run both commands under
FPC 3.2.2. Select a different compiler using `--compiler PATH`.

```sh
python3 benchmarks/check_log_tails.py
python3 benchmarks/check_gamma_tails.py
```

The [log sweep](../../../benchmarks/check_log_tails.py) computes lower
and upper integrals independently of the Pascal code at 90 decimal digits.
It uses log1p of the negative lower ratio when P < 1/2 and ln Q otherwise.
The [base grid](../../../benchmarks/check_gamma_tails.py) includes shapes
from 1e−250 to 500, arguments on either side of the switch and subnormal
ordinary tails. Add 48 nonunit-rate calls and four calls for the two
extreme test statistics. Require finite nonpositive logs, absolute log
error ≤ 2e−11 on these 916 cases, and agreement within 2e−11 with ln
of a normal ordinary probability. A separate test checks relative accuracy
near ln Q = −1e−30. See the [platform results](qualification.md).
The grid supplies no universal bound for arbitrarily large inputs.
