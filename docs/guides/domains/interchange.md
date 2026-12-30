# Numerical interchange and inspection

`MathBase.Interchange` is an optional unit for invariant text, delimited text,
Matrix Market, versioned binary persistence, typed metadata, and concise
summaries. `InterchangeLib.Models` adds separate versioned adapters for a small
set of fitted/stateful models. Numerical core units do not depend on either
interchange unit.

Maturity: **stable for the dense and sparse real/complex, RNG-state, and
selected model formats documented here**.

## Learning routes

### Beginner route

Copy and run the [in-memory double-matrix round trip](#60-second-round-trip).
It prints `round trip value = 4.0`. Saving allocates stream payload bytes;
loading validates the complete payload before returning a new typed matrix.

### Common tasks and algorithm choice

| Task | Start with | Contract or failure guidance |
| --- | --- | --- |
| Human-readable vector/matrix text | invariant or delimited helpers | [Choose a format](#choose-a-format) |
| Exchange with numerical tools | Matrix Market | [Text forms](#text-forms) |
| Exact typed numerical round trip | binary save/load pair | [Binary format](#binary-format-version-1) |
| Reproducible RNG replay | random-state binary pair | [Binary format](#binary-format-version-1) |
| Selected fitted model | `InterchangeLib.Models` pair | [Model persistence](#selected-model-persistence) |

### Advanced route

Run [example 20](../../../examples/20_interchange_replay.pas) for matrix/RNG replay
and [example 22](../../../examples/22_sparse_end_to_end.pas) for Matrix Market sparse
exchange. All conversions are named, allocate independent results, and retain
the source scalar precision unless an explicitly named conversion is chosen.

## 60-second round trip

```pascal
uses
  Classes, AlgebraLib.DenseMatrices, MathBase.Interchange;

var
  Stream: TMemoryStream;
  A, B: IDenseDoubleMatrix;
begin
  A := TDenseDoubleMatrix.FromValues(2, 2, [1.0, 2.0, 3.0, 4.0]);
  Stream := TMemoryStream.Create;
  try
    SaveBinary(Stream, A);
    Stream.Position := 0;
    B := LoadDoubleMatrixBinary(Stream);
    WriteLn('round trip value = ', B[1, 1]:0:1);
  finally
    Stream.Free;
  end;
end.
```

Expected output:

```text
round trip value = 4.0
```

See [example 20](../../../examples/20_interchange_replay.pas) for matrix and random
state replay. [Example 22](../../../examples/22_sparse_end_to_end.pas) performs a
sparse Matrix Market round trip before an iterative solve.

## Choose a format

| Need | Format/API | Important contract |
| --- | --- | --- |
| Pasteable configuration | `DoubleVectorToInvariant`, `ComplexVectorToInvariant`, `DenseMatrixToInvariant` | Locale independent; finite values only |
| Simple table interchange | `WriteDelimitedMatrix`, `ReadDelimitedMatrix` | Dense rectangular numeric rows; caller-selected delimiter |
| Other numerical tools | `WriteMatrixMarket`, `ReadMatrixMarketDouble`, `ReadMatrixMarketComplex` | Matrix Market dense `array`, `real`/`complex`, `general` subset |
| Sparse exchange with other tools | `WriteSparseMatrixMarket`, `ReadSparseMatrixMarketDouble`, `ReadSparseMatrixMarketComplex` | Matrix Market coordinate double-real/double-complex `general`; canonical entries only |
| Large exact round trip | `SaveBinary`, typed `Load...Binary` | Versioned, little-endian scalar payload and CRC-32 |
| Exact typed sparse round trip | `SaveSparseBinary`, `LoadSparseSingleBinary`, `LoadSparseDoubleBinary`, `LoadSparseSingleComplexBinary`, `LoadSparseComplexBinary` | Versioned CSR/CSC metadata, all four scalar paths, CRC-32 |
| Reproducible simulation | `SaveRandomStateBinary`, `LoadRandomStateBinary` | Exact four-word `TLocalRandom` state |
| Logging/debugging | `Summarize` | Shape/type metadata plus bounded values |
| Programmatic inspection | `Describe` | `TValueMetadata` kind, scalar type, shape, and element count |
| Selected fitted/stateful models | `InterchangeLib.Models` | Separate model magic/version/kind, resource cap, and CRC-32 |

Delimited input is the numeric rectangular subset: it does not interpret
headers, dates, categories, missing fields, or quoted embedded delimiters.
Dense Matrix Market uses array real/complex general. Sparse Matrix Market uses
coordinate real/complex general, one-based file coordinates, and rejects
duplicates and explicit stored zeros. Pattern, integer, symmetric, Hermitian,
and skew-symmetric variants are rejected. Metadata uses the public
`TInterchangeValueKind` and `TInterchangeScalarType` enums.

## Binary format version 1

Every object starts with:

- eight-byte magic `MFPBIN1` plus a zero byte;
- little-endian unsigned 16-bit format version;
- scalar/storage kind and one reserved byte;
- little-endian unsigned 64-bit rows, columns, and payload byte count;
- little-endian CRC-32 of the payload; and
- row-major IEEE binary64 real values, interleaved real/imaginary binary64
  values, four unsigned 64-bit RNG state words, or a sparse payload.

A sparse payload contains format and stored-zero-policy tags, checked
`SizeInt` shape/nonzero metadata encoded as little-endian 64-bit integers,
the complete outer-pointer and inner-index arrays, then IEEE binary32/binary64
real or interleaved complex values matching the kind tag. Readers validate the
CSR/CSC canonical invariants after checksum validation and before returning an
interface.

The format is endian-defined and does not write Pascal record memory layouts.
It therefore avoids ABI padding and host-endian ambiguity.

Loaders validate magic, version, kind, dimension products, platform address
limits, caller element/nonzero and sparse dimension limits, payload byte count,
truncation, checksum, and finite scalar values. Sparse loaders additionally validate
format, zero policy, outer terminal/counts, sorted in-range indices, duplicate
absence, and policy-compatible zeros. Only after those checks does a loader
return a new array/matrix/state. There is no destination to partially mutate.

`DEFAULT_MAX_INTERCHANGE_ELEMENTS` and `DEFAULT_MAX_SPARSE_DIMENSION` are both
16,000,000. Dense loaders apply the element limit to the total scalar count.
Sparse loaders apply the nonzero limit to the stored nonzero count and apply the
dimension limit independently to each axis before allocating outer-pointer
arrays, reading payloads, or constructing builders. Pass a smaller limit when
processing untrusted input with a known expected shape. A larger caller limit
does not bypass `SizeInt`, byte-count, or address-space checks.

## Text forms

- Complex scalar: `(real,imaginary)`.
- Real vector: `[value,value,...]`.
- Complex vector: `[(real,imaginary);(real,imaginary);...]`.
- Dense real matrix: `[row values;row values]`, with commas between columns.

`ParseComplexInvariant`, `ParseDoubleVectorInvariant`,
`ParseComplexVectorInvariant`, and `ParseDenseMatrixInvariant` use a fixed dot
decimal separator. Locale-aware presentation belongs in application code.
NaN and Infinity are rejected so persistence cannot silently introduce
non-finite numerical state.

## Ownership, allocation, and thread safety

Streams are borrowed synchronously and never retained. Write functions do not
close or reposition a stream after their payload. Read functions start at the
current position and stop after one binary object or at end-of-stream for text
formats.

Results own independent arrays or typed dense/sparse storage. Binary validation
uses a payload buffer before construction, so peak memory is approximately
payload plus result. Text writers build and validate the complete representation
before writing it; an unsupported explicit sparse zero therefore does not
partially modify the stream. Functions are reentrant when callers do not
concurrently mutate the same stream.

`EInterchangeError` names the failing operation and violated format or limit.
I/O errors from an underlying stream may also propagate.

Malformed magic/version/kind metadata, truncated payloads, CRC mismatches,
non-canonical sparse entries, non-finite text values, and configured resource
limit violations raise before a matrix, state, or model is returned. A stream
may already contain bytes if the stream itself raises during a write; callers
needing transactional file replacement should write a temporary file and
rename it after success.

## Selected model persistence

`InterchangeLib.Models` provides these explicit adapters:

| Model | Save/load | Persisted state |
| --- | --- | --- |
| `TCubicSplineInterpolator` | `SaveCubicSpline` / `LoadCubicSpline` | boundary kind, knots, values, and polynomial coefficients |
| `TStreamingFIR` | `SaveStreamingFIR` / `LoadStreamingFIR` | coefficient snapshot and current history |
| `TStandardizationModel` | `SaveStandardization` / `LoadStandardization` | fitted means and positive scales |
| `TScalarKalmanFilter` | `SaveScalarKalman` / `LoadScalarKalman` | configuration, current estimate, and covariance |
| `TGLMPredictionModel` | `SaveGLMPrediction` / `LoadGLMPrediction` | family/link, design coefficients, required offset/exposure kinds |
| `TPLSPredictionModel` | `SavePLSPrediction` / `LoadPLSPrediction` | original-unit coefficients and separate intercept |
| `TStreamingSOSFilter` (2.24.0 candidate) | `SaveStreamingSOS` / `LoadStreamingSOS` | Ordered coefficients and two delays per section |
| `TPolyphaseResampler` (2.24.0 candidate) | `SavePolyphaseResampler` / `LoadPolyphaseResampler` | Revision, reduced ratio, phase, history and lifecycle |

The model envelope is version 1, little endian, kind tagged, and CRC-32
protected. Loaders enforce payload/element caps, validate the complete object,
and construct a new model only after validation succeeds. They work with
streams that return partial reads. `SummarizeCubicSpline`,
`SummarizeStreamingFIR`, `SummarizeStandardization`, and
`SummarizeScalarKalman` report bounded structural state without dumping an
unbounded payload.

`DEFAULT_MAX_MODEL_ELEMENTS` is the default adapter cap;
`EModelInterchangeError` identifies model-envelope/schema failures.

These adapters are deliberately separate from the numerical units, so using a
spline, filter, standardizer, or Kalman filter never pulls persistence into
the numerical dependency graph. The schema does not dump Pascal record memory
and therefore does not depend on record padding.

Project a successful GLM fit with `TGLMKit.ToPredictionModel`, or a fitted PLS
model with `TPLSKit.ToPredictionModel`. Projection validates the fit and copies
its coefficients. These records belong to numerical units; prediction needs no
interchange dependency. Loading returns prediction records without creating
training diagnostics or a fit status.

GLM new rows retain fitted design-column order and the explicit intercept
column. Supply the recorded offset/exposure kinds for those new rows; frequency
weights are training inputs. PLS coefficients and intercept already incorporate
training centering/scaling. Predict on original-unit columns in fitted order,
without applying another standardization transform.

[Example 51](../../../examples/51_prediction_persistence.pas) fits, projects,
saves, reloads and checks both models. Pass an output directory to write two
artifacts. The [separate consumer](../../../tests/consumers/PredictionConsumer.lpr)
loads only those artifacts and new rows and verifies GLM 8 and PLS 223.
`python tools/check_prediction_persistence.py` compiles and runs both programs
in separate directories and is included in release qualification.

The [schema decision](../../decisions/0004-prediction-model-persistence.md)
defines model kinds 5 and 6. Existing kinds 1–4 retain their version and bytes.
Prediction loaders reject unknown conventions, incompatible family/link or
exposure flags, nonfinite values, empty vectors, corrupt/truncated payloads and
trailing payload bytes. Positive element and byte limits are checked before
allocation. These formats store indexed columns, not semantic feature names,
training rows, scores, standard errors or executable objects.

## Streaming DSP checkpoints

Available in the 2.24.0 candidate. Choose the SOS adapter for a cascade of
second-order sections and the [resampler adapter](engineering.md#checkpoint-a-resampler)
for fixed-rate conversion. A recorder that uses both must save them at
the same boundary. Stop after a completed block, before calling `Flush`.

1. Call `SaveStreamingSOS(Stream, Filter)` then
   `SavePolyphaseResampler(Stream, Rate)`. Neither operation advances
   the source model. Store the input cursor and already emitted output
   consistently with the checkpoint.
2. In the reader, call `Filter := LoadStreamingSOS(Stream, 14)` then
   `Rate := LoadPolyphaseResampler(Stream, 48)` for the two-section,
   2/3 example. Each loader consumes one object from the current position,
   works with short nonseekable reads and returns an independent record.
3. Feed only unread inputs through the restored stages. Append their
   output to the existing recording and flush once at the end.

The optional `MaxElements: QWord` on each loader defaults to
`DEFAULT_MAX_MODEL_ELEMENTS` (16,000,000). Supply a positive limit.
Count seven Doubles per SOS section or one per history sample.
Regenerated taps use additional memory. The example occupies 144 + 442
bytes. See [ADR 0005](../../decisions/0005-streaming-dsp-checkpoints.md)
for kinds 7 and 8, bounds and the filter revision policy.

Malformed data, unstable sections, invalid saves and exceeded limits
raise `EModelInterchangeError`. Underlying I/O exceptions propagate.
Failed reads can advance the stream. Failed writes can leave partial
files. Synchronize access and use atomic replacement where needed.
Protect checkpoints like the recording because history contains samples.

### Run the restart example

[Example 60](../../../examples/60_streaming_dsp_checkpoints.pas) runs
in memory without arguments. After building the examples, run these
commands from the repository root using new output paths. The writer
creates or replaces both files. The reader needs only `state.mfp`
and generates the synthetic suffix starting at input index 2,402.

```sh
example-bin/60_streaming_dsp_checkpoints --write state.mfp prefix.bin
example-bin/60_streaming_dsp_checkpoints --resume state.mfp suffix.bin
example-bin/60_streaming_dsp_checkpoints --control whole.bin
cat prefix.bin suffix.bin | cmp - whole.bin
```

The sample files hold raw native Doubles for this comparison. Expect
1,602 prefix outputs, 1,599 more before flush and 32 on flush. The
[output checker](../../../tools/check_example_output.py) performs this
comparison across separate processes on Linux and Windows. Expect exact
bits on the same build with the same floating-point mode. Cross-target
qualification checks counts and delay exactly and uses scaled error at
most 1e−11 on the bounded fixtures. Arbitrary signals and different
compiler or library versions have no general bitwise guarantee.

## Bounded expression evaluation

`MathBase.Expressions` evaluates opt-in arithmetic over caller-supplied finite
scalar, vector, and dense-matrix symbols. `TExpressionValue` snapshots vector
and matrix bindings; `TExpressionLimits` caps text length, parser depth,
operation count, and produced elements.

`TExpressionValueKind` distinguishes `evScalar`, `evVector`, and `evMatrix`;
`TExpressionSymbols` is the owned symbol-array alias. `EExpressionError`
identifies parse, type, shape, arithmetic, and resource failures.

The supported language contains scalar arithmetic, elementwise compatible
arithmetic, unary elementary functions, `dot`, `matmul`, and `transpose`.
Vectors and matrices enter through bindings rather than text literals. There
is no assignment, loop, recursion, file, environment, process, network, or
user callback primitive. Unknown names, shape errors, division by zero,
non-finite results, and exhausted limits raise `EExpressionError` before a
result is returned. This is a bounded mathematical evaluator, not a general
Pascal or scripting runtime.

## Open persistence families

The current format does not promise decomposition or preconditioner factors, arbitrary
model graphs, decision forests, multivariate Kalman filters, or general filter
objects as stable formats. Adding one requires a separate versioned schema and
compatibility tests; raw Pascal record dumps are not accepted as persistence.

## Common mistakes

- **Persistence rejects malformed input.** Loaders validate magic, version,
  checksum, shapes, limits, and finite values before returning; a corrupt
  stream raises rather than producing a partial result.
- **Invariant text is locale-independent.** The `...ToInvariant` and
  `Parse...Invariant` helpers use a fixed decimal separator; locale-aware
  presentation belongs in application code.
- **Streams are borrowed.** Interchange functions use the caller's stream
  synchronously and never retain it; write a temporary file and rename it for
  transactional replacement.
- **Only selected models persist.** `InterchangeLib.Models` covers the
  documented spline, FIR, standardizer, scalar Kalman, GLM/PLS prediction
  and streaming DSP adapters. General object graphs remain unsupported.
