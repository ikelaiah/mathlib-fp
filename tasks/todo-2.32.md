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
- [x] Merge, verify [main CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/53132081089)
  on `4c20ea0` and [publish v2.32.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.32.0)
  on 1 January 2027.
- [x] Verify source and offline manual checksums, run the quick start and
  Examples 57–67 from both source downloads, and test the
  [Lazarus package consumers](https://github.com/ikelaiah/mathlib-fp/actions/runs/53133149576).
- [x] Audit the [tagged qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/53133127786)
  and [live documentation](https://github.com/ikelaiah/mathlib-fp/actions/runs/53136229805).
  See [PR #106](https://github.com/ikelaiah/mathlib-fp/pull/106) for the
  tagged results and the Windows FFT timing advisory.
