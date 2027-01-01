# Comparing numerical workflows

## Scope and evidence

The first [vector study](vector-2.30.md) compares the v2.29.1 Pascal
kernels with checked NumPy expressions. The [release performance contract](../docs/releases/2.30.0/performance-evidence.json)
continues to measure internal regressions. Neither result measures MtxVec.
Before a competitive run, record the exact reference product, version,
edition, backend, licence and compiler for each row. Use MtxVec Core on a
shared supported Windows host where available and permitted. Keep any
other editions or add-ons separate. Use NumPy/SciPy, mrMath or OpenBLAS
as independently labelled references when suitable. Never infer a missing
result from a different library.

## Workload panel

Freeze inputs, sizes, error bounds, reference choice, hardware and a list
of flagship cases **before timing**. The initial planning panel follows.
Use one row per size, operation, scalar type and worker count. Start with
one worker and Double. Evaluate Single and complex paths separately.

| Workload | Proposed cases | Correctness and cost to record |
| --- | --- | --- |
| Vectors | Add and 1.5 X + Y at 1,024, 65,536, 1,048,576 and 10,000,000 | Exact dyadic results, finite checks, allocating and prepared outputs |
| Functions | Sin, Exp, Ln, Sqrt at the same lengths | High-precision grid, range and failure handling, time per element |
| Products | Square sizes 64, 256, 1,024 and 2,048 plus 128 × 512 × 256 | Scaled error, packing time, transpose and thread policy |
| Solves | LU, QR and Cholesky at 256 and 1,024 with 1 and 16 RHS | Scaled residual, conditioning, factorization and reuse times |
| Decompositions | Thin SVD of 1,024 × 64 and symmetric eigenpairs at 256 | Reconstruction, orthogonality and selected spectrum |
| FFT | Lengths 1,024, 4,093 and 65,536 | DFT fixture, normalization, round trip, plan creation and reuse |
| DSP | 48 kHz, 65 taps, blocks of 64 and 1,024, 48 to 32 kHz conversion | Response, delay, samples per second, per-block latency and restart |
| Statistics | 16 × 8 × 8,192 recordings, covariance and least squares | Independent moments, estimator divisor, fit residual, extra copies |

Candidate flagship cases are prepared Double AXPY at 1,048,576, the
1,024 square product and a reused 65,536-point FFT. Publish the full
panel even if some cases cannot run. For multiworker studies use
1, 2, 4 and 8 physical workers where available. Disable nested threading.

## Run and report

1. Record OS, CPU, clocks or power policy, affinity, compiler flags, ISA
   dispatch, data layout, seeds and a digest of every shared fixture.
   Include compilation and setup commands. Use licensing-compatible
   external drivers, with no vendor code in the runtime.
2. Validate both implementations before timing. Match precision, input
   checks, output reuse, error semantics and threads. Label mismatches
   explicitly and exclude them from paired claims. Measure setup, first
   call and steady state separately, with peak bytes and allocation calls
   measured outside timing. Report unavailable metrics as unknown.
3. Alternate implementation order over at least five batches in each of
   three fresh processes. Calibrate batches above timer noise. Publish
   raw samples, process medians and ranges. Use the median of paired
   Pascal/reference elapsed-time ratios on the same host. Below one
   means Pascal took less time. Repeat on a second host before generalizing.
4. Score each frozen panel separately. Count passing rows divided by
   **all** planned rows. A missing, mismatched or inaccurate result cannot
   earn a pass. Report missing coverage separately. Aim for ≤ 2× on 80%
   or more and ≤ 1.25× on every flagship row. Reject accuracy failures
   regardless of timing. Investigate repeated same-host regressions above
   5% against the previous release with paired reruns.
5. For each workflow, also record time from clean archive to first valid
   output, required setup, copies and any manual conversion. Link a
   runnable example, documented limitations and the next design decision.
