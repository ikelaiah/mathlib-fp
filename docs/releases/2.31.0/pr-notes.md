# Reviewing 2.31.0

- Compare [the API contract](../../../tasks/spec-2.31.md) with
  [the implementation](../../../src/AlgebraLib.VectorKernels.pas).
  Verify that a bad final input cannot resize or overwrite the destination.
- Check [the tests](../../../tests/TestVectorTransforms.pas) for shared
  storage, signed zero, masked exceptions and X-before-Y validation when
  the first exceptional pair contains an invalid Y.
- Reproduce the [numerical evidence](numerical-evidence-provenance.md) and
  [workflow measurements](workflow-qualification.md). Review the early
  subnormal fallback separately from the ordinary calibration gain.
- Verify both extracted archives against [the checklist](../../../tasks/todo-2.31.md).
  Record the final commit and artifact checks on the pull request.
