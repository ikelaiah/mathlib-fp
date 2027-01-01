# Numerical evidence for 2.31.0

The [catalogue](numerical-evidence.json) retains the previous budgets and
adds a real vector family. The [generator](../../../tools/generate_vector_reference.py)
evaluates binary64 inputs at 90 decimal digits with mpmath 1.3.0 (BSD).
The [124 cases](../../../tests/VectorTransformFixtures.inc) encode both input
and rounded reference as hexadecimal bits. The Pascal tests run offline.

```sh
python3 tools/generate_vector_reference.py --check
python3 benchmarks/vector_study.py --checks-only --dense
python3 tools/run_numerical_mutation.py --family real_vector_transforms
python3 tools/check_vector_mutations.py
```

The separate dense study compares directly with the high-precision result
before rounding. It includes both signs near every positive multiple of π
inside the sine domain and samples across binary64 exponents. The
`plain_sin` diagnostic measures the scalar runtime separately. It does
not enter the library totals.

Require absolute error divided by `max(1, abs(reference))` at most 2e-12.
For nonzero normal results smaller than 1e-12 in magnitude also require
relative error at most 2e-12. Allow one binary64 spacing for zero and
subnormal results. Test signed zero explicitly for sine and square root.
The catalogue injects loss of a reduction term and premature exponential
underflow. The [vector mutation suite](../../../tools/check_vector_mutations.py)
also exercises storage, domain and validation guarantees.
