# 2.32.0 release checklist

- [x] Compare gathering and direct access, define [lifetime and overlap](spec-2.32.md),
  and measure [single and repeated passes](../benchmarks/channel-2.32.md).
- [x] Implement retained views, test bounds, aliases, numerical order and
  rejected writes. Add Example 67 and update the library comparison.
- [x] Preserve all 3,496 previous declarations and verify the ten targeted
  faults against the unmodified control.
- [x] Check Windows consumers, both [clean archives](../docs/releases/2.32.0/qualification.md#release-checks),
  CI, offline manuals, evidence digests and performance results.
- [x] Prepare stable metadata for [PR #106](https://github.com/ikelaiah/mathlib-fp/pull/106).
  Record the final commit checks on the PR.
- [ ] After review, merge, verify main CI, tag, publish and check the
  downloads and live site following [RELEASING.md](../RELEASING.md).
