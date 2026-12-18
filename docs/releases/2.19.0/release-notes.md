# mathlib-fp 2.19.0 release candidate

This candidate adds optional SSE2 acceleration for real Double matrix
products on Windows and Linux x86-64. Existing applications can keep
their current build. The [published stable version](../2.18.0/release-notes.md)
is 2.18.0.

## Trying the candidate

Check out `codex/2.19-simd-dense`. Rebuild your application and units
with `-B -dMFP_DENSE_SSE2` and a separate unit output directory. For
Lazarus, rebuild the package with the same define. To return to portable
Pascal, omit the define and rebuild. No external library is required.

`MultiplyBlockedInto`, the blocked branch of `MultiplyAutoInto` and
`MultiplyParallelInto` share the kernel. It handles pairs of adjacent
columns with separate compensations and a scalar final column for odd
widths. The CPU check runs at initialization. Nondefault block sizes,
strided work, empty reductions, single-column results, other scalar kinds
and unsupported targets retain Pascal execution. Overlapping destinations
still use a temporary. Only the explicit parallel call starts workers.

## Compatibility and evidence

All 3,385 declarations across 56 units match the
[2.18.0 snapshot](../../reference/api/public-api-2.18.0.json).
The [2.19.0 reference](../../reference/api/reference-2.19.0.md) requires
no source migration. See the [support matrix](../../project/support.md)
and [build guide](../../guides/domains/portable-performance.md#opt-in-sse2-double-multiplication).

On the three primary shapes, the integrated serial blocked call ran
1.56–1.94× faster on Windows and 1.54–2.62× faster on Linux than
the matched scalar control. These ranges describe the measured machines
and shapes. See the [workflow](workflow-qualification.md),
[numerical evidence](numerical-evidence-provenance.md) and
[qualification status](qualification.md).
