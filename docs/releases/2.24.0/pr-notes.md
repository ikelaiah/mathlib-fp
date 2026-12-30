# Review notes for 2.24.0

- Check [the wire format](../../decisions/0005-streaming-dsp-checkpoints.md)
  against both adapters. Verify section order, phase, oldest-first history,
  lifecycle and revision handling before accepting a restored stream.
- Review [Example 60](../../../examples/60_streaming_dsp_checkpoints.pas)
  and [process boundaries](workflow-qualification.md). The caller owns
  the input position, output commits and atomic file replacement.
- Compare the [API snapshot](../../reference/api/public-api-2.24.0.json)
  with [2.23.0](../../reference/api/public-api-2.23.0.json). The 13 DSP
  and four model additions are advanced declarations.
- Review the [release gates](qualification.md) and
  [checklist](../../../tasks/todo-2.24.md) before promotion. The published
  stable version remains 2.23.0 during candidate review.
