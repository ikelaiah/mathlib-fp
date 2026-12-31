# 2.26.0 qualification

## Candidate evidence

[Hosted run](https://github.com/ikelaiah/mathlib-fp/actions/runs/52887422585) and [read-only artifact audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/52889759707) passed for candidate [defa803](https://github.com/ikelaiah/mathlib-fp/commit/defa8030c281b7aa10583785488a80ebad905973).

| Clean archive | Passed | Source SHA-256 |
| --- | ---: | --- |
| [Linux x86-64, network isolated](https://github.com/ikelaiah/mathlib-fp/actions/runs/52887422585/job/163731046020) | 200/200 | `0b22b27873a28ba5b8dc338210c4a6282359b5551b8ca5392c78f5c697596b48` |
| [Win64](https://github.com/ikelaiah/mathlib-fp/actions/runs/52887422585/job/163731046014) | 201/201 | `2c387e05d4a5cb0bd06efb2716dac89a2856df9a84aa50c2ec304c996084362f` |

Each platform passed 1,183 tests per profile (normal, optimized, checked with heap tracing, and dense SSE2), 63 examples and 44 output contracts. Heap traces were clean. The array control passed and all eight injected faults were detected. The 34 performance rows per platform had no flagged comparisons. Both SIMD timing checks passed with no reported slowdowns.

The audit verified both artifact digests, source receipts for 925 files, checksums and ZIP integrity. The two enclosed single-version manuals matched independent builds. All 752 paths and their contents agreed across platforms after line-ending normalization.

[PR CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/52887428767)
checked Win64 dispatch, Win32 fallback and both Lazarus package builds.
The [clean Win64 consumer](https://github.com/ikelaiah/mathlib-fp/actions/runs/52887559812)
built [Example 62](workflow-qualification.md) through a new package link
and reproduced all four expected lines.

The [independent array comparison](../../../benchmarks/arrays-2.26.md)
covered 7,228 shape pairs and 28,713 values per target. The maximum
scaled error was 5.551e−17. See the [numerical catalogue](numerical-evidence-provenance.md)
and [performance contract](performance-evidence.json).

## Final release verification

The checksums above identify the candidate only. Final metadata changes
both source archives. See [PR #99](https://github.com/ikelaiah/mathlib-fp/pull/99)
for the final branch checks and [release workflows](https://github.com/ikelaiah/mathlib-fp/actions/workflows/release-qualification.yml)
for tagged qualification.
