# 2.20.0 truncated PCA feasibility

## Decision and scope

A caller wants four to eight leading components for dense Double training
rows and reusable projections of new observations. Today
`TAnalysisKit.PCA` centers the training matrix, calls `FactorSVD` on all
columns and only then selects components. Measure the cost of that call
including scores against a bounded partial fit returning the same fields.
Keep both existing PCA APIs and defaults unchanged. See the
[activation gate](../docs/project/roadmap.md#next-release-2200--truncated-pca)
and [checklist](todo-2.20.md).

This phase covers benchmark code, measurements, planning documents and a
[Linux PR workflow](../.github/workflows/truncated-pca.yml) for feasibility.
Keep production units, packages, public declarations and release metadata
unchanged. Review the evidence before integration. Exclude sparse, streaming,
GPU, whitening and automatic solver selection.

## Proposed contract and algorithm

- Training rows are finite and have nonzero centered energy. Require
  `1 <= k < min(n-1,p)` and at least k numerically independent centered
  directions. A model owns its training means and k by p orthonormal
  component rows. Scores are `(X - mean) * componentsᵀ`. Apply those same
  means to held-out rows. Reconstruction adds the means back.
- Report descending singular values, sample variance `s²/(n-1)`, fractions
  `s²/||X-centered||²_F`, iterations, residual and relative reconstruction
  error. Total energy includes discarded directions. Avoid storing a full
  reconstruction. Never return an unconverged fit as successful.
- Test block subspace iteration with a local seeded generator (220),
  width `b = min(k+4, n-1, p)`, and two-pass modified Gram–Schmidt.
  With A centered, form `P = orth(A Q)`, factor only `Aᵀ P = V S Wᵀ`
  with the existing Jacobi SVD and use V for the next Q. Drop dependent
  columns. Check `||A vᵢ - sᵢ P wᵢ||₂ / sᵢ <= 1e-9` for every retained
  direction. Cap at 32 iterations. The projected SVD has its own 100-sweep
  limit. Reject invalid work limits, rank loss, zero energy and exhaustion.
- Budget one centered copy plus O((n+p)b + b²) working doubles, including
  thin scores and projected factorization, with no p by p covariance or
  n by n basis. A small residual alone cannot certify that no larger
  direction was missed. Check the leading space independently. Seed replay
  applies within the same build. Component signs and bases in tied spaces
  are arbitrary.

## Frozen experiment

Use deterministic dense synthetic training matrices (NumPy 2.2.6, PCG64,
seed 220 plus case index), orthogonal factors, feature offsets and a tail
of smaller singular values. Freeze input generation in the benchmark
driver and retain hashes with results. Use held-out rows with shifted means.

| Primary training shape | k | Workload |
| --- | ---: | --- |
| 512 × 48 | 4 | Tall observations |
| 256 × 80 | 8 | Multiple retained factors |
| 64 × 96 | 4 | More features than observations |

Use FPC 3.2.2 with the same optimized default build and identical dense
input for both fits. Run one warm-up and five measured fresh processes per
method and shape, alternating order. Time fit including training scores,
excluding input generation, validation, file I/O and held-out transform.
Record elapsed time and FPC peak heap above live pre-fit bytes. Check that
input staging does not dominate that high-water mark. Report all samples,
medians and limits. A shape passes with **at least 1.5× median speedup or
25% less peak heap**, with the other metric no worse than 1.20× baseline.
Require two of three primary shapes and all accuracy and failure checks
before recommending integration. Apply the gate independently on Win64
and Linux x86-64. Keep comparisons within each machine and report both
sets of results.

Supplementary controls added after the first primary run use the
32 × 4 (k=2) and 1024 × 8 (k=4) formulas in
`benchmarks/PerformanceBenchmarks.pas`. These show the cost when b reaches
p. Record them separately with the same sampling and accuracy checks.
They cannot count toward activation. Also reject nonfinite training data
and budgets above 32.

## Numerical gates and fixture manifest

Compare both fits with independent NumPy full-spectrum SVD of the same
centered inputs. Check all outputs for finiteness. Require these bounds
on positive cases, including retained repeats, rank deficiency, a constant
column, an ill-conditioned tail and a narrow gap around k.

| Quantity | Maximum error |
| --- | ---: |
| Training means, max absolute | 1e-12 |
| Singular values and sample variances, max relative | 1e-7 |
| Explained fractions, max absolute | 1e-8 |
| Component orthogonality, Frobenius | 1e-10 |
| Both singular equations using normalized training scores, relative per component | 1e-7 |
| Leading projector difference, Frobenius | 1e-5 |
| Relative Frobenius reconstruction error vs optimal, absolute difference | 1e-8 |
| Training and held-out scores vs direct projection in fitted basis, max absolute | 1e-10 |

At a tie crossing k, check inclusion of the strictly larger space and
containment in the admissible space instead of comparing a single basis.
Exercise zero variance, rank below k, invalid k, invalid budget and
one-step exhaustion. Include a slowly decaying spectrum as a separate
stress case. Either satisfy the same bounds or report explicit exhaustion.
Verify deterministic replay and global RNG isolation.

## Reproduction and layout

Use ObjFPC with local state and explicit matrix dimensions as in
`Result.Scores := TDenseDoubleMatrix.Zeros(Data.Rows, K);`. Keep the
prototype and executable under `benchmarks/`, use Python for independent
validation and put generated binaries and inputs under `build-temp/pca220/`.

```text
python -m pip install --only-binary=:all: --no-deps --target build-temp/pca220/deps numpy==2.2.6
python benchmarks/run_truncated_pca.py --checked
python benchmarks/run_truncated_pca.py --output build-temp/pca220/results.json
git diff --exit-code 59ac738 -- src packages tests VERSION
```

For identical-input replay, download the `truncated-pca-linux` artifact
from a successful [feasibility run](https://github.com/ikelaiah/mathlib-fp/actions/runs/51175237464)
and extract it into `build-temp/pca220/linux/`. Keep the report beside
its `optimized/` subdirectory. The driver verifies each binary input
against the report before fitting and recomputes the reference locally.
When the artifact expires, a fresh workflow run generates a new set.

```text
python benchmarks/run_truncated_pca.py --checked --replay-inputs build-temp/pca220/linux/truncated-pca-linux-2.20.json
python benchmarks/run_truncated_pca.py --output build-temp/pca220/replay.json --replay-inputs build-temp/pca220/linux/truncated-pca-linux-2.20.json
```

Any later production path needs separate offline fixtures, FPCUnit failure
and compatibility tests, numerical rank policy, documented supported
shapes and limits, and Windows and Linux evidence.
