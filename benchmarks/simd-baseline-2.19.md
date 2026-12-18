# Single-thread dense multiplication baseline

The [2.19 feasibility study](../tasks/spec-2.19.md) starts from
`4548aba` on Windows x86-64, Intel Core i7-11800H, 16 logical processors,
FPC 3.2.2. The existing [evidence runner](ParallelMultiplyEvidence.lpr)
uses prepared Double matrices and a preallocated destination. Each entry is
the best of five serial `MultiplyBlockedInto` calls in a fresh process
(`serial_ms`). The last column is the median of the three entries.

| M × K × N | Run 1 ms | Run 2 ms | Run 3 ms | Median ms |
| --- | ---: | ---: | ---: | ---: |
| 64 × 64 × 64 | 5.931 | 5.985 | 5.912 | 5.931 |
| 127 × 129 × 65 | 23.200 | 23.621 | 23.630 | 23.621 |
| 256 × 256 × 256 | 364.073 | 366.060 | 365.174 | 365.174 |
| 512 × 128 × 256 | 368.366 | 368.495 | 370.598 | 368.495 |
| 128 × 512 × 256 | 366.747 | 371.425 | 373.141 | 371.425 |

All 15 runs reported one effective worker, bitwise equality of the serial
and one-worker results and zero maximum absolute difference from
`MultiplyInto`. This covers the runner's deterministic sine/cosine inputs.
The optimized Win64 FPCUnit baseline passed 10 dense matrix, 24 applied
numerics and 8 parallel multiplication tests.

The three largest cases each evaluate 16,777,216 products. Their medians
span 21.8–22.1 ns per term. The Win64 listing for `BlockedRowsDouble`
shows two indirect element calls, one scalar `mulsd` and one call to
`AddCompensated` per term. At 256³ that means over 33 million indirect
reads. Similar throughput across these shapes cannot distinguish arithmetic
cost from interface overhead. A pointer-based scalar control is needed
before attributing a gain to SIMD. Activation remains open.

## Reproduce on Win64

Run from the repository root in PowerShell. The `-al` switch retains the
assembly listing under the unit output directory.

```powershell
New-Item -ItemType Directory -Force build-temp/simd219 | Out-Null
fpc -B -O3 -al -FcUTF8 -Fusrc -FUbuild-temp/simd219 -FEbuild-temp/simd219 benchmarks/ParallelMultiplyEvidence.lpr
1..3 | ForEach-Object {
  foreach ($shape in @('64 64 64','127 129 65','256 256 256','512 128 256','128 512 256')) {
    $dims = $shape.Split(' ')
    ./build-temp/simd219/ParallelMultiplyEvidence.exe double @dims 1 5
    if ($LASTEXITCODE -ne 0) { throw "Benchmark failed" }
  }
} | Tee-Object -FilePath build-temp/simd219/baseline.txt
```
