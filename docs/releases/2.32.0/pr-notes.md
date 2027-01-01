# Reviewing the 2.32.0 channel API

- Compare the [selection contract](../../../tasks/spec-2.32.md) with
  [the implementation](../../../src/AlgebraLib.VectorKernels.pas).
  Check division before index multiplication, the most negative stride
  and empty selection at the end of a recording.
- Inspect [tests](../../../tests/TestVectorViews.pas) for shared ownership,
  a resized source, an aliased scale factor and unchanged output after
  rejected input. Check the [fault suite](../../../tools/check_view_mutations.py).
- Review [single and repeated passes](../../../benchmarks/channel-2.32.md)
  and [the release checklist](../../../tasks/todo-2.32.md).
