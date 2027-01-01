# Numerical evidence for 2.32.0

The [catalogue](numerical-evidence.json) adds real vector views to the
previous families. [TestSelectionGrid](../../../tests/TestVectorViews.pas)
walks each of 31 starting positions in steps of −8 through −1 and 1
through 8. It appends one sample at a time to form 2,866 nonempty
selections. Each prefix checks every index and scaled output and requires
identical sum, mean and Euclidean norm to the contiguous methods.

The contiguous methods share arithmetic helpers with the view. Separate
analytic checks require the sum of `[1e20, 1, -1e20]` to be one and use
3–4–5 triangles scaled by 10²⁰⁰ and 10⁻²⁰⁰. A direct sum of squared
components overflows or underflows here. The norm must have relative
error at most 1e-14. Tests also check that unselected nonfinite samples
are ignored and that copying preserves a NaN payload.

```sh
python3 tools/run_numerical_mutation.py --family real_vector_views
python3 tools/check_view_mutations.py
```

The catalogue removes compensation and the norm scale in separate builds.
The targeted suite also checks indexing, ownership, overlap and failure
behavior. These suites share two faults.
