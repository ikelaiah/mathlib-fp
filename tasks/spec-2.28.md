# 2.28.0 axis permutation contract

In [AlgebraLib.NDArrays](../src/AlgebraLib.NDArrays.pas), the immutable
`TDoubleNDArray` gains one method.

```pascal
function PermuteAxes(const Order: array of SizeInt): TDoubleNDArray;
```

The caller supplies the full order. There is no default reversal.
Output axis `i` takes input axis `Order[i]`. Thus `B.Shape[i]` equals
`A.Shape[Order[i]]` and `B.ValueAt(y)` equals `A.ValueAt(x)` bit for
bit when `x[Order[i]] = y[i]` for all i. A [2,3,4] array reordered by
[2,0,1] has shape [4,2,3]. Entry [3,1,2] comes from [1,2,3].
Applying [1,2,0] restores the input. For successive orders P and Q,
the combined order has entries `P[Q[i]]`.

## Validation and storage

- Reject uninitialized records, wrong lengths, negative or out-of-range
  axes and duplicates with `ENDArrayError` before allocating result
  elements. A scalar accepts only the empty order.
- Validate the whole order even for empty inputs. Return the permuted
  empty shape before stride arithmetic. For example, reversing
  [0, High(SizeInt), High(SizeInt)] is safe on both word sizes.
- Retain the [construction bounds](spec-2.26.md) on rank, element count
  and byte size. A nonempty permutation has the same element count and
  no partial product exceeds that count. Each source offset stays inside
  the original buffer. Available heap still limits allocation.
- Preserve row-major storage and every binary64 pattern. Identity and
  moves that change only singleton positions may share immutable values.
  A changed flat order uses one new value buffer. Copies of shape and
  value data exported by callers remain independent. Reassignment leaves
  earlier aliases intact.
- Map input strides to output axes once. Copy each contiguous trailing
  block with `Move` and advance outer coordinates in output order.
  For rank R and N values the worst case takes O(R + N × R) time and
  O(R) auxiliary space. Scalar work is constant. No writable view,
  index-array overload or automatic layout conversion is introduced.

See the [tests](../tests/TestAxisPermutation.pas), [guide](../docs/guides/domains/algebra.md#reorder-array-axes)
and [measurements](../benchmarks/axis-permutation-2.28.md).
