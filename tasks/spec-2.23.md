# 2.23.0 design proposal for rational sample-rate conversion

**Status.** [Phase 1 passed](../benchmarks/resampling-2.23.md).
[The release plan](plan-2.23.md) records the baseline. Public names,
signatures and the final storage layout remain open for design review.

## Proposed contract

Add a distinct batch operation on `TDSPKit` and a streaming record in
[EngineeringLib.DSP](../src/EngineeringLib.DSP.pas). Both take positive
integer up and down factors and operate on zero-based `TDoubleArray`
samples. The stream needs construction, block processing, final flush,
reset and a way to query delay and preflight output length. Evaluate
names and exact types in design review after the prototype. Preserve
`ResampleLinear`, `ResampleRational`, `TSignalKit` and `TStreamingFIR`
including their current output lengths and validation.

- Reduce the factors by their greatest common divisor before applying
  limits. Call the reduced pair P/Q and let R = max(P,Q). Start with
  R ≤ 512, covering 160/147 and its inverse. A reduced ratio of 1/1
  returns an independent copy with zero delay and no tail.
- Borrow finite input only during the call. Return fresh arrays. Keep
  immutable taps and private history. Copying a stream record must allow
  either copy to advance or reset without changing the other. Test
  copy-on-write or explicit history copies before choosing a layout.
- Start from zero history at phase zero. An empty block on an open
  stream has no effect. Flush emits the remaining causal tail once and
  closes the stream, including an empty stream. Repeated flushes return
  empty. Reset restores the initial configuration and opens the stream.
- Reject uninitialized use, blocks after flush, invalid factors, nonfinite
  inputs or results and unrepresentable sizes with `EDSPError`. Validate
  the entire block and size calculations before committing state. On
  failure preserve phase, history and open/closed status for retry.
- Exclude arbitrary rate changes, asynchronous clocks, complex or
  multichannel scheduling, selectable filter families, automatic order
  design, zero-phase trimming and persistent state.

## Filter prerequisite

For R > 1, evaluate a single Hamming-windowed sinc design with
`T = 32 R + 1` odd taps and cutoff `7 / (16 R)` cycles per intermediate
sample. The intermediate rate is P times the input rate. At 48 → 32 kHz
this gives 97 taps and 14 kHz at 96 kHz. Pass order T − 1 to
`TSignalKit.DesignFIRLowPass`. Verify symmetry and unit DC before
multiplying all taps by P to compensate for inserted zeros. The total
tap sum becomes P. Individual phase sums can differ slightly from one.

Check the [FIR prerequisites](../docs/project/roadmap.md#windowed-low-pass-fir-design)
first. Reconstruct the taps independently from the centered sinc, the
symmetric Hamming window and DC normalization. Compare full batch FIR
convolution with `TStreamingFIR` run on arbitrary blocks followed by T − 1
zeros for the tail. Bound order before calling the existing designer.
Keep the guard band, length and factor cap provisional until measured.

## Output grid and storage

For N > 0, place input sample n at intermediate index nP. Assume zero
outside the input and tap ranges. With h denoting the scaled taps, use

```text
y[m] = sum over n of x[n] * h[mQ - nP]
open count after N inputs = ceil(NP / Q)
final count including tail = 1 + floor(((N - 1)P + T - 1) / Q)
delay in seconds = (T - 1) / (2 P inputHz)
delay in output periods = (T - 1) / (2 Q)
```

Both counts are zero for empty input. Use T = 1 for unity. Each block
emits the change in open count. Flush emits final count minus open count.
The delay may be fractional. Never round it to shift the output grid.
For 4,801 inputs at 2/3, expect 3,201 before flush and 32 more on flush.
At 3/2, one input produces two open samples and 47 tail samples.

Use phases indexed by `mQ mod P` and a bounded remainder across blocks.
Avoid a product of lifetime sample count and P. Compute counts with
checked quotient/remainder arithmetic and check byte sizes against
`High(SizeInt)` before allocating. Retain at most T tap values and
`ceil(T/P) - 1` preceding input samples plus bounded scalar state.
Account separately for output, temporary history and setup allocations.
Never materialize the expanded signal in production.

## Acceptance criteria

Proposed thresholds apply to the stated fixtures. Review changes to them
against the measurements before integration.

| Evidence | Required result |
| --- | --- |
| Independent oracle | Generate deterministic fixtures offline from the direct zero-insertion, full convolution and decimation definition. Independently compute taps without Pascal calls or the production phase loop. Regenerate twice identically. Compare every output within `1e-11 * max(1, abs(reference))` on bounded unit-scale fixtures. |
| FIR and timing | Before scaling, absolute symmetry and unit-sum errors ≤ 1e-12. Check impulse position at startup, phase boundaries and the tail. Verify group delay analytically, including a fractional case. Report measured frequency response across the transition. |
| 48 → 32 kHz | Use the [same projection](plan-2.23.md#what-happens-with-2220) for separate unit tones. Require 1 and 12 kHz amplitude errors ≤ 0.005, the 20 kHz alias at 12 kHz ≤ 0.002 and steady constant-input ripple ≤ 0.001. Report the measured values. These bounds cover this fixture only. |
| Streaming | Batch equals concatenated blocks plus flush exactly on one execution profile. Exhaust all partitions of short inputs, then test seeded irregular blocks, empty blocks, singleton input, reset, repeated flush, copied state and retry after rejection. |
| Ratios and size | Cover 1/1, 6/9 versus 2/3, 3/2, 1/4, 4/1, 147/160, 160/147, reduced limits and one beyond. Check predicted lengths against actual output. Exercise near-limit arithmetic without allocating huge arrays, including Win32. |
| Resource use | At fixed ratio and block size compare short and long streams. Retained storage must stay within the stated bound with zero leaks. Report peak heap, allocations and time per output separately for setup, processing and flush. |
| Fault detection | A clean control passes. Detect wrong cutoff units, omitted gain, wrong phase, per-block rounding, lost history, missing or duplicated tail and premature state updates. |

Use R. E. Crochiere and L. R. Rabiner, *Multirate Digital Signal Processing*
(Prentice-Hall, 1983), for the polyphase method. Derive the implementation
and fixtures independently from the equations. Record provenance and
license review before integration. Keep the runtime portable Pascal and
the oracle outside the runtime dependency graph.
