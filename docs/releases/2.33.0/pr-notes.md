# Reviewing the 2.33.0 dense product

- Review the [CPU and OS checks](../../../src/AlgebraLib.DenseAVX2.inc)
  before the first vector instruction. Compare each lane with the
  existing SSE2 correction and check the tail and worker offsets in
  [DenseKernels](../../../src/AlgebraLib.DenseKernels.pas).
- Check [dispatch coverage](../../../tests/TestParallelMultiply.pas),
  [fault tests](../../../tools/check_simd_mutations.py) and
  [public measurements](../../../benchmarks/avx2-integrated-2.33.md).
- Follow the [checklist](../../../tasks/todo-2.33.md) for release gates.
