# Review notes for 2.26.0

- Compare the [2.26.0 API](../../reference/api/public-api-2.26.0.json)
  with [2.25.0](../../reference/api/public-api-2.25.0.json). Only
  `AlgebraLib.NDArrays` adds declarations.
- Review the [contract](../../../tasks/spec-2.26.md) and
  [tests](../../../tests/TestNDArrays.pas). Check that [] has one
  element, [0] has none, and expanding a singleton against zero gives
  zero. Check shape and byte-count limits before allocation.
- Follow the [calibration example](workflow-qualification.md) through
  slicing and matrix conversion. Check that exported data can change
  without affecting the array.
- Inspect [qualification](qualification.md) and the
  [release checklist](../../../tasks/todo-2.26.md) before tagging. Check the final commit separately.
