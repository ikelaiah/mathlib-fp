# Qualifying a restart between input blocks

Run [Example 60](../../../examples/60_streaming_dsp_checkpoints.pas) from
each clean archive. Use the [three process commands](../../guides/domains/interchange.md#run-the-restart-example)
to save, resume and generate the uninterrupted control. The reader starts
at the first unread input. It must consume both saved objects in order.

| Stage | Expected output samples |
| --- | ---: |
| Writer after 2,402 inputs | 1,602 |
| Reader before flush | 1,599 |
| Final flush | 32 |
| Concatenated output | 3,233 |

Compare concatenated output bytes against the control on the same build
and floating-point profile. A matching count alone can hide a phase or
delay reset. See the [negative controls](../../../benchmarks/checkpoints-2.24.md#negative-controls)
and the [exchange budget](numerical-evidence-provenance.md).
