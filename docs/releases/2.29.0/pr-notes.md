# Reviewing 2.29.0

Review [the six overloads](../../../tasks/spec-2.29.md) alongside
[the implementation](../../../src/AlgebraLib.NDArrays.pas) and
[the regression tests](../../../tests/TestMultiAxis.pas).

- Verify integer-axis calls, method references and one-element lists.
- Check output size before handling empty groups. An empty source can
  have an unrepresentable output after removing a zero dimension.
- Test multiple separated runs with unequal retained dimensions. Check
  that compensation spans blocks and the divisor applies to the entire
  group. The [trial example](workflow-qualification.md) catches a
  variance computed by averaging variances.
- Compare the [measurements](../../../benchmarks/multi-axis-2.29.md#engineering-results)
  for adjacent and separated axes, short blocks and existing one-axis calls.

See the [qualification report](qualification.md) for archive verification.
