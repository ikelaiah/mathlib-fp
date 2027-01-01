# Vector mathematics proposal for 2.31

**Phase 1 complete.** See the [feasibility results](../benchmarks/vector-2.31.md)
for the classifier comparison, calibration and power report, and numerical
limits. The prototypes live in the benchmark directory. The public API and
the behavior of the released library are unchanged.

The [vector baseline](../benchmarks/vector-2.30.md)
shows a cost for repeated finite scans. Investigate the existing
`TVectorKit` validation first. Use sensor calibration followed by a log
transform of positive channel powers as the initial application. Measure
the user's scalar loop and current allocating and reusable paths before
adding names to the public API.

## Design recommendation

Carry the paired scan that resumes validation into Phase 2. Recheck the
1.2× target after integrating it. Keep the RTL path available for untested
targets. Resolve scalar name shadowing in both `Norm2` overloads, review
callers using `with`, and decide whether the proposed sine bound of
65,536 radians is useful enough to publish. Review nondefault rounding
and exception masks before promising atomic failure for the transforms.

## First experiment

1. Test the benchmark-only binary64 classifier against the current
   `IsNan` and `IsInfinite` pair. Generate values from every exponent,
   both signs, zero and nonzero mantissas, including quiet and signaling
   NaNs. Verify FPU exception behavior on Linux x86-64, Win64 and Win32.
   Preserve the first reported failure and validate before writing.
2. Compare separate and combined passes on length 0, 1, odd lengths,
   1,024, 65,536 and 1,048,576. Include shared buffers, exact aliases,
   invalid last elements and a prefilled destination. Keep size checks,
   error classes and ordinary finite results unchanged. Reject any change
   that alters a destination on invalid input.
3. Prototype contiguous Double `Sin`, `Exp`, `Ln` and `Sqrt` with
   allocating and `Into` forms. Proposed signatures follow
   `class function Ln(const X: TRealVector): TRealVector; static;` and
   `class procedure LnInto(const X: TRealVector; var D: TRealVector); static;`.
   Qualify scalar intrinsics as `System.Ln` etc. Check source compatibility
   and possible name shadowing before adopting this spelling.

## Proposed contract and gates

- Preserve length and index order. An empty input yields an empty output.
  Allocating calls return independent storage. Reuse a correctly sized
  destination with no steady-state allocations, including exact in-place
  use. A resized destination must not invalidate other aliases.
- Reject nonfinite values, logarithms of nonpositive numbers, negative
  square roots and exponential overflow with `EVectorError` before changing
  output. Preserve signed zeros for sine and square root. Test exponential
  underflow separately. Define and test the supported range for sine
  reduction before accepting the operation.
- Compare each element with independent 90-digit references. Proposed
  absolute error divided by max(1, |reference|) ≤ 2e-12, with additional
  relative checks for tiny normals and one-spacing checks on subnormals.
  Demonstrate a full calibration and power-reporting example, including
  how zero power is handled by the caller.
- Require reproducible improvements for any replacement classifier
  (proposed median ≥ 1.2× on the two larger lengths over three processes
  on both 64-bit hosts). Investigate repeatable regressions above 5%.
  Keep the existing implementation if semantics or measurements fail.
- Single precision, complex branches, strided storage, trigonometric
  families, power, clipping and expression fusion need separate evidence.
  No public names, worker defaults or ISA requirements are committed.
