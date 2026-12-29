# Numerical evidence for 2.22.0

The [catalogue](numerical-evidence.json) adds fixed-interval smoothing to
the [2.21.0 evidence](../2.21.0/numerical-evidence-provenance.md).
The [generator](../../../tools/generate_kalman_smoothing_reference.py)
constructs the joint distribution of all latent states and selected
observations. It conditions the entire trajectory by exact rational
elimination independently of the Pascal backward recursion. The generator
rounds the [fixture](../../../tests/KalmanSmoothingFixtures.inc) to binary64.

The 28 reference states cover ten changing masks, ten complete rows, four
rows with gaps at the interval boundaries, three all-missing rows and one
single-row interval. The [tests](../../../tests/TestKalmanSmoothing.pas)
require finite means and marginal covariances within
`1e-11 * max(1, abs(reference))` per entry. They also check symmetry and
positive semidefiniteness of covariance and covariance reduction, exact
terminal parity, failure atomicity and history size limits.

## Reproduction

From the repository root, use Python 3 and FPC 3.2.2.

```text
python3 tools/test_kalman_smoothing_reference.py
python3 tools/generate_kalman_smoothing_reference.py --check
python3 tools/check_kalman_smoothing_mutations.py
python3 tools/run_numerical_mutation.py --catalogue docs/releases/2.22.0/numerical-evidence.json --family fixed_interval_kalman_smoothing
```

The catalogue probes a skipped first state and an omitted covariance
correction. The [17 focused faults](../../../tools/check_kalman_smoothing_mutations.py)
also exercise gain orientation, observation selection, ownership and
rollback. See the [engineering results](../../../tasks/todo-2.22.md#phase-3-engineering-results)
for the measured platform coverage.
