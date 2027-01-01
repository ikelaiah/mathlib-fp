# Qualification for mathlib-fp 2.31.0

The [API snapshot](../../reference/api/public-api-2.31.0.json) contains
3,496 declarations across 57 units. All 3,488 previous declarations remain.
The only additions are eight methods on `TVectorKit`. The checked-in
snapshot and reference match the design preview byte for byte.

## Numerical and performance checks

On Linux x86-64 the checked and optimized FPC 3.2.2 profiles each passed
142,372 [dense reference cases](numerical-evidence-provenance.md).
The largest scaled error was below 1.33 × 10⁻¹⁶ and the largest tiny
normal relative error was below 2.19 × 10⁻¹⁶. All 11 targeted vector
faults triggered their expected assertions after the unmodified control
passed. See [engineering evidence](../../../tasks/spec-2.31.md#engineering-evidence)
and the [end-to-end workflow](workflow-qualification.md).

## Release checks

The [checklist](../../../tasks/todo-2.31.md) tracks clean Linux and
Windows archives, documentation, example output, numerical mutations,
the [performance panel](performance-evidence.json) and package consumers.
The pull request records the exact commit and hosted results.
