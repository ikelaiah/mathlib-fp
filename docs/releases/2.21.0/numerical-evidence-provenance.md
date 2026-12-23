# Numerical evidence for 2.21.0

The [catalogue](numerical-evidence.json) adds masked Kalman filtering and
retains the [2.20.0 evidence](../2.20.0/numerical-evidence-provenance.md).
The [generator](../../../tools/generate_masked_kalman_reference.py) constructs
the joint Gaussian distribution of latent states and observed readings.
For each prefix it conditions on all available readings with exact rational
elimination. It computes row likelihoods as differences of joint log
densities using 70-digit decimal logarithms. No Pascal output enters the
[reference data](../../../tests/MaskedKalmanFixtures.inc).

The 21 steps include all eight masks on three correlated channels, a
noncontiguous pair, consecutive outages, recovery, ten complete controls
and a correction without prediction. The [public tests](../../../tests/TestMaskedKalman.pas)
check finite means, covariances, innovations and likelihoods against
`1e-11 * max(1, abs(reference))` per entry. Channel order, full-data
parity and zero missing contributions have exact checks. The
[feasibility table](../../../tasks/todo-2.21.md#cross-platform-comparison)
reports the independent adapter errors separately.

## Reproduction

```text
python tools/test_masked_kalman_reference.py
python tools/generate_masked_kalman_reference.py --check
python tools/check_masked_kalman_mutations.py
python benchmarks/compare_masked_kalman.py
```

The full catalogue injects two faults that drop noise correlations and
use the wrong likelihood dimension. The [13 focused mutations](../../../tools/check_masked_kalman_mutations.py)
include both and also check ordering, prediction timing, ownership and
rollback. The [matched reports](../../../benchmarks/masked-kalman-2.21.md)
compare longer runs on Win64 and Linux x86-64. Agreement on those hosts
does not guarantee identical rounding across other targets.
