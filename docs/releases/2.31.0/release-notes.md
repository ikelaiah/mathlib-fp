# mathlib-fp 2.31.0 release candidate

## From sensor readings to log power

[Example 66](../../../examples/66_vector_transforms.pas) calibrates a channel,
computes RMS voltage and converts power to natural logarithms. When the
next reading contains zero, `LnInto` rejects the whole vector and the
previous log report remains available.

`TVectorKit.Sin`, `Exp`, `Ln` and `Sqrt` return new real vectors. The four
`Into` procedures reuse a correctly sized destination, including the input
itself. Real `AxpyInto` now validates X and Y together on Linux x86-64 and
Win64. The [workflow measurements](workflow-qualification.md) separate
calibration time from the cost of computing the complete report.

## Upgrading

All 3,488 declarations from 2.30.0 remain in the
[API reference](../../reference/api/reference-2.31.0.md). No new package
or CPU extension is required. In `TVectorKit` descendants and `with` blocks,
qualify scalar calls as `System.Sin`, `System.Exp`, `System.Ln` or `System.Sqrt`
to avoid resolving to a vector method.

Use contiguous Double vectors and the standard FPC floating-point settings.
Sine accepts radians from −65,536 to 65,536. Exponential permits underflow
to zero. Logarithm requires positive values and square root requires
nonnegative values. See the [domain and aliasing rules](../../guides/domains/algebra.md#transform-real-vectors)
and [qualification record](qualification.md).
