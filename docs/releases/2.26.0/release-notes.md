# mathlib-fp 2.26.0 release candidate

Use `TDoubleNDArray` in `AlgebraLib.NDArrays` to work with several
trials of sensor data without flattening the sample and channel axes.
[Example 62](../../../examples/62_array_calibration.pas) subtracts a
three-channel bias and multiplies by three gains across two trials.

- `FromValues` copies row-major Double values. The last axis varies fastest.
- `Add`, `Subtract` and `MultiplyElements` align axes from the right.
  Missing axes and extents of one allow expansion. A length-three
  vector therefore applies to every sample of a [2, 2, 3] array.
- `Slice` copies a selection with a positive step. `Reshape` preserves
  element count and can share immutable storage. `FromMatrix` and
  `ToMatrix` copy values across the dense matrix boundary.

The [API snapshot](../../reference/api/reference-2.26.0.md) adds 15
declarations in one unit and retains all 3,448 existing declarations.
Existing matrix arithmetic is unchanged. This release covers Double
arrays only. Writable views, reductions and automatic type promotion
remain outside the [array contract](../../../tasks/spec-2.26.md).

To try the candidate, check out `release/2.26.0`. Version 2.25.0 remains
the published release. See the [guide](../../guides/domains/algebra.md#calibrate-multidimensional-arrays),
[library comparison](../../guides/topics/comparison.md#choosing-for-a-sensor-workflow)
and [qualification scope](qualification.md).
