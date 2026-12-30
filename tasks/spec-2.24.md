# 2.24.0 streaming DSP checkpoint contract

**Phase 2 decision.** Keep both stages and the revision 1 recipe tested
in the [feasibility study](../benchmarks/checkpoints-2.24.md). The
[format decision](../docs/decisions/0005-streaming-dsp-checkpoints.md)
fixes kinds 7 and 8. These are development APIs pending qualification.

## Public API

[EngineeringLib.DSP](../src/EngineeringLib.DSP.pas) exposes a detached
state record and two methods on `TPolyphaseResampler`.

```pascal
type
  TResamplerLifecycle = (rlFresh, rlStarted, rlClosed);
  TPolyphaseResamplerState = record
    FilterRevision: Byte;
    Lifecycle: TResamplerLifecycle;
    UpFactor, DownFactor, Offset: SizeInt;
    History: TDoubleArray;
  end;

  { In TPolyphaseResampler }
  function ExportState: TPolyphaseResamplerState;
  class function FromState(const State: TPolyphaseResamplerState):
    TPolyphaseResampler; static;
```

[InterchangeLib.Models](../src/InterchangeLib.Models.pas) provides the
optional stream adapters.

```pascal
procedure SaveStreamingSOS(const Stream: TStream;
  const Model: TStreamingSOSFilter);
function LoadStreamingSOS(const Stream: TStream;
  const MaxElements: QWord = DEFAULT_MAX_MODEL_ELEMENTS): TStreamingSOSFilter;
procedure SavePolyphaseResampler(const Stream: TStream;
  const Model: TPolyphaseResampler);
function LoadPolyphaseResampler(const Stream: TStream;
  const MaxElements: QWord = DEFAULT_MAX_MODEL_ELEMENTS): TPolyphaseResampler;
```

- Save the current state at a completed block boundary. Saving must
  never process samples, flush, reset or change the source. To save a
  fresh configuration, reset an independent copy first.
- Reuse the SOS accessors and strict constructor. The resampler's
  `FromState` validates the reduced ratio, revision, lifecycle, offset
  and history, then returns an independent converter.
  Copy history on both boundaries. Keep stream I/O out of the DSP unit.
  Exclude tap setters, raw memory dumps, ring indices and lifetime counters.
- Load into a new independent record only after complete validation.
  A failed load cannot partially update a caller's filter. Use
  `EDSPError` for invalid core state and `EModelInterchangeError` for
  malformed models or limits at the adapter boundary. Preserve underlying
  stream errors.
- Borrow streams synchronously at their current position. Support short
  reads and nonseekable inputs. Consume exactly one object on success.
  Validate before writing the header. An I/O failure may advance the
  stream or leave partial bytes. Callers own synchronization, atomic file
  replacement and a consistent input/output cursor.

## Encoding

Reuse the 24-byte model header. It begins with the seven ASCII bytes
`MFPMOD1` and a NUL byte, then version 1 (u16), kind (u8), a zero reserved byte,
payload byte length (u64) and payload CRC-32 (u32). Preserve
kinds 1–6 and their bytes. Kinds 7 and 8 extend this envelope.
Use little-endian unsigned 64-bit counts and IEEE binary64 values.
Magic, version, kind and reserved byte are checked separately from CRC.
A valid checksum does not establish semantic validity or authenticity.
A checkpoint can contain recent signal samples. Treat it like the input.

### SOS filter

Kind 7 starts with a section count S, followed by S rows in processing
order. Each row stores `B0, B1, B2, A1, A2, Z1, Z2` in that order.
The two delay elements correspond to state indices 2i and 2i+1 for
zero-based section i. Require S > 0, finite fields, exact length and
the same strict stability checks as `TStreamingSOSFilter.Create`.
Restore the state with `RestoreState`. A zero state is valid. Store no
designer parameters or implicit reordering of sections.

### Polyphase resampler

Kind 8 starts with a one-byte filter revision and a one-byte lifecycle
code, then P, Q, offset and history count H as four unsigned 64-bit
integers. Follow these by H input samples, oldest first, with startup
zero padding. Reconstruct a ring with its next write at index zero.
The offset is the number of intermediate ticks from the next block
boundary to the next scheduled output. For N inputs since reset it is
`(-N*P) mod Q`, taken in 0 through Q−1. Compute this using bounded
remainders in the test oracle. No input counter is needed on disk.

- Revision 1 fixes the [2.23 filter recipe](spec-2.23.md#filter-prerequisite).
  Recreate taps from that revision and the reduced, coprime P and Q
  in 1 through 512. New designs need a new revision. Reject unknown
  revisions. Keep the revision 1 factory available when updating defaults.
- For nonunity ratios H = floor(32 × max(P,Q) / P). Require finite
  history and precisely H samples. For 1/1 require H = 0 and offset 0.
- Code 0 means fresh, with zero offset and positive-zero history. Code 1
  means started and open, including an all-zero signal with a pending tail.
  Code 2 means flushed. Reject other codes. Canonicalize a closed record
  with zero offset and positive-zero history, since only delay, repeated
  flush and reset remain valid. Canonicalize an open unity stream as fresh
  because it retains no history or tail.
- Preserve the [2.23 lifecycle](spec-2.23.md#public-api). An empty block
  has no effect on an open stream. Flush on a fresh stream returns empty
  and closes it. A loaded closed stream returns empty on repeated flush
  and rejects count queries and processing until reset. Reset retains the
  configuration and restores startup timing.

### Resource limits

The totals include the 24-byte envelope. The
[prototype measurements](../benchmarks/checkpoints-2.24.md#storage-and-heap)
confirm 144 + 442 = 586 bytes for a two-section filter and 2/3 converter
and 144 + 131,130 = 131,274 bytes at 1/512.

| Object | Double elements charged | Payload bytes | Total bytes |
| --- | ---: | ---: | ---: |
| SOS | 7S | 8 + 56S | 32 + 56S |
| Converter | H | 34 + 8H | 58 + 8H |

Require a positive caller cap. Enforce the aggregate Double count per
object and check all lengths before multiplication, conversion or
allocation. Bound the outer payload **before** calling `ReadEnvelope`
using the smaller of caller and representation limits. The current
helpers use Integer offsets and stream counts even on 64-bit hosts.
Respect `High(Integer)`, `High(SizeInt)` and actual element sizes on
both save and load. Limit H to 16,384, so even 1/512 needs at most
131,130 bytes on disk. Budget regenerated taps separately, at most
16,385 Doubles. Check exact payload geometry before allocating decoded
arrays. Reject trailing bytes inside a payload and preserve subsequent
envelopes. No size may depend on elapsed recording time.

## Acceptance criteria

| Check | Gate |
| --- | --- |
| Same execution profile | Use identical input bits, compiler, flags, target and floating-point mode. Require bitwise equality against uninterrupted output, including signed zero, every count, delay and tail. Compare each stage separately and then the cascade. |
| Separate processes | Example 60 writes both objects at a known boundary and exits. A fresh process loads them and consumes only the suffix. Compare the joined output with a separate uninterrupted control. Keep a no-argument demonstration for the existing example runner. |
| Boundary coverage | Test all split points for short inputs, then seeded uneven blocks, empty and singleton input, multiple saves, ring wrap, each phase, reset, rejected blocks, before and after flush. Include 1/1, 6/9, 2/3, 3/2, 147/160, 160/147, 1/512 and 512/1. |
| Cross-target replay | Transfer the same input bytes and saved state across Linux x86-64, Win64 and Win32. Compare counts and lifecycle exactly. Require absolute error ≤ 1e-11 × max(1, abs(reference)) per output on bounded fixtures. |
| Format compatibility | Independently encode fixtures, require exact canonical bytes on re-save and preserve old kinds 1–6. Exercise mixed concatenated objects, wrong loader, partial reads, truncated fields, unsupported revision, nonfinite data, instability, impossible dimensions and valid-CRC malformed payloads. |
| Resources and errors | Try exact cap, one below, zero, very large limits and oversized declared payloads using counting streams. Confirm rejection before large reads or allocation, no aliasing and zero leaks. Compare save/load peak heap, bytes, allocations and latency for short and long recordings. |
| Fault detection | A passing control must precede isolated faults for swapped SOS delays, changed section order, lost history, rotated history, reset phase, lost started or closed state, skipped stability checks, missing length caps and skipped checksum validation. Require the intended assertion for each fault. |

Use an independent Python standard-library encoder with `struct` and
`zlib.crc32`, the [resampling reference](../tools/generate_resampling_reference.py)
and the [SOS reference](../tools/generate_sos_iir_reference.py). Reference
the direct-form II transposed recurrence in the SciPy `sosfilt`
[documentation](https://docs.scipy.org/doc/scipy/reference/generated/scipy.signal.sosfilt.html)
and the multirate equations cited in the [2.23 spec](spec-2.23.md#acceptance-criteria).
Keep generators and fixtures repository-authored under MIT. No external
numerical runtime is required.
