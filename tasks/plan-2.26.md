# 2.26.0 development plan

## Calibrate channels across multiple trials

A sensor records two trials with two samples per trial and three channels.
Each channel has one offset and one gain. The
[comparison workflow](../docs/guides/topics/comparison.md#choosing-for-a-sensor-workflow)
needs a way to apply those constants across samples and trials while
preserving the trial boundary.

On v2.25.0 with FPC 3.2.2, flattening the first two axes to a 4 × 3
`TDenseDoubleMatrix` and calling `Subtract` with a 1 × 3 bias matrix
raises `EDenseMatrixError` because the shapes must match. Existing code can
loop or explicitly replicate the bias. A row-only operation would still
need manual reshaping to handle a trial-specific input of shape [2,1,1].

## Scope and evidence

Revisit the [post-2.14 review](../docs/project/roadmap.md#post-214-priority-review)
for this specific need. Keep the matrix API intact. Add an immutable
Double array in AlgebraLib, with explicit elementwise operations, checked
slices and a copy boundary to existing matrix kernels. Support arbitrary
ranks so an extra batch dimension needs no new overloads.

Check the [contract](spec-2.26.md) against independent index calculations,
including empty results, scalar expansion and two-sided broadcasting.
Use the [checklist](todo-2.26.md) to separate development evidence from
release qualification. See the [2.26.0 candidate notes](../docs/releases/2.26.0/release-notes.md). Version 2.25.0 remains stable.
