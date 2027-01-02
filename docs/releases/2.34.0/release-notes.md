# mathlib-fp 2.34.0 release candidate

Create a [Double worker team](../../guides/domains/portable-performance.md#reuse-workers-for-double-products)
once to process repeated matrix products. [Example 68](../../../examples/68_reuse_workers.pas)
uses four workers including the caller. Calls remain synchronous. The
new `Cancel` method requests a cooperative stop. Discard a direct output
on cancellation. Existing APIs and default execution are unchanged.

See the [batch study](../../../benchmarks/worker-batches-2.34.md),
[comparison guide](../../guides/topics/comparison.md) and
[qualification](qualification.md). The study includes one-off losses,
the full cost of creating and closing the team and shared VM variation.
