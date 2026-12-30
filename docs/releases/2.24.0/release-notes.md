# mathlib-fp 2.24.0 — Streaming DSP checkpoints

A recorder can now resume an SOS filter and a polyphase resampler at
the next unread input after a restart. [Example 60](../../../examples/60_streaming_dsp_checkpoints.pas)
saves both stages in 586 bytes for a two-section filter and a 2/3 rate
conversion. The checkpoint size depends on the configuration and stays
constant as the recording grows.

Use `SaveStreamingSOS` and `SavePolyphaseResampler` from the optional
`InterchangeLib.Models` unit. Restore with `LoadStreamingSOS` and
`LoadPolyphaseResampler`. Save the recording position and committed
output at the same block boundary. Checkpoints contain recent samples.
See the [restart guide](../../guides/domains/interchange.md#streaming-dsp-checkpoints)
for storage limits and error handling.

For in-memory use, [export a detached state](../../guides/domains/engineering.md#checkpoint-a-resampler)
and restore it with `TPolyphaseResampler.FromState`. Existing processing
calls and the six earlier model formats are unchanged. The new formats
require a 2.24.0 reader. The [API reference](../../reference/api/reference-2.24.0.md)
adds 17 declarations and retains all 3,426 previous declarations.

See [qualification](qualification.md) for the test scope and
[measurements](../../../benchmarks/checkpoints-2.24.md#phase-3-engineering-evidence)
for memory, latency and replay accuracy.
