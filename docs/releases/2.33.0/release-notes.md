# mathlib-fp 2.33.0 release candidate

For repeated Double matrix products, rebuild with `-dMFP_DENSE_AVX2`
to compute four columns at a time on supported Linux x86-64 and Win64
machines. The [build guide](../../guides/domains/portable-performance.md#opt-in-avx2-double-multiplication)
shows how to run [Example 52](../../../examples/52_parallel_multiply.pas).

The build checks CPU features and operating system support before
using AVX2. It falls back to SSE2 or portable Pascal. Existing callers
keep the same API, default build, worker policy and validation rules.

On two hosted machines a prepared 256³ Double product took about
half the SSE2 time in the blocked call. See the [measured cases and
limitations](../../../benchmarks/avx2-integrated-2.33.md). The large FFT
benchmark now uses the spectral timer for shorter measurement intervals.

See the [qualification record](qualification.md) and
[comparison guide](../../guides/topics/comparison.md).
