# 2.26.0 array and broadcasting contract

## Layout and ownership

`AlgebraLib.NDArrays.TDoubleNDArray` is an immutable advanced record.
`FromValues(Shape, Values)` copies both inputs. Shape and indices use
zero-based `SizeInt` values. The final axis varies fastest. The empty
shape [] is a scalar with one value. Any zero extent gives zero values.
`Rank`, `ElementCount`, `Shape` and `ValueAt(Indices)` describe the array.
`Shape` and `ToArray` return detached copies. Plain assignment and
`Reshape` can share read-only data. Reshape must preserve element count.
`FromMatrix` copies the logical entries of an `IDenseDoubleMatrix`,
including a strided view. `ToMatrix` copies a rank-two array.

`Slice(Axis, Start, Count, Step)` copies Count entries along the named
axis starting at Start with positive Step (default 1). Other extents stay
fixed. An empty slice can start at the end. No implicit axis removal.

## Arithmetic

`Add`, `Subtract` and `MultiplyElements` return new arrays. Align shapes
on the right, padding missing axes with ones. Each pair must match or
contain a one. Select the non-one extent even when it is zero. Use
coordinate zero along singleton axes and ordinary row-major coordinates
elsewhere. A length-C vector calibrates the last axis of [T,S,C].
A trial-specific scalar uses [T,1,1]. Results never alias mutable inputs.
The implementation follows the [NumPy broadcasting rules](https://numpy.org/doc/stable/user/basics.broadcasting.html)
(BSD-3-Clause) with original Pascal code under MIT. NumPy is optional
for independent testing. No reference code is bundled.

Use native Double arithmetic as in the dense kernels. Preserve normal
target floating-point handling of nonfinite values and overflow. Compare
bounded integer fixtures exactly and fractional fixtures to within
1e−12 scaled by max(1, absolute reference). Invalid default records, nil
matrices, incompatible shapes, negative sizes, invalid indices, invalid
slices and element or byte counts exceeding SizeInt raise `ENDArrayError`
before accessing data or allocating result elements. Available memory
still limits actual allocations.

For rank R and N result elements, broadcasting needs O(R) auxiliary
space and O(NR + R) worst-case time. No expanded operands. Keep matrix
multiplication and equal-shape dense kernels unchanged. Defer writable
views, negative steps, reductions, dtype promotion and accelerated backends.
