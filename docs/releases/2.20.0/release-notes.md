# mathlib-fp 2.20.0 release candidate

Use `TAnalysisKit.FitTruncatedPCA` when you need a few leading directions
from a dense Double matrix. Keep the returned model and call
`TransformTruncatedPCA` to project new observations using training means.
The [sensor example](../../../examples/56_truncated_pca.pas) reconstructs
a warmer batch of readings from two scores per observation.

## Trying the candidate

Check out `codex/2.20-truncated-pca` and rebuild with FPC 3.2.2. The new
calls live in `MLLib.Analysis` and need no additional library or compiler
define. See the [walkthrough](workflow-qualification.md). The latest stable
download remains [v2.19.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.19.0).

The [API reference](../../reference/api/reference-2.20.0.md) adds 16
declarations in one unit. Existing callers can keep both full PCA entry
points and their current build settings.

## Choosing a fit

Request `1 <= k < min(n-1,p)` for n training rows and p features.
Check `RelativeResidual` and `RelativeReconstructionError` alongside the
explained fractions. Rank loss raises `ETruncatedPCARankError`. If the
fit cannot converge within its shared budget of at most 32 steps, it
raises `ETruncatedPCAConvergenceError`. Both derive from `EAnalysisError`.
Choose full PCA explicitly for a full spectrum or slow spectral decay.

On the [three measured workloads](../../../benchmarks/truncated-pca-2.20.md#integrated-library-results),
fits ran 5.30–16.34× faster than full PCA and reduced peak FPC heap use
by 62.6–64.9%. The 32 × 4 control used more heap and ran slower on Win64.
See the [numerical limits](numerical-evidence-provenance.md) and
[qualification record](qualification.md) for the scope of these results.
