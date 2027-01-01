# Vector baseline for the 2.30 review

For `D = 1.5 X + Y` on contiguous Double data, use
`TVectorKit.AxpyInto(1.5, X, Y, D)` with a correctly sized destination.
[The existing kernel](../src/AlgebraLib.VectorKernels.pas) checks both
inputs for nonfinite values before writing output. Staging two operations
with a reusable buffer removes allocations but still makes more passes.

## Reproduction

Run `python3 benchmarks/vector_baseline.py --numpy` in three fresh
processes. Omit `--numpy` for the Pascal-only study. Select custom lengths
with `--sizes 1024 65536 1048576`. The [driver](vector_baseline.py)
builds the [probe](VectorBaseline.lpr) in a temporary directory. The
[three runs](vector-linux-2.30.json) used Linux x86-64 on AMD EPYC 9V74,
FPC 3.2.2 with `-B -FcUTF8 -O3`, Python 3.12.14 and NumPy 2.3.5.
The vector implementation is unchanged from v2.29.1.

Use one worker, contiguous arrays, distinct buffers and dyadic data
`X[i] = ((i mod 1024) - 512)/512` and `Y[i] = ((i mod 257) - 128)/128`.
Every result must match exactly. Warm each method, double repetitions
until one calibration batch reaches 40 ms, then rotate eight timed
batches. Check every output after each batch. Pascal uses `GetTickCount64`,
Python uses `perf_counter_ns`. The table gives the median of the three
process medians in ns/element. The last column shows incremental peak
Pascal heap bytes for one warmed call at the largest size, measured
separately with [allocation hooks](BenchmarkAllocations.pas).

| Operation | 1,024 | 65,536 | 1,048,576 | Extra bytes |
| --- | ---: | ---: | ---: | ---: |
| Add | 15.26 | 14.54 | 20.27 | 8,388,672 |
| AddInto | 14.78 | 14.19 | 15.74 | 0 |
| Scale then Add | 23.60 | 25.75 | 34.57 | 16,777,344 |
| ScaleInto then AddInto | 22.41 | 21.22 | 25.51 | 0 |
| AxpyInto | 14.78 | 15.14 | 15.50 | 0 |
| Arithmetic alone | 1.34 | 1.36 | 1.68 | 0 |
| Two finite scans then arithmetic | 18.95 | 16.09 | 16.09 | 0 |
| Exponent-bit scans then arithmetic | 9.00 | 10.49 | 9.06 | 0 |
| NumPy checked add | 6.89 | 1.14 | 2.48 | unmeasured |
| NumPy checked multiply then add | 13.81 | 1.64 | 3.81 | unmeasured |

NumPy uses a reusable Boolean mask for `isfinite` on each input and
also checks the scaled intermediate in the chain. It reuses one output
for both steps. Pascal's two-step path uses a separate scratch vector.
NumPy calls run separately after Pascal and include Python dispatch.
Neither the order nor the hardware is controlled across processes.
These are exploratory observations for choosing work. They cannot
establish portable speed ratios or MtxVec parity.

## Decision

At 1,048,576 elements the public AxpyInto medians range from 14.78 to
17.64 ns/element. The diagnostic loop with separate `IsNan` and
`IsInfinite` checks took 14.54–16.57. Inspecting the exponent bits via
`Move` instead took 8.22–9.18. This makes validation a plausible first
optimization to investigate. The unchecked loop lacks the public error
contract. The bit probe checks zeros, a subnormal, large values, NaN and
both infinities. It still needs cross-target and signaling-NaN testing.
No production validation changed. The [2.31 proposal](../tasks/spec-2.31.md)
requires preserving the error and aliasing contracts before timing.
