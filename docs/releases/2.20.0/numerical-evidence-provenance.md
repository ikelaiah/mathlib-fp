# Numerical evidence for 2.20.0

The [catalogue](numerical-evidence.json) adds truncated PCA and carries
forward the 2.19.0 budgets, including [compensated Double products](../2.19.0/numerical-evidence-provenance.md).

## Independent checks

The [fixture generator](../../../tools/generate_truncated_pca_reference.py)
uses nonconstant columns of a 16-row Hadamard matrix and an eight-feature
orthogonal basis. Rational weights w give singular values
`4 * sqrt(8) * abs(w)` and sample variances `128 * w² / 15`. The generator
uses 60-digit decimal arithmetic for square roots and emits Double values.
The [tests](../../../tests/TestTruncatedPCA.pas) align signs for individual
directions and check the retained space for repeated singular values.

The [independent driver](../../../benchmarks/run_truncated_pca.py) compares
the public fit with a full NumPy 2.2.6 SVD on identical centered inputs.
The [limits](../../../tasks/spec-2.20.md#numerical-gates-and-fixture-manifest)
cover orthogonality, both singular equations, explained variance, leading
spaces, reconstruction and direct projection of held-out rows. The solver
requires residuals at most 1e-9 internally. The independent recomputation
allows 1e-7 for the singular equations.

All 20 cases met the stated accuracy or failure policy on both x86-64
hosts. The 11 successful fits produced identical serialized output on
the tested builds after making the square root of n−1 explicitly Double.
Other compilers, hardware and tied bases can give different outputs.
The slow spectrum exhausted the shared 32-step budget. A second start
reduces the risk of missing a direction but cannot guarantee discovery.

## Reproduction

The offline qualification regenerates the analytic fixture and checks
[ten targeted mutations](../../../tools/check_truncated_pca_mutations.py)
against clean controls. The catalogue also exercises sample variance
and held-out centering in the full test runner. The separate
[replay procedure](../../../tasks/spec-2.20.md#reproduction-and-layout)
uses NumPy for reference calculations. See the [Win64](../../../benchmarks/truncated-pca-integrated-win64-2.20.json)
and [Linux](../../../benchmarks/truncated-pca-integrated-linux-2.20.json)
reports for the per-case measurements.
