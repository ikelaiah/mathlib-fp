# 2.34.0 release checklist

- [x] Fix the [worker reuse protocol](spec-2.34.md) before collecting timings.
- [x] Measure creation, first calls, throughput, crossover and teardown with
  1, 2, 4 and 8 requested workers. Verify bitwise results, cancellation,
  failures, reuse, heap cleanup and shutdown. Record [Phase 1 evidence](../benchmarks/workers-2.34.md).
- [x] Compare whole batches against the best current worker count. Design
  explicit ownership, memory limits, floating-point controls, cancellation
  and failure semantics before deciding on a public API.
- [x] Implement opt-in reuse and test the integrated API,
  concurrent use rules, unsupported targets and fallback behavior.
- [x] Update examples, performance guidance, comparison, roadmap and API
  documentation.
- [x] Verify [clean archives](../docs/releases/2.34.0/qualification.md#archive-verification)
  and the [Lazarus consumer](https://github.com/ikelaiah/mathlib-fp/actions/runs/53242234428).
  Record final checks on [PR #113](https://github.com/ikelaiah/mathlib-fp/pull/113).
- [x] Merge PR #113 and verify [main CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/53247836979)
  on [`9c4ae6f`](https://github.com/ikelaiah/mathlib-fp/commit/9c4ae6fe331a379c55a7fe4bd9e1c0707973ebee) before tagging.
- [x] Publish [v2.34.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.34.0) and verify the banner,
  checksums, both source archives, GitHub ZIP and [Win64 package consumers](https://github.com/ikelaiah/mathlib-fp/actions/runs/53248688526).
- [x] Verify the [deployed manual](https://github.com/ikelaiah/mathlib-fp/actions/runs/53248658815)
  and all 594 offline downloads across 48 versions. See
  [tag qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/53248658665) and
  [the release record](https://github.com/ikelaiah/mathlib-fp/pull/113) for evidence and checksums.
