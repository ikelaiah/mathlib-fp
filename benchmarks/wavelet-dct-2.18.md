# DCT and wavelet plan measurements

Measured on 18 December 2026 with Free Pascal 3.2.2, Windows build 26300
and an Intel Core i7-11800H. The same Pascal source ran as x86-64 and i386
executables. These observations describe this host and build.

## Reproduce

From the repository root, create a scratch directory and build with the
compiler for the desired target. Use a separate unit directory per target.

```powershell
New-Item -ItemType Directory -Force build-temp/real-plans | Out-Null
fpc -B -O3 -FcUTF8 -Fusrc -Fubenchmarks -FUbuild-temp/real-plans -FEbuild-temp/real-plans benchmarks/WaveletDCTBenchmarkRunner.lpr
foreach ($i in 1..3) {
  & ./build-temp/real-plans/WaveletDCTBenchmarkRunner.exe > "build-temp/real-plans/run$i.csv"
  if ($LASTEXITCODE) { throw "Benchmark failed" }
}
```

The runner uses the same deterministic signal for every plan,
`x[i] = sin(0.013 i) + 0.25 cos(0.031 i)`. DCT uses orthonormal II and III.
Wavelets use periodic boundaries. Each CSV timing is the elapsed batch time
in milliseconds divided by the number of iterations. The tables give the
median of three separate process runs, converted to microseconds per call.
The error column gives the largest relative L2 round-trip residual.

| Transform | N | Create/free pairs | Calls per direction |
| --- | ---: | ---: | ---: |
| DCT | 1009 | 30 | 100 |
| DCT | 1024 | 100 | 200 |
| DCT | 65536 | 5 | 10 |
| Each wavelet | 96 | 1000 | 2000 |
| Each wavelet | 1024 | 500 | 500 |
| Each wavelet | 65536 | 30 | 20 |

Setup includes both construction and destruction. Each direction gets one
untimed call before timing. Forward calls read the same samples, and inverse
calls read the same unchanged coefficients. The timer excludes caller array
allocation, input preparation, validation of results and CSV output.

## Memory and accuracy

All 90 measured configurations across the six runs passed. Both warm
directions recorded **zero allocation calls** using the FPC memory manager
hooks for GetMem, AllocMem and ReAllocMem. Retained bytes measure plan array
payload only. They exclude object headers, allocator overhead and the three
caller arrays, which together occupy 24N bytes. The runner fails on a warm
allocation, a storage ceiling violation or a relative L2 residual above
`1e-12` for DCT or `1e-13` for wavelets.

The prime-length DCT at N=1009 uses Bluestein and retains more than twice
the payload of the radix-2 plan at N=1024 on both targets. At N=65536 the
wavelet plans retain about 1 MiB each, with only the tap arrays changing
between families.

Timings are advisory. At N=1024 the Win64 Db8 create/free mean varied
from 10.938 to 140.608 µs across runs. Win32 Db4 ranged from 135.611 to
156.050 µs at the same size. These setup measurements include the allocator
and should not be used to rank the wavelet filters.

### Win64

| Plan | N | Levels | Create + free (µs) | Forward (µs) | Inverse (µs) | Retained bytes | Max relative L2 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| DCT | 1009 | — | 590.023 | 484.443 | 488.742 | 146736 | 9.02e-16 |
| DCT | 1024 | — | 150.631 | 135.926 | 155.829 | 65536 | 5.27e-16 |
| DCT | 65536 | — | 11975.880 | 12508.210 | 14535.701 | 4194304 | 6.38e-16 |
| Haar | 96 | 5 | 0.505 | 1.739 | 1.837 | 1568 | 7.34e-16 |
| Haar | 1024 | 6 | 0.949 | 17.880 | 18.808 | 16416 | 8.15e-16 |
| Haar | 65536 | 16 | 252.427 | 1294.870 | 1415.560 | 1048608 | 1.13e-15 |
| Db2 | 96 | 5 | 0.501 | 2.163 | 2.403 | 1600 | 5.95e-16 |
| Db2 | 1024 | 6 | 0.954 | 22.124 | 24.888 | 16448 | 7.14e-16 |
| Db2 | 65536 | 16 | 260.113 | 1589.175 | 1851.870 | 1048640 | 7.99e-16 |
| Db4 | 96 | 5 | 0.757 | 4.009 | 3.368 | 1664 | 3.36e-16 |
| Db4 | 1024 | 6 | 0.962 | 29.680 | 34.494 | 16512 | 5.03e-16 |
| Db4 | 65536 | 16 | 265.840 | 2050.250 | 2497.795 | 1048704 | 6.59e-16 |
| Db8 | 96 | 5 | 0.557 | 4.662 | 5.313 | 1792 | 3.97e-16 |
| Db8 | 1024 | 6 | 140.034 | 51.650 | 56.821 | 16640 | 6.13e-16 |
| Db8 | 65536 | 16 | 694.923 | 3410.670 | 3874.175 | 1048832 | 7.73e-16 |

### Win32

| Plan | N | Levels | Create + free (µs) | Forward (µs) | Inverse (µs) | Retained bytes | Max relative L2 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| DCT | 1009 | — | 1806.177 | 2743.284 | 2808.403 | 138544 | 7.27e-16 |
| DCT | 1024 | — | 250.338 | 620.905 | 745.739 | 61440 | 5.30e-16 |
| DCT | 65536 | — | 18371.200 | 59661.450 | 74408.960 | 3932160 | 6.78e-16 |
| Haar | 96 | 5 | 0.550 | 2.627 | 2.730 | 1568 | 7.30e-16 |
| Haar | 1024 | 6 | 0.632 | 26.815 | 27.343 | 16416 | 8.09e-16 |
| Haar | 65536 | 16 | 254.840 | 1914.250 | 1992.105 | 1048608 | 1.12e-15 |
| Db2 | 96 | 5 | 0.557 | 3.365 | 3.953 | 1600 | 5.92e-16 |
| Db2 | 1024 | 6 | 0.637 | 35.165 | 39.879 | 16448 | 5.85e-16 |
| Db2 | 65536 | 16 | 252.470 | 2439.205 | 2807.500 | 1048640 | 7.85e-16 |
| Db4 | 96 | 5 | 0.677 | 4.962 | 6.206 | 1664 | 3.93e-16 |
| Db4 | 1024 | 6 | 155.104 | 50.875 | 67.146 | 16512 | 5.01e-16 |
| Db4 | 65536 | 16 | 775.480 | 3772.945 | 4385.995 | 1048704 | 5.92e-16 |
| Db8 | 96 | 5 | 0.634 | 8.016 | 11.181 | 1792 | 6.09e-16 |
| Db8 | 1024 | 6 | 0.803 | 86.494 | 118.253 | 16640 | 5.96e-16 |
| Db8 | 65536 | 16 | 258.707 | 5950.420 | 7747.165 | 1048832 | 6.92e-16 |
