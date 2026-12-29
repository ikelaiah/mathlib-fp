# 2.20.0 truncated PCA checklist

## Feasibility

- [x] Check the dense PCA baseline and commit the [contract and gates](spec-2.20.md) before measuring.
- [x] Implement an [isolated bounded partial fit and held-out projection](../benchmarks/TruncatedPCAPrototype.pas).
- [x] Validate residuals, spaces, variance, reconstruction, failure paths and replay in a checked build.
- [x] Compare optimized end-to-end fits on all three primary shapes and retain [raw results](../benchmarks/truncated-pca-win64-2.20.json).
- [x] Record the [Win64 feasibility decision and limits](../benchmarks/truncated-pca-2.20.md). Production code is unchanged.
- [x] Run [checked and optimized Linux jobs](https://github.com/ikelaiah/mathlib-fp/actions/runs/51175237464) and retain the [Linux report](../benchmarks/truncated-pca-linux-2.20.json).
- [x] [Replay the Linux inputs on Win64](../benchmarks/truncated-pca-win64-replay-2.20.json) and compare both platforms against the [activation criteria](../benchmarks/truncated-pca-2.20.md#cross-platform-activation-decision). Both passed all numerical gates and 3/3 primary shapes.

## Phase 2 implementation

- [x] Finalize [supported inputs, rank and convergence policy, ownership and public API](spec-2.20.md#phase-2-public-contract).
- [x] Generate the [analytic offline fixture](../tests/TruncatedPCAFixtures.inc) and add [eight FPCUnit tests](../tests/TestTruncatedPCA.pas).
- [x] Implement the opt-in fit and transform with training means, variance, residuals and a shared iteration budget. Keep both existing PCA entry points unchanged.
- [x] Check full-PCA compatibility, bad inputs, held-out projections, replay and missed leading directions. All 1,124 tests passed on checked and optimized Win64 and optimized Win32. The Win64 heap trace had zero unfreed blocks.
- [x] Check the public calls against NumPy full SVD in [checked and optimized runs](spec-2.20.md#phase-2-verification). All 20 cases met the expected accuracy or failure policy on Win64.

## Phase 3 integration and engineering qualification

- [x] Detect [10 isolated faults](../tools/check_truncated_pca_mutations.py) on Win64 and [Linux](https://github.com/ikelaiah/mathlib-fp/actions/runs/51220506907/job/158209086509) with clean controls.
- [x] Benchmark the [public fit](../benchmarks/truncated-pca-2.20.md#integrated-library-results) on identical inputs. Both hosts passed 3/3 primary shapes and all 20 accuracy and failure cases.
- [x] Keep the sample variance divisor in Double precision. Verify matching output bytes for all 11 successful public fits on the tested Win64 and Linux builds.
- [x] Add [example 56](../examples/56_truncated_pca.pas) with a held-out batch, reconstruction and a checked training-mean baseline.
- [x] Document [work, convergence and failure handling](../docs/guides/domains/machine-learning.md#truncated-pca) and update the [capability inventory](../docs/reference/capabilities.md).
- [x] Repeat the 1,124-test suite on checked and optimized Win64 and optimized Win32. Verify zero leaks in the checked build, 57 example builds, 38 output contracts and 27 documentation snippets.
- [x] Preview the 2.20.0 API. All 3,385 existing declarations remain and 16 additions in `MLLib.Analysis` bring the total to 3,401 across 56 units.

## Release candidate and publication

- [x] Align the candidate version and Lazarus package, keep stable downloads on 2.19.0 and prepare the [release notes](../docs/releases/2.20.0/release-notes.md).
- [x] Regenerate both [API files](../docs/reference/index.md) twice with identical bytes. The 3,385 previous declaration records are unchanged and the 16 additions are confined to MLLib.Analysis.
- [x] Update the versioned [numerical catalogue](../docs/releases/2.20.0/numerical-evidence.json) and [performance contract](../docs/releases/2.20.0/performance-evidence.json). Add fixture and mutation checks to offline qualification.
- [x] Qualify [candidate c91d5ce](../docs/releases/2.20.0/qualification.md) from clean archives. All [173 Linux and 174 Windows checks](https://github.com/ikelaiah/mathlib-fp/actions/runs/51242300670) passed. Verify both evidence bundle digests and offline ZIP checksums.
- [x] Pass all 174 local Win64 checks, Win32 ABI and checked optimized tests, both Lazarus packages and a fresh package consumer. Verify the combined documentation ZIP and all 33 version entries.
- [x] Pass [ordinary CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/51242309250) and [PCA qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/51242309236).
- [x] Review [two local FFT timing flags](../docs/releases/2.20.0/qualification.md#performance-review) against 2.19.0. Both binaries matched the qualification executable. Keep the original thresholds and results.
- [x] Promote 2.20.0, align downloads and security support, and move the [roadmap](../docs/project/roadmap.md#previous-published-stable-release-2210--masked-kalman-filtering) to 2.21.0.
- [x] Merge [PR #91](https://github.com/ikelaiah/mathlib-fp/pull/91) as `8528770` and verify [Linux and Windows CI on main](https://github.com/ikelaiah/mathlib-fp/actions/runs/51307222642).
- [x] Publish [v2.20.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.20.0) from that commit. Verify all three archive checksums and all six GitHub asset digests.
- [x] Compare the 774 files in each source download with the tag. Build the README and a fresh Lazarus PCA consumer from GitHub’s automatic ZIP.
- [x] Verify [documentation deployment](https://github.com/ikelaiah/mathlib-fp/actions/runs/51308512832), the live guide and all 33 versions in the offline ZIP.
- [x] Confirm all [173 Linux and 174 Windows checks on the tag](https://github.com/ikelaiah/mathlib-fp/actions/runs/51308512721). See the [published checksums](../docs/releases/2.20.0/qualification.md#published-release).
