# 2.19.0 candidate review

[Draft PR #90](https://github.com/ikelaiah/mathlib-fp/pull/90) implements
the [activation criteria and checklist](../../../tasks/spec-2.19.md).

- Compare the [candidate API snapshot](../../reference/api/public-api-2.19.0.json)
  with [2.18.0](../../reference/api/public-api-2.18.0.json). Only the release field changes.
- Inspect eligibility in [DenseKernels](../../../src/AlgebraLib.DenseKernels.pas)
  and the [two-column kernel](../../../src/AlgebraLib.DenseSSE2.inc).
  Check that validation and overlap handling run before dispatch.
- Review [bitwise and fallback tests](../../../tests/TestParallelMultiply.pas),
  [isolated faults](../../../tools/check_simd_mutations.py) and
  [paired timings](../../../benchmarks/simd-2.19.md#integrated-library-results).
- Check the [qualification record](qualification.md) before promotion.
  Stable links and the security support window remain on 2.18.0 until publication.
