# Strided real channels in 2.32

## Decision and scope

A sensor recording stores all channels for frame zero, then all channels
for frame one, and so on. Computing a report for just one channel should
not require a temporary array. The [roadmap](../docs/project/roadmap.md#priorities-for-230-through-30)
requires evidence on lifetime, overlap, peak storage and repeated access.

The Linux x86-64 feasibility probe used FPC 3.2.2 with `-O3`, 262,144
frames, eight channels and sample `(i mod 127) - 63` at flat index `i`.
The last channel summed to −63 with both approaches. Gathering it took
one allocation and 2,097,216 extra live bytes. A record retaining the
array needed zero. Copying the record, updating the first selected value,
resizing and releasing the original array left the copied record able to
read the updated sum of −62 through eight passes. Proceed with a managed
record and compare the integrated implementation with gathering once.

## Contract

Expose `TRealVectorView` in `AlgebraLib.VectorKernels` and re-export it
from `AlgebraLib.Vectors`. The record owns a reference to a dynamic Double
array. It never borrows an open array or an address. Record assignment
shares storage. Other aliases can edit values, and those edits are visible.
Reassignment or resizing the original variable leaves the view on the old
allocation. Release all copies to free it. Keep writers synchronized.
Even a short slice can retain a large recording. Use `ToVector` for an
independent snapshot.

- `Channel(Data, ChannelIndex, ChannelCount)` selects a zero-based channel
  from complete frames. Require positive width and an index within it.
- `Slice(Data, First, Count, Stride)` selects `First + i * Stride` for
  `0 <= i < Count`. Accept either sign of nonzero stride. Check the final
  index by division before multiplying, even for extreme SizeInt values.
  A zero count permits offsets from zero through the array length.
- Empty views, including `Default(TRealVectorView)`, retain no array.
  `Count` and `At` expose logical length and checked read access.
  `CopyInto` preserves sample bits. `ToVector` allocates an independent
  copy for nonempty input.
- `Sum` and `Mean` use compensated addition in selection order.
  `Norm2` uses scaled sums of squares. Empty sum and norm are zero.
  Empty mean is undefined. `ScaleInto` validates the factor and all
  selected samples before writing. Arithmetic has the same range limits
  as contiguous Double operations.
- Numeric methods require finite selected values. Access and copying
  permit all bit patterns. No method checks unselected lanes. Invalid
  arguments raise `EVectorError`. Both output procedures reject a destination
  sharing nonempty backing storage before resizing or writing. Correctly
  sized independent buffers are reused, including their other aliases.

Construction and indexed access take constant time. Reductions and
prepared writes take linear time and constant extra space. No public raw
pointer, mutable slice, matrix conversion or new CPU requirement is needed.
