# AlgebraLib

Linear algebra domain providing typed dense, structured, sparse, and
matrix-free operations, direct/iterative solvers, partial eigensystems, and
vector operations for Free Pascal.

Depends on: **MathBase**

## Learning routes

### Beginner route

New code should copy and run the [typed double-real solve](typed-dense-matrices.md#60-second-solve),
which prints `solution = 2.0000, 3.0000`. `Solve` allocates a result and private
factor storage without mutating its inputs. The lower [quick start](#quick-start)
documents the retained compatibility API, not the primary beginner path.

### Common tasks and algorithm choice

| Task | Start with | Contract or failure guidance |
| --- | --- | --- |
| Square dense solve | `Solve` / `SolveWithInfo` | [Dense solver choice](dense-linear-algebra.md#choose-a-dense-solver) |
| Tall least squares | `LeastSquares` | [Least-squares recipe](../../start/recipes.md#dense-least-squares) |
| Sparse positive-definite solve | `ConjugateGradient` | [Sparse solver choice](sparse-linear-algebra.md#choose-an-iterative-solver) |
| Calibrate channels across trials (2.26.0) | `TDoubleNDArray` | [Array shapes and broadcasting](#calibrate-multidimensional-arrays) |
| Center a channel within each trial (2.27.0) | `TDoubleNDArray`, `TIndexNDArray` | [Reduce one array axis](#reduce-one-array-axis) |
| Change axis order (2.28.0) | `TDoubleNDArray.PermuteAxes` | [Reorder array axes](#reorder-array-axes) |
| Combine trials and samples per channel (2.29.0) | `A.Mean([0,2], True)` | [Reduce multiple axes](#reduce-multiple-axes) |
| Matrix multiplication | `Multiply` | [Typed entry-point choice](typed-dense-matrices.md#choose-an-entry-point) |
| Compatibility `IMatrix` code | `TMatrixKit` | [Compatibility design notes](#design-notes) |

### Advanced route

Run [example 16](../../../examples/16_dense_solver_selection.pas) for QR/SVD/eigen
selection and [example 22](../../../examples/22_sparse_end_to_end.pas) for sparse
storage, preconditioning, and diagnostic statuses. Both keep double-real typed
containers; reusable factors, views, destinations, and workspaces are deeper
forms of the same documented APIs and require no private conversion.

## Units

| Unit | File | Purpose |
|------|------|---------|
| `AlgebraLib.Matrices` | [AlgebraLib.Matrices.pas](../../../src/AlgebraLib.Matrices.pas) | Core implementation — all logic lives here |
| `AlgebraLib.Vectors` | [AlgebraLib.Vectors.pas](../../../src/AlgebraLib.Vectors.pas) | Re-exports vector-oriented type aliases |
| `AlgebraLib.Determinants` | [AlgebraLib.Determinants.pas](../../../src/AlgebraLib.Determinants.pas) | Re-exports decomposition type aliases |
| `AlgebraLib.NDArrays` | [AlgebraLib.NDArrays.pas](../../../src/AlgebraLib.NDArrays.pas) | Immutable Double arrays and broadcasting (2.26.0) |
| `AlgebraLib.DenseMatrices` | [AlgebraLib.DenseMatrices.pas](../../../src/AlgebraLib.DenseMatrices.pas) | Typed aligned row-major storage, views, copies, and compatibility conversions |
| `AlgebraLib.DenseKernels` | [AlgebraLib.DenseKernels.pas](../../../src/AlgebraLib.DenseKernels.pas) | Matching single/double real/complex allocating and `Into` kernels |
| `AlgebraLib.DenseSolvers` | [AlgebraLib.DenseSolvers.pas](../../../src/AlgebraLib.DenseSolvers.pas) | Direct solve and reusable LU/Cholesky factors |
| `AlgebraLib.DenseDecompositions` | [AlgebraLib.DenseDecompositions.pas](../../../src/AlgebraLib.DenseDecompositions.pas) | Typed triangular, QR/CPQR, SVD/minimum-norm, and symmetric/Hermitian eigen workflows |
| `AlgebraLib.SparseMatrices` | [AlgebraLib.SparseMatrices.pas](../../../src/AlgebraLib.SparseMatrices.pas) | Typed immutable CSR/CSC plus diagonal, tridiagonal, and band storage |
| `AlgebraLib.LinearOperators` | [AlgebraLib.LinearOperators.pas](../../../src/AlgebraLib.LinearOperators.pas) | Stored/matrix-free operators and identity, diagonal, IC(0), and ILU(0) preconditioners |
| `AlgebraLib.IterativeSolvers` | [AlgebraLib.IterativeSolvers.pas](../../../src/AlgebraLib.IterativeSolvers.pas) | Diagnostic CG, MINRES, restarted GMRES, BiCGSTAB, and LSQR |
| `AlgebraLib.StructuredSolvers` | [AlgebraLib.StructuredSolvers.pas](../../../src/AlgebraLib.StructuredSolvers.pas) | Reusable tridiagonal/band factors and explicit natural-order sparse LU baseline |
| `AlgebraLib.PartialEigensystems` | [AlgebraLib.PartialEigensystems.pas](../../../src/AlgebraLib.PartialEigensystems.pas) | Restarted largest-magnitude Lanczos and Arnoldi |

The typed dense solver-selection and complete factor contracts are in
[Typed dense decompositions and solvers](dense-linear-algebra.md). The
large-problem selection, storage, residual, and reuse contracts are in
[Sparse, structured, and matrix-free linear algebra](sparse-linear-algebra.md).
The
`IMatrix` records below remain the source-compatible legacy surface.

---

## Calibrate multidimensional arrays

**New in 2.26.0.** Use `AlgebraLib.NDArrays` to apply channel offsets and gains. For a linear solve or matrix multiplication, use
[typed matrices](typed-dense-matrices.md) directly.

A recorder stores two trials with two samples each and three channels
per sample. Put the channels last. One offset and one gain per channel
then apply to every sample in every trial.

```pascal
program Calibrate;
{$mode objfpc}{$H+}
uses AlgebraLib.NDArrays;

var
  Raw, Bias, Gain, Calibrated: TDoubleNDArray;
begin
  Raw := TDoubleNDArray.FromValues([2,2,3],
    [11,22,33, 14,25,36, 17,28,39, 20,31,42]);
  Bias := TDoubleNDArray.FromValues([3], [10,20,30]);
  Gain := TDoubleNDArray.FromValues([3], [2,1,0.5]);
  Calibrated := Raw.Subtract(Bias).MultiplyElements(Gain);
  WriteLn(Calibrated.ValueAt([1,1,2]):0:1);
end.
```

Expected output:

```text
6.0
```

The last reading is (42 − 30) × 0.5. [Example 62](../../../examples/62_array_calibration.pas)
also selects a trial with `Slice(0, 1, 1)`, reshapes [1,2,3] to [2,3]
and converts it to an `IDenseDoubleMatrix`.

### Choosing a shape

Align axes from the right. An absent axis or an extent of one repeats
the same input coordinate. Otherwise the extents must match. Check the
axis order carefully when two dimensions happen to have the same length.

| Operand shape | Effect on [2,2,3] |
| --- | --- |
| [] | One scalar for every reading |
| [3] | One value per channel |
| [2,1,1] | One value per trial |
| [2,1] | One value per sample position, reused in both trials |
| [2] | Rejected because the last extent is three |

### Array API and ownership

- `FromValues(Dimensions, Values)` copies values in row-major order.
  `Rank` counts axes. `ElementCount` counts values. `Shape` returns a
  detached `TSizeIntArray`. A scalar has one value. Any zero extent
  produces an empty array. Broadcasting zero against one yields zero.
- `ValueAt(Indices)` requires one zero-based index per axis. `ToArray`
  returns a detached flat `TDoubleArray`. Assignment and
  `Reshape(Dimensions)` share immutable storage. Reshape preserves count.
- `Slice(Axis, Start, Count, Step)` copies a selection and keeps its
  axis. Step defaults to one and must be positive. Count is the number
  of positions to select. A zero count permits Start at the end.
- `Add`, `Subtract` and `MultiplyElements` allocate a full result and
  use O(rank) scratch space. Inputs stay compact. Combining [M,1] with
  [1,N] still allocates M × N Doubles. Use native Double arithmetic.
- `FromMatrix` copies a matrix or strided view. `ToMatrix` copies a
  rank-two array. Both directions isolate subsequent matrix writes.
- Invalid shapes, sizes, indices, slices, uninitialized records and nil
  matrix inputs raise `ENDArrayError`. Available memory limits allocation.

## Reorder array axes

**New in 2.28.0.** In [Example 64](../../../examples/64_reorder_trials.pas)
a recorder stores [channel, sample, trial]. To give a matrix consumer
one row per sample and one column per channel, first move trials to
the front with `Trials := Calibrated.PermuteAxes([2,1,0])`. Then
`Trials.Slice(0,1,1).Reshape([2,3]).ToMatrix` copies trial 1 to a
two-row matrix. Column 0 contains 14 and 20. Its mean is 17.
A direct reshape of the original readings to [2,2,3] mixes trials
and gives 4.75 for the same query.

Read the order from left to right. Each entry names the input axis
that supplies that output dimension. For example, `[2,0,1]` gives
[trial, channel, sample]. Use `[1,2,0]` to undo that cycle.
Supply every zero-based axis exactly once, even on empty arrays.
A scalar takes `[]`. An invalid order raises `ENDArrayError`.

- Use `Reshape` when keeping the flat sequence, for example to remove
  the singleton trial axis after slicing.
- Use `PermuteAxes` when another consumer needs every reading in a
  different layout. A changed flat order needs a new contiguous buffer.
  The [copy](../../../tasks/spec-2.28.md) preserves every Double bit.
- For channel averages by trial, keep the source layout and use
  `Calibrated.Mean(1)`. To extract just one trial, consider filling
  the matrix directly from `Calibrated.ValueAt([c,s,t])`.

## Reduce multiple axes

**New in 2.29.0.** Suppose a recorder supplies [trial, channel, sample].
To combine trials and samples, list axes 0 and 2. In
[Example 65](../../../examples/65_channel_statistics.pas) the shape is
[2,3,2]. The three channels stay separate.

| Goal | Call | Shape |
| --- | --- | --- |
| Mean of all readings for each channel | `A.Mean([0,2])` | [3] |
| Subtract those means from the recording | `A.Subtract(A.Mean([0,2], True))` | [2,3,2] |
| Population variance for each channel | `A.PopulationVariance([0,2])` | [3] |
| Sample standard deviation across all readings | `A.SampleStandardDeviation([0,1,2])` | [] |

Channel 0 has samples 2 and 8 in trial 0, then 14 and 20 in trial 1.
The common mean is 11. Subtract it to get −9, −3, 3 and 9. Keeping
the reduced axes at length one gives a [1,3,1] mean array that
broadcasts over the original recording.

The deviations have squared sum 180. Divide by four for population
variance 45 or by three for sample variance 60. Averaging the two
within-trial population variances gives 9 because it omits the change
between trial means. Choose [one-axis centering](#reduce-one-array-axis)
if each trial needs its own baseline.

- `Sum`, `Mean`, `PopulationVariance`, `SampleVariance`,
  `PopulationStandardDeviation` and `SampleStandardDeviation` accept
  axis lists. The existing integer calls remain available.
- Give each selected axis once. `[2,0]` gives the same result as `[0,2]`.
  The list must be nonempty and use valid zero-based axes. A scalar
  has no axis. Access a scalar result with `ValueAt([])`.
- Use finite values. A retained zero extent yields no groups.
  Only sum accepts an empty group, returning zero. Sample statistics
  require at least two observations per group. Violations raise
  `ENDArrayError`. See the [contract](../../../tasks/spec-2.29.md).
- Separated axes can be reduced directly without reordering the full
  input. For repeated work on the same layout, compare the
  [measurements](../../../benchmarks/multi-axis-2.29.md#engineering-results)
  with the cost of grouping once and reusing that buffer.

## Reduce one array axis

**New in 2.27.0.** Use `AlgebraLib.NDArrays` for these methods.
In [Example 63](../../../examples/63_center_trials.pas), the axes are
trial, sample and channel. Compute the mean over samples (axis 1).
Keep the axis to broadcast the result back over the readings.

```pascal
program CenterChannels;
{$mode objfpc}{$H+}
uses AlgebraLib.NDArrays;
var
  A, Centered: TDoubleNDArray;
  Peak: TIndexNDArray;
begin
  A := TDoubleNDArray.FromValues([2,2,3],
    [2,2,1.5, 8,5,3, 14,8,4.5, 20,11,6]);
  Centered := A.Subtract(A.Mean(1, True));
  Peak := A.ArgMax(1);
  WriteLn(Centered.ValueAt([1,0,0]):0:1);
  WriteLn(Peak.ValueAt([1,0]));
end.
```

Expected output:

```text
-3.0
1
```

`Mean(1, True)` gives shape [2,1,3]. Trial 1's channel zero has mean
17, so its first centered reading is 14 − 17 = −3. Dropping the sample
axis gives [2,3]. Here the trial and sample counts are equal, so that
shape also broadcasts but selects the wrong mean and returns 9.

Every reduction accepts a zero-based `Axis`. `KeepDims` defaults to
`False` and removes that axis. Pass `True` to retain it at length one.
A vector reduces to a scalar by default. Read it with `ValueAt([])`.

| Method | Result along the chosen axis |
| --- | --- |
| `Sum`, `Mean` | Compensated sum or arithmetic mean |
| `Min`, `Max` | Smallest or largest value |
| `ArgMin`, `ArgMax` | Zero-based position of the first minimum or maximum |
| `PopulationVariance`, `PopulationStandardDeviation` | Use all N observations and divide by N before any square root |
| `SampleVariance`, `SampleStandardDeviation` | Estimate from a sample and divide by N − 1 before any square root |

Index methods return an immutable `TIndexNDArray` with `Rank`,
`ElementCount`, `Shape`, `ValueAt` and `ToArray`. Both exports are
detached copies. All other results are `TDoubleNDArray` values.

An empty line has sum zero. Sample statistics require two observations
and other operations require one. If another axis has extent zero,
the result is empty and there are no lines to check. A scalar input
has no axis. Invalid axes, insufficient data, nonfinite inputs and
overflowing results raise `ENDArrayError`. See the
[reduction contract](../../../tasks/spec-2.27.md) for range and size rules.

Reductions scan the existing array directly. The
[measurements](../../../benchmarks/array-reductions-2.27.md#phase-3-engineering-evidence)
cover the result shape and values. Centering also allocates the full
array returned by `Subtract`.

## Core Types

### Exception

```pascal
EMatrixError = class(Exception);
```

Raised on dimension mismatches, singular matrices, invalid indices, and other matrix errors.

### Storage

```pascal
TMatrixArray = array of array of Double;
```

Underlying 2-D array type used by the concrete implementation.

### Decomposition Records

| Record | Fields | Factorisation |
|--------|--------|--------------|
| `TLUDecomposition` | `L, U: IMatrix; P: array of Integer` | PA = LU |
| `TQRDecomposition` | `Q, R: IMatrix` | A = QR |
| `TEigenDecomposition` | `EigenValues: array of Double; EigenVectors: IMatrix` | A = VDV⁻¹ |
| `TSVD` | `U, S, V: IMatrix` | A = USVᵀ |
| `TCholeskyDecomposition` | `L: IMatrix` | A = LLᵀ |
| `TEigenpair` | `EigenValue: Double; EigenVector: IMatrix` | Single (λ, v) pair |

All records expose a `ToString: string` method for easy debugging.

### Iterative Solver Enum

```pascal
TIterativeMethod = (imConjugateGradient, imGaussSeidel, imJacobi);
```

### Vector APIs (`AlgebraLib.Vectors`)

```pascal
IVector = IMatrix;     // A vector is a 1-row or 1-column IMatrix
TVector = TMatrixKit;  // Concrete type for construction
```

The matrix-vector API remains the compatibility-oriented API. For contiguous
real or complex arrays, `AlgebraLib.Vectors` also re-exports:

```pascal
TRealVector = TDoubleArray;
TComplexVector = TComplexArray;
TVectorKit = class;
```

`TVectorKit` provides allocation-returning `Add`, `Subtract`,
`ElementWiseMultiply`, `ElementWiseDivide`, `Scale`, and `Axpy` operations,
plus compensated `Sum`/`Dot`, `Mean`, `Min`, `Max`, stable `Norm2`, and
`Normalize` for real vectors. Its complex overloads add non-conjugating `Dot`
and Hermitian `DotConjugate`.

Every allocating transform also has an `...Into` variant, for example:

```pascal
var Destination: TRealVector;
begin
  SetLength(Destination, Length(A));
  TVectorKit.AxpyInto(0.5, A, B, Destination); // Destination := 0.5*A + B
end;
```

`Destination` is a `var` parameter so a correctly sized existing dynamic array
is reused rather than replaced. Elementwise `...Into` transforms may use one
of their inputs as the destination. Inputs must be finite and paired vectors
must have equal length; empty-vector sums, dots, and norms are zero, while
`Mean`, `Min`, `Max`, and zero-vector normalization raise `EVectorError`.

### Read interleaved channels

A recording with three sensors stores one frame as `[left, middle, right]`.
Use `TRealVectorView.Channel` to read one sensor without allocating a
second array. The channel index starts at zero. Import `AlgebraLib.Vectors`
or `AlgebraLib.VectorKernels`.

```pascal
program SensorMean;
{$mode objfpc}{$H+}
uses AlgebraLib.Vectors;
var
  Recording: TRealVector;
  Middle: TRealVectorView;
begin
  Recording := TRealVector.Create(10, 3, 20, 11, 5, 21);
  Middle := TRealVectorView.Channel(Recording, 1, 3);
  WriteLn('Mean = ', Middle.Mean:0:1);
end.
```

Expected output:

```text
Mean = 4.0
```

Use `Slice(Recording, 4, 2, -3)` to read that channel backwards, starting
at flat index four. `Count` is the number of samples. `At(0)` returns five
for the reversed slice. The stride counts elements. It must be nonzero,
and both ends must fit. `Channel` requires a positive frame width, a
valid channel number and complete frames.

A view keeps the allocation alive. Assigning `nil` to `Recording` or
resizing it leaves the view on the original allocation. Changing an element
through a shared array changes what the view reads. Synchronize writers.
A short selection can retain a large recording. Use `ToVector` to take a
snapshot, then release all views with `Default(TRealVectorView)` or let
them go out of scope.

`Sum`, `Mean` and `Norm2` read only the selected samples. Empty views have
zero sum and norm. `Mean` requires at least one sample. Numeric operations
reject nonfinite selected values. `CopyInto` preserves the original bits.
`ScaleInto` checks all samples and the finite factor before writing.
Both procedures reuse an independent buffer of the right size and raise
`EVectorError` if it shares the view's backing array. Other aliases to the
output observe writes. Use [Example 67](../../../examples/67_strided_channels.pas)
for a complete report.

For repeated passes over widely spaced samples, measure the cost of
gathering once. The [channel study](../../../benchmarks/channel-2.32.md)
shows when copying can pay for itself.

### Transform real vectors

Version 2.31.0 adds four elementwise operations for contiguous
`TRealVector` data. Import `AlgebraLib.Vectors` or `AlgebraLib.VectorKernels`.
Use the function when you need a new array. Use the procedure to reuse a
buffer across reports or to transform the input in place.

| Function | Reusable procedure | Input and result |
| --- | --- | --- |
| `Sin(X)` | `SinInto(X, Destination)` | Sine of radians in the inclusive range −65,536 to 65,536 |
| `Exp(X)` | `ExpInto(X, Destination)` | Natural exponential up to an input of 709.78271289338397. Underflow may produce a subnormal or zero |
| `Ln(X)` | `LnInto(X, Destination)` | Natural logarithm of strictly positive values |
| `Sqrt(X)` | `SqrtInto(X, Destination)` | Nonnegative square root, preserving negative zero |

[Example 66](../../../examples/66_vector_transforms.pas) calibrates three
power readings, reports log power relative to one watt and computes RMS
voltage across a one-ohm load. When the last reading drops to zero, the
caller keeps the previous report. A zero input to `LnInto` raises
`EVectorError` even when it appears at the end of a long vector.

```pascal
program PhaseSamples;
{$mode objfpc}
uses AlgebraLib.Vectors;
var Angles: TRealVector;
begin
  Angles := TRealVector.Create(0, Pi / 2, -Pi / 2);
  TVectorKit.SinInto(Angles, Angles);
  WriteLn(Angles[1]:0:1, ' ', Angles[2]:0:1);
end.
```

Expected output:

```text
1.0 -1.0
```

All four operations preserve order and length, including empty input.
An allocating function returns independent storage. When destination
length matches input length, the procedure writes to that array without
allocating. Any other variable pointing to it sees those writes. A resize
leaves other aliases to the old array intact.

Each operation checks the complete input before writing. NaN, infinity,
a domain error or exponential overflow raises `EVectorError` and preserves
the destination. Sine and square root preserve the sign of zero. Use the
normal Free Pascal floating-point environment. Nonempty calls require
round-to-nearest with denormal, underflow and precision exceptions masked.
A different setting raises `EVectorError` before any writes. The library
leaves your settings alone.

Inside a `with TVectorKit do` block or a descendant, write `System.Sin`,
`System.Exp`, `System.Ln` and `System.Sqrt` for scalar calls. The vector
method names take precedence there.

### Decomposition Entry Point (`AlgebraLib.Determinants`)

```pascal
TIterSolverMethod = TIterativeMethod;
```

The decomposition records retain their original names from
`AlgebraLib.Matrices`: `TLUDecomposition`, `TQRDecomposition`,
`TEigenDecomposition`, `TSVD`, `TCholeskyDecomposition`, and `TEigenpair`.
`AlgebraLib.Determinants` provides the focused import path and the one explicit
enum alias shown above; it does not declare shortened record aliases such as
`TLUDecomp` or `TSVDecomp`.

---

## IMatrix Interface

Arithmetic, transformations, decompositions, and matrix functions return new
matrices. `SetValue` and `SetSubMatrix` are explicit in-place mutators; the
sparse implementation also exposes mutating storage methods.

### Dimensions

| Method | Returns | Notes |
|--------|---------|-------|
| `GetRows` | `Integer` | Number of rows |
| `GetCols` | `Integer` | Number of columns; 0 for empty matrix |
| `GetValue(Row, Col)` | `Double` | 0-based indices; raises `EMatrixError` if out of bounds |
| `SetValue(Row, Col, Value)` | — | 0-based indices; raises `EMatrixError` if out of bounds |

### Basic Arithmetic

| Method | Parameters | Description |
|--------|-----------|-------------|
| `Add` | `Other: IMatrix` | Element-wise A + B; dimensions must match |
| `Subtract` | `Other: IMatrix` | Element-wise A − B; dimensions must match |
| `Multiply` | `Other: IMatrix` | Matrix multiplication A × B; uses cache-aware block algorithm |
| `ScalarMultiply` | `Scalar: Double` | k × A for every element |
| `ElementWiseMultiply` | `Other: IMatrix` | Hadamard product; dimensions must match |
| `ElementWiseDivide` | `Other: IMatrix` | Element-wise quotient; dimensions must match and divisors must be non-zero |

### Transformations

| Method | Description |
|--------|-------------|
| `Transpose` | Aᵀ |
| `Inverse` | A⁻¹ via LU decomposition; raises `EMatrixError` if singular or non-square |
| `PseudoInverse` | Moore-Penrose A⁺ via SVD |

### Matrix Functions

| Method | Parameters | Description |
|--------|-----------|-------------|
| `Exp` | — | Matrix exponential e^A via adaptive scaling-and-squaring Taylor series; square finite matrices only; raises if the result cannot be represented |
| `Power` | `Exponent: Double` | Integer powers use exponentiation by squaring; fractional powers use the symmetric eigendecomposition and require a positive-definite matrix |

### Matrix Properties (scalar results)

| Method | Returns | Notes |
|--------|---------|-------|
| `Determinant` | `Double` | LU-based determinant; square matrices only |
| `Trace` | `Double` | Sum of diagonal elements; square matrices only |
| `Rank` | `Integer` | Via pivoted Gaussian elimination with a matrix-scale-relative tolerance |
| `NormOne` | `Double` | Maximum absolute column sum |
| `NormInf` | `Double` | Maximum absolute row sum |
| `NormFrobenius` | `Double` | Square root of the sum of squared elements |
| `Condition` | `Double` | 1-norm condition estimate, `NormOne * Inverse.NormOne` |

### Type Checks

```pascal
function IsSquare: Boolean;
function IsSymmetric: Boolean;
function IsDiagonal: Boolean;
function IsTriangular(Upper: Boolean = True): Boolean;
function IsPositiveDefinite: Boolean;
function IsPositiveSemidefinite: Boolean;
function IsOrthogonal: Boolean;
function IsVector: Boolean;
function IsRowVector: Boolean;
function IsColumnVector: Boolean;
```

### Decompositions

| Method | Returns | Description |
|--------|---------|-------------|
| `LU` | `TLUDecomposition` | PA = LU with partial pivoting |
| `QR` | `TQRDecomposition` | A = QR via Gram-Schmidt |
| `EigenDecomposition` | `TEigenDecomposition` | Real symmetric matrices use Jacobi rotations; real 2×2 nonsymmetric matrices are handled analytically |
| `SVD` | `TSVD` | A = USVᵀ |
| `Cholesky` | `TCholeskyDecomposition` | A = LLᵀ; symmetric positive-definite matrices only |

### Linear System Solvers

| Method | Parameters | Description |
|--------|-----------|-------------|
| `SolveIterative` | `B: IMatrix; Method := imConjugateGradient; MaxIterations := 1000; Tolerance := 1e-10` | Iterative solve for a column-vector right-hand side; conjugate gradient assumes symmetric positive-definite A |
| `PseudoInverse` | none | Moore-Penrose pseudoinverse; use `A.PseudoInverse.Multiply(B)` for least-squares solutions |

The compatibility `IMatrix` interface has no direct `SolveLinear` method.
New code can use the typed [`Solve(A, B)` path](typed-dense-matrices.md), which
factors the coefficient matrix instead of forming its inverse. Existing code
can opt in through `TDenseDoubleMatrix.FromIMatrix`.
`SolveIterative` raises `EMatrixError` if the selected method exhausts
`MaxIterations`; it never silently returns an unconverged last iterate.

### Vector Operations (single-row or single-column matrices)

| Method | Returns | Notes |
|--------|---------|-------|
| `DotProduct(Other)` | `Double` | Inner product; vectors must have the same length |
| `CrossProduct(Other)` | `IMatrix` | 3-element vectors only |
| `Normalize` | `IMatrix` | Unit vector; raises `EMatrixError` if zero magnitude |

### Statistical Methods

| Method | Returns |
|--------|---------|
| `Mean(Axis := -1)` | 1×1 overall mean for `-1`, 1×Cols column means for `0`, or Rows×1 row means for `1` |
| `Covariance` | Cols×Cols sample covariance matrix; rows are observations |
| `Correlation` | Cols×Cols correlation matrix; a zero-variance column produces zeros |

### Submatrices and Dominant Eigenpair

```pascal
function GetSubMatrix(StartRow, StartCol, NumRows, NumCols: Integer): IMatrix;
procedure SetSubMatrix(StartRow, StartCol: Integer; const SubMatrix: IMatrix);
function PowerMethod(MaxIterations: Integer = 100;
  Tolerance: Double = 1e-10): TEigenpair;
```

All indices are zero-based. `SetSubMatrix` mutates the receiving matrix.
`PowerMethod` returns the dominant real eigenpair and requires a square matrix.
It validates positive controls and raises `EMatrixError` if normalization or
convergence fails.

---

## TMatrixKit — Factory Methods

`TMatrixKit` is the concrete class that implements `IMatrix`. Its constructor
creates a zero-filled dense matrix; class functions provide specialised forms.

```pascal
constructor Create(Rows, Cols: Integer);
class function Identity(N: Integer): IMatrix;
class function Zeros(Rows, Cols: Integer): IMatrix;
class function Ones(Rows, Cols: Integer): IMatrix;
class function CreateFromArray(const Data: TMatrixArray): IMatrix;
class function CreateSparse(Rows, Cols: Integer): IMatrix;
class function CreateDiagonal(const Values: array of Double): IMatrix;
class function CreateBandMatrix(Size, LowerBand, UpperBand: Integer): IMatrix;
class function CreateSymmetric(const Data: TMatrixArray): IMatrix;
class function CreateHilbert(Size: Integer): IMatrix;
class function CreateToeplitz(const FirstRow, FirstCol: TDoubleArray): IMatrix;
class function CreateVandermonde(const Vector: TDoubleArray): IMatrix;
class function CreateRandom(Rows, Cols: Integer; Min, Max: Double): IMatrix; overload;
class function CreateRandom(Rows, Cols: Integer; Min, Max: Double;
  Seed: LongWord): IMatrix; overload;
```

`CreateBandMatrix` fills the requested band with ones. `CreateSymmetric` reads
the lower triangle of `Data` and mirrors it. `CreateToeplitz` returns a
`Length(FirstCol)` by `Length(FirstRow)` matrix and requires matching first
elements.

### Sparse Matrices

`TMatrixKitSparse` stores non-zero entries in row-major order. `GetValue` and
`SetValue` are available through `IMatrix`; zero (within `1e-15`) removes an
entry. The concrete class additionally exposes:

```pascal
procedure AddElement(Row, Col: Integer; Value: Double); // set/replace, not accumulate
procedure CompactStorage;
```

Sparse lookup and insertion are linear in the number of stored entries, and
`Add` currently returns a dense matrix.

---

## Quick Start

For new dense code, start with the
[typed dense five-minute guide](typed-dense-matrices.md#60-second-solve). The
following example documents the retained compatibility API.

```pascal
uses AlgebraLib.Matrices;

var
  A, B, C: IMatrix;
  LU: TLUDecomposition;
begin
  A := TMatrixKit.CreateFromArray([[1,2],[3,4]]);
  B := TMatrixKit.Identity(2);

  C  := A.Multiply(B);                // C = A × I = A
  LU := A.LU;                         // PA = LU

  Writeln('Det = ', A.Determinant:0:4);  // -2.0
  Writeln('Rank = ', A.Rank);            // 2
end.
```

Expected output:

```text
Det = -2.0000
Rank = 2
```

## Design Notes

- **Mostly value-oriented** — calculations return new `IMatrix` instances;
  the explicitly named setters mutate their receiver.
- **Interface-based** — depend on `IMatrix`, not on `TMatrixKit`, for flexibility.
- **Cache-aware blocking** — matrix multiplication uses cache-aware blocking and bounded parallel workers when the operation count justifies thread startup. Unix callers without an installed thread manager automatically use the serial path.
- **Numerically stable** — LU uses partial pivoting and preserves prior L multipliers across row swaps; singularity and rank tolerances are relative to matrix scale.
- **Explicit convergence** — iterative solves and matrix exponential evaluation raise `EMatrixError` when they cannot converge or produce a finite representable result.
- **Real eigensystem contract** — the API raises `EMatrixError` for complex spectra, defective matrices, and unsupported nonsymmetric matrices larger than 2×2 instead of returning misleading real approximations.
- **Reproducible random matrices** — the seeded `CreateRandom` overload uses local state and does not change the process-wide `RandSeed`; the compatibility overload uses caller-managed global state and never calls `Randomize`.

## Common mistakes

- **Inverse versus solve.** For `A*X = B` prefer `Solve(A, B)` or a reusable
  factor instead of forming `A.Inverse`; inversion is not the recommended way
  to solve a system.
- **Square-only LU solves.** The pivoted-LU `Solve` path handles square
  systems; use QR least squares or SVD minimum norm for tall, wide, or
  rank-deficient problems.
- **Real eigensystems are limited.** The compatibility API raises
  `EMatrixError` for complex spectra, defective matrices, and nonsymmetric
  cases larger than 2×2 rather than returning misleading real approximations.
- **Compatibility versus typed.** `IMatrix` remains the double-real,
  nested-storage compatibility path; new dense code should use the typed dense
  API.
