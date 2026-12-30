# ADR 0005 — Streaming DSP checkpoints

Accepted for the 2.24.0 candidate. Version 2.23.0 remains the published baseline.

An acquisition program must resume both stages at the next unread input.
[Restart tests](../../benchmarks/checkpoints-2.24.md#negative-controls)
showed that resetting either stage changes samples even when the total
count stays correct. A caller can use either adapter independently.
The application owns the input cursor, output commits and atomic replacement.

## Model version 1

Keep the existing 24-byte envelope and kinds 1–6 unchanged. The header
contains `MFPMOD1` followed by NUL, version 1 (u16), kind (u8), reserved
zero (u8), payload size (u64) and payload CRC-32 (u32). Counts and
floating-point values below are little-endian u64 and IEEE binary64.
Offsets start at zero in the payload. Require exact lengths and finite
values. The checksum covers only the payload and provides no authentication.

| Kind | Offset | Field |
| --- | ---: | --- |
| 7 | 0 | Positive section count S |
| 7 | 8 | S rows of B0, B1, B2, A1, A2, Z1, Z2 in processing order |
| 8 | 0 | Filter revision 1 (u8) |
| 8 | 1 | Lifecycle 0 fresh, 1 started, 2 closed (u8) |
| 8 | 2, 10 | Coprime factors P and Q, each in 1 through 512 |
| 8 | 18 | Offset in intermediate ticks, in 0 through Q−1 |
| 8 | 26 | History count H |
| 8 | 34 | H previous inputs, oldest first, padded on the left with zeros |

Kind 7 uses the strict SOS constructor and restores the two delays per
section without reordering. Kind 8 regenerates taps from the fixed
[revision 1 recipe](../guides/domains/engineering.md#api-and-timing).
A design change requires a new revision and a retained revision 1
reader. Reject unknown revisions and lifecycle codes. The ring index
and elapsed input count are implementation details.

For nonunity rates H = floor(32 × max(P,Q) / P). Started streams retain
the offset and history even after all-zero input. Fresh and closed
streams require zero offset and H positive zeros. Closing discards
stale samples and retains the closed flag until reset. Unity has H = 0,
zero offset and only fresh or closed states.

A positive per-object element budget charges 7S or H. Limit S to
floor((High(Integer) − 8) / 56) and H to 16,384 before computing the
maximum payload (8 + 56S or 34 + 8H bytes). Apply the smaller of the
budget and representation limits before reading the payload. Regenerated
taps require at most 16,385 additional Doubles.

[Example 60](../../examples/60_streaming_dsp_checkpoints.pas) demonstrates
the [restart protocol](../guides/domains/interchange.md#streaming-dsp-checkpoints).
The [contract](../../tasks/spec-2.24.md#acceptance-criteria) defines
exact same-profile replay and the numerical gate for exchanged fixtures.
