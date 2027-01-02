# Repeated solves with fixed coefficients

**Decision.** Keep `FactorLU` and `FactorCholesky`. Use direct indexing
of the contiguous Double factor and cloned result during forward and
backward substitution on Linux x86-64 and Win64. This keeps all inner
sums in their original order. The indexed implementation still handles
other types, other platforms and unavailable contiguous storage. The
factorization, pivot choices, validation and public signatures are unchanged.

[Example 69](../examples/69_repeated_solves.pas) shows how to use a
single factor for several loads. Factor reuse was already available in
2.34.0. Calling `FactorLU(A).Solve(B)` in a loop would still refactor `A`
every time. Keep the handle instead.

## What was measured

The [predeclared protocol](../tasks/spec-2.35.md) compares the
[v2.34.0 solver](https://github.com/ikelaiah/mathlib-fp/blob/v2.34.0/src/AlgebraLib.DenseSolvers.pas)
with the [integrated change](https://github.com/ikelaiah/mathlib-fp/commit/2586deb).
Both units use the same matrix implementation in one executable. Each
call solves `AX=B` with `N` rows and `W` columns in `B`. A batch alternates
two precomputed matrices across eight calls. LU uses a row permutation
of a symmetric, strictly diagonally dominant matrix to require pivoting.
Cholesky uses the original positive-definite matrix.

All timings below are **microseconds**. Each cell is the median of three
process medians, each from five samples in alternating order. Clocks are
monotonic. Small cases repeat within a sample. Each pair runs on the
same machine with FPC 3.2.2, `-O3` and one thread.

- **Factor** and **first** measure the new implementation with one
  factorization and either zero or one solve. Includes cleanup. These
  are separate measurements after correctness checks, not cold starts.
- **Retained** measures eight solves on an existing factor. **Batch**
  also includes creating and releasing one factor. Old means 2.34.0,
  new means the development implementation.
- **Refactor** creates a new factor for each of eight solves with the
  development implementation. This shows the additional cost of failing
  to retain a factor independently of the substitution improvement.

| Host | Method | N | W | Factor | First | Retained old | Retained new | Batch old | Batch new | Refactor |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux | LU | 32 | 1 | 314.8 | 318.8 | 141.4 | 24.8 | 465.6 | 340.9 | 2539.7 |
| Linux | LU | 32 | 8 | 315.4 | 342.9 | 1122.8 | 166.9 | 1440.6 | 490.0 | 2718.5 |
| Linux | LU | 96 | 1 | 6906.2 | 6899.4 | 1125.2 | 108.5 | 8094.3 | 6926.4 | 54919.7 |
| Linux | LU | 96 | 8 | 6776.9 | 6929.8 | 9014.5 | 800.4 | 15952.3 | 7629.8 | 55312.7 |
| Linux | Cholesky | 32 | 1 | 148.7 | 152.2 | 144.9 | 16.9 | 292.2 | 166.7 | 1218.9 |
| Linux | Cholesky | 32 | 8 | 150.3 | 164.0 | 1122.0 | 107.1 | 1264.5 | 258.6 | 1304.7 |
| Linux | Cholesky | 96 | 1 | 2779.3 | 2825.3 | 1181.6 | 85.2 | 3993.4 | 2872.2 | 22940.5 |
| Linux | Cholesky | 96 | 8 | 2809.3 | 2850.3 | 9147.1 | 623.7 | 12001.4 | 3384.0 | 23130.4 |
| Win64 | LU | 32 | 1 | 248.2 | 252.2 | 108.5 | 21.2 | 355.1 | 270.9 | 2010.5 |
| Win64 | LU | 32 | 8 | 248.4 | 265.4 | 849.3 | 134.8 | 1095.9 | 384.7 | 2125.0 |
| Win64 | LU | 96 | 1 | 5481.0 | 5486.1 | 866.1 | 97.4 | 6263.6 | 5581.2 | 44038.8 |
| Win64 | LU | 96 | 8 | 5479.9 | 5575.6 | 6903.2 | 680.1 | 12289.4 | 6162.2 | 44568.0 |
| Win64 | Cholesky | 32 | 1 | 114.9 | 116.3 | 109.2 | 15.7 | 224.7 | 130.8 | 927.9 |
| Win64 | Cholesky | 32 | 8 | 115.4 | 127.1 | 857.7 | 91.4 | 973.1 | 206.7 | 1023.7 |
| Win64 | Cholesky | 96 | 1 | 2239.2 | 2251.8 | 895.5 | 80.5 | 3142.1 | 2322.6 | 18053.6 |
| Win64 | Cholesky | 96 | 8 | 2243.8 | 2311.8 | 7131.9 | 550.4 | 9394.9 | 2795.6 | 18529.3 |

All eight cases passed both timing criteria in all three processes
on both hosts. Complete batch speedups ranged from 1.12× to 4.90×.
The smaller gains for one column at order 96 reflect the cost of
factorization. Once the factor was available, the same eight calls
were 5.12× to 14.69× faster across the panel. No factor-only or
other timing comparison on either hosted system triggered review.
These measurements compare two versions of mathlib-fp on specific
hosts. They do not establish relative performance against other libraries.

As a separate control, a preallocated `MultiplyBlockedInto` for
192 × 65 by 65 × 16 took 3.33 ms on Linux and 2.73 ms on Win64. For
16 × 65 by 65 × 192 the times were 3.36 and 2.73 ms respectively.
Both matched `MultiplyInto` bit for bit and took zero allocation calls.
No product kernel changed.

## Accuracy and memory

A separate check compares every result entry for both inputs with the
released unit bit for bit. It recomputes the residual by scalar products
and checks the known solution. The largest scaled infinity-norm residual
was below 4 × 10⁻¹⁶ and the largest absolute entry error below 2 × 10⁻¹⁵
on the ordinary hosted cases.

For the sensitivity check the rows of `A` are `[1, 1]` and `[1, 1+δ]`.
The exact solution is `[1/3, 2/3]` before rounding the right-hand side.
As δ shrank from 2⁻⁸ to 2⁻²⁴ to 2⁻⁴⁰, the largest entry error rose from
1.90 × 10⁻¹⁴ to 1.24 × 10⁻⁹ to 8.14 × 10⁻⁵. The computed residual rounded
to zero in all three cases. Both methods and both revisions agreed.
The solver cannot recover information lost when representing the inputs.

Allocation hooks ran outside the timed samples. With N = 96 and W = 8
on both hosted systems, eight solves on an existing factor took 24
allocation calls and 12,736 additional peak heap bytes for both methods
and revisions. Including setup brought the batch to 35 allocations and
162,560 peak bytes with LU or 33 and 160,864 with Cholesky. Rebuilding
for each input needed 112 or 96 allocations respectively. The peak
includes temporary interface results and excludes input storage.

The new path makes no extra copy. Each solve still returns a new matrix.
The retained measurements include that cost and met the throughput
target. A caller-supplied destination would need its own overlap and
failure contract. This study does not justify adding it.

## Reproduce and inspect

Run from a Git checkout with the `v2.34.0` tag. The [runner](repeated_solves.py)
renames the old solver unit in a temporary directory, compiles the
[measurement program](RepeatedSolves.lpr) and validates the resulting CSV.
The decision uses the median of paired process speed ratios. Both thresholds
must hold in the same process in at least two of three processes on each
host. Rechecking the stored files requires only Python 3.11 or newer.

```sh
python3 benchmarks/repeated_solves.py
python3 benchmarks/repeated_solves.py --checked --out build-temp/solves/checked.csv
python3 benchmarks/repeated_solves.py --read benchmarks/repeated-solves-linux-integrated-2.35.csv benchmarks/repeated-solves-win64-integrated-2.35.csv
python3 tools/test_repeated_solves.py
```

The five `us` fields hold samples. Residual and error fields refer to
the two inputs for the whole case. Sensitivity rows have no measurements
of time or storage. Rectangular rows have no solver error metrics.

- [Hosted prototype](https://github.com/ikelaiah/mathlib-fp/actions/runs/53252709552)
  on AMD EPYC 7763 — [Linux](repeated-solves-linux-prototype-2.35.csv)
  and [Win64](repeated-solves-win64-prototype-2.35.csv).
- [Integrated builds](https://github.com/ikelaiah/mathlib-fp/actions/runs/53253053412)
  on Intel Xeon Platinum 8573C and AMD EPYC 9V74 respectively —
  [Linux](repeated-solves-linux-integrated-2.35.csv) and
  [Win64](repeated-solves-win64-integrated-2.35.csv).
- [Local prototype](repeated-solves-local-prototype-2.35.csv) on a shared
  AMD EPYC 9V74 VM. The LU 32 × 1 batch missed the timing threshold.
  Several unchanged factor-only comparisons and the LU 96 × 1 refactor
  showed regressions above 5%. The local VM is excluded from the hosted adoption rule.
- The [local integrated rerun](repeated-solves-local-integrated-2.35.csv)
  passed the batch criteria in all eight cases. The earlier flags did
  not recur. The LU 32 × 1 refactor case was about 6% slower. An
  [old-versus-old control](repeated-solves-local-control-2.35.csv)
  compiled the v2.34.0 solver under both names on the same VM. Six
  comparisons crossed the 5% threshold even with identical source.
  The local results cannot reliably resolve changes of this size.
