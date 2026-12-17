# mathlib-fp 2.18.0 release candidate

The candidate adds two reusable transforms to `EngineeringLib.DSP` for
one-dimensional real double signals. The published release remains
[2.17.0](../2.17.0/release-notes.md).

## Choose a transform

Use `TDCTPlan` for cosine coefficients across a whole block. The length can
be any positive integer, including primes. The default orthonormal DCT-III
inverts DCT-II. With `dnNone`, divide the result of the pair by twice the
sample count.

Use `TWaveletPlan` to isolate changes by scale and location. Select Haar,
Db2, Db4 or Db8. Each level halves the active prefix, so a 96-sample block
supports five levels. The plan wraps periodically, which can introduce
large details where unequal endpoints meet. Inspect offsets before editing
coefficients or exchanging them with another library.

[Example 55](../../../examples/55_wavelet_dct_compression.pas) keeps 64 of
1,024 coefficients. Db8 gives the smallest error on Doppler and Db4 on
HeaviSine. See [the complete comparison](workflow-qualification.md).

## Compatibility and migration

Existing callers can keep using `TDSPKit.HaarTransform`. The public surface
adds 33 declarations in one existing unit. All 3,352 previous declarations
remain unchanged. There are no new package or runtime dependencies.

For repeated calls, allocate the destination once at the plan length and
use the `Into` methods. Exact aliasing works in both directions. Free plans
after use and keep a separate instance for each concurrent execution.
An invalid call raises `EDSPError` without altering the destination.

See the [usage guide](../../guides/domains/applied-numerics.md#cosine-and-wavelet-transforms),
[API reference](../../reference/api/reference-2.18.0.md) and
[qualification report](qualification.md).
