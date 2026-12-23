# 2.20.0 truncated PCA

## Phase 2 public contract

The [feasibility gate](../benchmarks/truncated-pca-2.20.md) passed on
Win64 and Linux x86-64. The following additive API in `MLLib.Analysis`
applies to the library. The original experiment below remains reproducible.

```pascal
Fit := TAnalysisKit.FitTruncatedPCA(Training, K, 32);
HeldScores := TAnalysisKit.TransformTruncatedPCA(Fit.Model, Held);
```

- `TTruncatedPCAModel` contains `Mean` and `Components` (k rows by p features).
  `TTruncatedPCAResult` owns that model, n by k training `Scores`,
  `SingularValues`, `ExplainedVariance`, `ExplainedRatio`, total `Iterations`,
  `RelativeResidual` and `RelativeReconstructionError`. Retain just the model
  for inference. The fit copies training state and never retains input views.
  Pascal record copies share their managed arrays and matrix handles.
  Treat model fields as read-only. Each transform creates independent scores.
- Require finite nonempty Double matrices and `1 <= k < min(n-1,p)`.
  Transform requires p features and a finite, dimensionally consistent model.
  Center with training means only. Scale the entire centered matrix by its
  largest absolute entry during iteration and restore output units.
  Reject zero energy and unrepresentable variance. No feature standardization.
- Numerical rank requires the kth projected singular value to be strictly
  greater than `max(1e-12, max(n,p) * 2^-52) * s1`. Two-pass orthogonalization
  drops dependent columns at machine precision relative to block size and norm.
  Insufficient directions raise `ETruncatedPCARankError`.
- `MaximumIterations` defaults to 32 and accepts 1 through 32, shared by
  all starts. The block width and seed match the experiment. Each step
  uses one thin Jacobi factorization (at most 100 sweeps). Require both
  relative singular-equation residuals at most 1e-9 for every retained triplet.
  The diagnostic reports their maximum. Reconstruction uses the relative
  Frobenius error of the training projection.
- When the block is narrower than the centered dimension and discarded
  energy could hide another direction as large as the kth, repeat from
  a fresh local random block. Require agreement of retained singular values
  within 1e-7 relative error. This mitigates missed directions without
  guaranteeing discovery for every starting space. Rotations within tied
  spaces remain valid. Exhaustion, projected SVD failure or disagreement
  raises `ETruncatedPCAConvergenceError` and returns no fit.
- Both specific errors derive from `EAnalysisError`, which also covers
  invalid arguments and numerical range failures. Existing PCA calls are
  unchanged. No automatic fallback. Use full PCA explicitly for difficult
  spectra or a full-rank request.

### Phase 2 verification

The [fixture generator](../tools/generate_truncated_pca_reference.py)
uses nonconstant columns of an order-16 Hadamard matrix and an order-8
Hadamard feature basis. The exact column norms and rational weights give
the singular values analytically. The [FPCUnit suite](../tests/TestTruncatedPCA.pas)
checks projection up to component sign, repeated spaces, scale limits,
rank loss, ownership and a deliberately missed leading direction.
The `--library` switch selects the public API for independent SVD validation.
Without it, the original prototype remains the candidate under test.

```text
python tools/generate_truncated_pca_reference.py --check
python benchmarks/run_truncated_pca.py --checked --library
python benchmarks/run_truncated_pca.py --library --output build-temp/pca220/library.json
```

## Phase 1 decision and scope

A caller wants four to eight leading components for dense Double training
rows and reusable projections of new observations. Today
`TAnalysisKit.PCA` centers the training matrix, calls `FactorSVD` on all
columns and only then selects components. Measure the cost of that call
including scores against a bounded partial fit returning the same fields.
Keep both existing PCA APIs and defaults unchanged. See the
[activation gate](../docs/project/roadmap.md#previous-published-stable-release-2200--truncated-pca)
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
python tools/generate_truncated_pca_reference.py --check
python tools/check_truncated_pca_mutations.py
python benchmarks/run_truncated_pca.py --checked --library
python benchmarks/run_truncated_pca.py --library --output build-temp/pca220/results.json
```

For identical-input replay, download the `truncated-pca-linux` artifact
from the [integrated workflow](../.github/workflows/truncated-pca.yml)
and extract it into `build-temp/pca220/linux/`. Keep the report beside
its `optimized/` subdirectory. The driver verifies each binary input
against the report before fitting and recomputes the reference locally.
When the artifact expires, a fresh workflow run generates a new set.

```text
python benchmarks/run_truncated_pca.py --checked --library --replay-inputs build-temp/pca220/linux/truncated-pca-integrated-linux-2.20.json
python benchmarks/run_truncated_pca.py --library --output build-temp/pca220/replay.json --replay-inputs build-temp/pca220/linux/truncated-pca-integrated-linux-2.20.json
```

The [integrated measurements](../benchmarks/truncated-pca-2.20.md#integrated-library-results)
use the public API. To repeat Phase 1 with the same inputs, omit
`--library`. The earlier feasibility artifact names its report
`truncated-pca-linux-2.20.json`.
