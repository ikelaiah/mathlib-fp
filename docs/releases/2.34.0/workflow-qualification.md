# Apply gains across eight batches

[Example 68](../../../examples/68_reuse_workers.pas) keeps a team and
three 128 × 128 matrices. Input batch `b` has diagonal `b`. The gain
matrix has diagonal 1 through 128. Check every diagonal after each call.
The final scaled reading must be 1024. Compare the portable build and an
[AVX2 build](../../guides/domains/portable-performance.md#opt-in-avx2-double-multiplication).
On Unix, define `MFP_NO_THREAD_MANAGER` when building this example to
exercise the one-worker fallback.
