# Representative benchmarks

The [vector baseline](vector-2.30.md) measures validation, destination reuse and a NumPy comparison. Run `python3 benchmarks/vector_baseline.py --numpy`.

The [2.29 multi-axis study](multi-axis-2.29.md) compares direct
statistics with grouping the data and reducing one axis. Add `--library`
to exercise the public overloads. The
[driver](check_multi_axis.py) checks coordinate groups, NumPy results,
rational moments, fault detection and storage.

The [2.28 axis permutation study](axis-permutation-2.28.md) compares
block copies, adjacent swaps and a public gather. Its [driver](check_axis_permutation.py)
checks each output word against NumPy and coordinate enumeration.

The [2.27 array reduction study](array-reductions-2.27.md) compares
direct axis traversal with exporting or reordering the input. The
[driver](run_array_reduction_feasibility.py) checks the prototype against
NumPy and exact rational fixtures. Use `--library` to repeat the
[numerical checks](array-reductions-2.27.md#phase-2-public-api-checks)
and [measure public calls](array-reductions-2.27.md#phase-3-engineering-evidence).
Run [the fault checks](../tools/check_array_reduction_mutations.py)
separately against the library.

The [2.24 checkpoint study](checkpoints-2.24.md) tests restarting a
streaming SOS filter and polyphase resampler in a separate process.
Use [the driver](checkpoints/run.py) to test the public adapters,
exercise malformed inputs and compare checkpoints across targets.
The [engineering results](checkpoints-2.24.md#phase-3-engineering-evidence)
separate save and load costs for short and long recordings.

The [2.20 integrated PCA measurements](truncated-pca-2.20.md#integrated-library-results)
compare `TAnalysisKit.FitTruncatedPCA` with full dense PCA on Linux x86-64
and Win64. Use `--library` with [the driver](run_truncated_pca.py) to
exercise the public API. The default repeats the prototype experiment.

The [2.19 SIMD feasibility study](simd-2.19.md) compares compensated
Double multiplication with matched scalar and SSE2 benchmark kernels.
The [integrated results](simd-2.19.md#integrated-library-results) compare
default and opt-in builds of the blocked, automatic and parallel APIs.

For 2.18.0, [DCT and wavelet measurements](wavelet-dct-2.18.md)
cover plan setup, warm forward and inverse calls, allocation counts,
retained bytes and reconstruction error on Win64 and Win32.
Use [WaveletDCTBenchmarkRunner.lpr](WaveletDCTBenchmarkRunner.lpr) to rerun them.

`BenchmarkRunner.lpr` retains the historical scalar, geometry, vector, dense
solve, decomposition, FFT/DSP, statistics, modelling, and data-analysis
measurements. Version 1.9.5 additionally emits 14 canonical `PERF|key=value`
rows for mechanically checked release evidence.

The canonical suite covers prepared portable and automatically dispatched
dense multiplication, a 100,000-by-100,000 diagonal CSR solve, a
200,000-dimensional matrix-free solve, small direct convolution, paired
65,536-value radix-2 FFT paths, adaptive integration, seeded quasi-Monte Carlo,
small and large streaming statistics, and small and large typed PCA.

Each row reports domain, scale, scalar kind, shape, cold time, warmed aggregate
time and iteration count, allocation metric, retained bytes, logical working
elements, dense-shape elements, checksum, tolerance, and setup. Sparse and
matrix-free warmed heap values are `GetHeapStatus.TotalAllocated` deltas sampled
at monitor/run boundaries; they catch retained or vector-scale growth but are
not counts of every temporary RTL allocation.

Run the release contract from the repository root:

```text
python tools/test_performance_evidence.py
python tools/check_performance_evidence.py --compiler fpc \
  --work-dir build-temp/performance
```

The validator compiles with `-B -O3 -FcUTF8`, records compiler and host details,
validates all exact ceilings and checksums, evaluates advisory same-run and
host-matched prior timing comparisons, and writes
`build-temp/performance/performance-results.json`.

To inspect the raw runner directly:

```text
fpc -B -O3 -FcUTF8 -Fusrc -Fubenchmarks \
  -FEbuild-temp/benchmarks -FUbuild-temp/benchmarks \
  benchmarks/BenchmarkRunner.lpr
./build-temp/benchmarks/BenchmarkRunner
```

Timings depend on CPU, OS, compiler, power settings, timer resolution, and
background load. Compare only matching scalar kinds, dimensions, algorithms,
tolerances, setup, and output checks. Exact correctness/storage gates fail CI;
wall-clock movements on variable runners produce an explicit review status.
The full policy and claim map are in
[1.9.5 performance evidence](../docs/releases/1.9.5/performance-evidence.md).
