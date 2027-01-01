# Reuse a Double matrix destination

[Example 52](../../../examples/52_parallel_multiply.pas) builds a
240 × 200 matrix and a 200 × 180 matrix. It compares each of 43,200
results from the blocked and parallel calls bit for bit. Run the
[opt-in build](../../guides/domains/portable-performance.md#opt-in-avx2-double-multiplication)
and repeat without the define in a separate unit directory.

Both calls reuse contiguous destinations. The [timing panel](../../../benchmarks/avx2-integrated-2.33.md)
also checks the automatic call against `MultiplyInto` and covers a
nonmultiple of four columns. Thread creation is part of parallel timing.
