# Review notes for 2.27.0

- Compare the [2.27.0 snapshot](../../reference/api/public-api-2.27.0.json)
  with [2.26.0](../../reference/api/public-api-2.26.0.json). Check the
  16 additions to `AlgebraLib.NDArrays` and unchanged prior signatures.
- Check the [contract](../../../tasks/spec-2.27.md) against the
  [implementation](../../../src/AlgebraLib.NDArrays.pas) and
  [tests](../../../tests/TestArrayReductions.pas). Review axis strides,
  empty lines versus empty outputs, ownership of exported indices,
  compensation, range handling and sample divisors.
- Reproduce the [centering workflow](workflow-qualification.md).
  Confirm that retaining the reduced axis gives −3 where dropping it gives 9.
- Review the [performance tradeoff](../../../benchmarks/array-reductions-2.27.md#phase-3-engineering-evidence)
  and both [qualification bundles](qualification.md) before tagging. Verify the merged commit separately.
