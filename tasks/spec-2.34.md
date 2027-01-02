# 2.34.0 worker reuse feasibility

The [roadmap](../docs/project/roadmap.md#previous-release-2340--reusable-double-workers)
called for testing whether repeated independent products justify retaining
workers. The prototype used a fixed team owned by one caller for a sequence
of synchronous Double products. It left the defaults unchanged. See the
[integrated study](../benchmarks/worker-batches-2.34.md) for the public API
decision.

## Phase 1 protocol fixed before timing

- Compare `MultiplyBlockedInto` (serial), the current `MultiplyParallelInto`
  (new threads per call) and a benchmark-only dispatch of that same call
  to retained helpers. Preserve all validation, row boundaries, caller
  participation, floating-point controls, work limits and arithmetic.
  Count the caller as one worker. Record requested and effective counts.
- Use 1, 2, 4 and 8 requested workers on 32³ (serial fallback), 64³ (at
  most two), 127×129×65 (uneven rows and tail), 128³ and 256³. Alternate
  two prepared input pairs with distinct outputs. Poison the destination
  and compare every result bit with `MultiplyInto` outside the timer.
- Run FPC 3.2.2 -O3 portable and native AVX2 builds on Linux x86-64 and
  Win64. Report the local VM separately. Use a monotonic timer. Record
  creation through worker readiness, the first call per case, seven warm
  paired samples with rotating call order, and teardown through final join.
  Repeat in three independent processes. Report throughput and the estimated
  number of calls to repay setup, first call and teardown against both
  alternatives. Flag warm median regressions over 5%. Keep the raw data.
- For a given build, shape and requested count with multiple effective
  workers, require a median paired gain of at least 1.15× over new threads
  and 1.05× over serial in the same process. Require at least two of three
  processes on **each** hosted target for a common case to justify Phase 2.
  Qualify only winning cases. A faster dispatch alone is insufficient.
  Retain the serial and fresh-thread options regardless of outcome.
- Require deterministic results under changing rounding modes and active
  counts, no leaked heap blocks or live helpers after shutdown, safe
  partial startup failure, cancellation before and during work, first
  exception by partition order after draining all workers, and successful
  reuse after failure. Use bounded subprocess timeouts and a checked build.
  Cancellation is cooperative. Discard partial output on cancellation.
  Any safety failure blocks adoption regardless of speed.

## Phase 1 decision

**Proceed to Phase 2 design with a narrow scope.** The
[hosted measurements](../benchmarks/workers-2.34.md) support studying
caller-owned reuse for repeated AVX2 Double matrix products. The two
common cases used eight workers on four logical CPUs. Smaller teams
substantially reduce the cost of starting fresh workers, particularly
on Linux. Keep the portable default and the existing selection policy.

Before committing to public signatures, time end-to-end batches against
the fastest existing serial or fresh-thread choice. Include short batches
that cannot repay setup. Measure memory retained between calls. Specify
whether cancellation can interrupt a product, which writes are observable
and when borrowed matrix storage is released. The study allows a partial
output and tests cooperative cancellation at the scheduler boundary.

## Whole-batch protocol

Before selecting a public interface, time 1, 8 and 64 independent AVX2
products on the two common shapes. Include setup, all calls and final
shutdown. Use the same validation and a separate prepared output for
every product. The baseline is the minimum of the median batch times
for serial blocked and fresh parallel calls requesting 1, 2, 4 and 8
workers. Compare retained teams of 2, 4 and 8. Rotate the order for
three samples in each of three processes. Repeat on the integrated
library. Require at least one common shape and team size to improve the
64-product median in two of three processes on both hosts before
recommending reuse. Report losses and host variation. Verify every
result against the serial reference. Record caller heap deltas
separately from native thread resources.
