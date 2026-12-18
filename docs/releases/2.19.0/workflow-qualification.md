# 2.19.0 dense multiplication workflow

Build the [integrated runner](../../../benchmarks/SimdDoubleIntegrated.lpr)
with FPC 3.2.2 in separate default and opt-in directories. The driver
warms the blocked, automatic, parallel and scalar control calls, then
checks each result against `MultiplyInto` outside the timed interval.

```text
python benchmarks/run_integrated_simd.py --compiler fpc
python tools/check_simd_mutations.py --compiler fpc
```

Both targets met the 1.20× blocked and 1.10× matched scalar thresholds on
the square and both rectangular primary cases in each process. For 256³,
the median of the process medians for the blocked call fell from 526.991
to 35.815 ms on Windows and from 203.964 to 18.282 ms on Linux. These
default-to-opt-in comparisons include the benefit of direct matrix access.
The matched scalar comparison separates that benefit from vectorization.

Thread overhead matters. For 64³ on the Windows host, the opt-in serial
call took 0.615 ms and the two-worker call took 1.004 ms. See the
[full results and host details](../../../benchmarks/simd-2.19.md#integrated-library-results),
[Windows rows](../../../benchmarks/simd-integrated-win64-2.19.csv) and
[Linux rows](../../../benchmarks/simd-integrated-linux-2.19.csv).

The [performance contract](performance-evidence.json) retains the standard
benchmark limits. The additional SIMD gate checks exact results and sample
coverage. Its timings are reviewed per host.
