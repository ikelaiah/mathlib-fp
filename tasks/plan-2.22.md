# Release plan for mathlib-fp 2.22.0

**Recommendation.** Finish [draft PR #93](https://github.com/ikelaiah/mathlib-fp/pull/93)
as a single-feature minor release. Keep 2.21.0 as the published stable
version through candidate qualification. Set the release date after review.

## What users gain

When sensors recover after an outage, an analyst can use the later readings
to revise the estimated path through the gap. The online tracker keeps its
current state. In Example 58 the cart's estimated position at three seconds
changes from 3.2625 m to 4.0221 m and its standard deviation falls from
1.1713 m to 0.4165 m. The last estimate agrees with filtering exactly.

Freeze the [proposed API](https://github.com/ikelaiah/mathlib-fp/blob/a66f95ce7a783047f2ee84225d57e18014018eb0/tasks/spec-2.22.md)
around `Smooth`, `SmoothMasked`, `SmoothingHistoryBytes` and
`TKalmanSmoothingResult`. Preserve prediction timing, sensor masks and
existing filtering and forecasting behavior. Document that history grows
as O(T n²) for T rows and n state components. The estimate covers numeric
history only. A singular prediction needed for a backward solve raises
`EStateSpaceError` and leaves the filter unchanged.

Keep fixed-lag streaming, imputation, parameter estimation, nonlinear
models and persistence out of scope. Revisit [windowed low-pass FIR
design](../docs/project/roadmap.md#windowed-low-pass-fir-design) separately
when a workflow justifies it.

## Starting point

The [2.21.0 release](../docs/releases/2.21.0/qualification.md) is published.
The [PR checklist](https://github.com/ikelaiah/mathlib-fp/blob/a66f95ce7a783047f2ee84225d57e18014018eb0/tasks/todo-2.22.md)
records feasibility, integration and engineering results. Continue that
checklist for approval and publication.

Local preflight used a source archive of PR head `a66f95c` based on
`main` at `75e67cd`, with FPC 3.2.2 on Linux x86-64.

| Check | Observed result |
| --- | --- |
| Full FPCUnit run | 1,142 passed, including 9 smoothing tests, zero ignored |
| Independent reference | 6 Python tests passed and fixture matched exact joint conditioning |
| Example 58 | Reported 240 history bytes, the expected trajectory and the success marker |
| Documentation and API decision checks | Passed against the 2.21.0 baseline |
| Temporary 2.22.0 snapshot and reference | Two generations matched byte for byte. All 3,412 prior identities and classifications survived, including 131 compatibility entries. Six additions bring the total to 3,418. |

**Qualification trigger.** The candidate updates `VERSION` from 2.21.0 to 2.22.0. The
[qualification workflow](../.github/workflows/release-qualification.yml)
reads that file. The [PR's qualification script](https://github.com/ikelaiah/mathlib-fp/blob/a66f95ce7a783047f2ee84225d57e18014018eb0/tools/qualify_release.py)
enables its three smoothing checks starting at 2.22.0. Require their
individual results on the candidate and again on the published tag.

## 1. Prepare the candidate on PR #93

- [x] Recheck the PR head and base. Review changes since the preflight,
  including the shared benchmark allocation counter. Repeat affected checks.
- [x] While `VERSION` is still 2.21.0, run
  `python3 tools/update_api_snapshot.py --next-minor` from the repository
  root. Review the six additions and regenerate to check stability.
  Preserve every historical snapshot. Remove the temporary StateSpace
  interface allowance in `tools/check_docs.py` as the new baseline takes over.
- [x] Set `VERSION`, Lazarus package metadata, `docs/layout.json` and the
  current and API versions in `docs/versions.json` to 2.22.0. Set candidate
  state, name the actual source branch, retain 2.21.0 as published stable
  and add it to the historical checks. Align README, changelog, support
  page, roadmap and release notes with candidate status.
- [x] Prepare the 2.22.0 numerical, workflow, performance and qualification
  records. Add Example 58 and smoothing gates to [RELEASING.md](../RELEASING.md).
  Rebuild the documentation, verify older releases, check all example
  contracts and confirm the new API appears in the generated reference.

## 2. Qualify one identified candidate commit

Run normal PR CI and manually dispatch **Release qualification** on the
candidate branch. The feature branch falls outside the automatic
`release/*` push trigger. Match the run SHA to the reviewed commit.

- [x] Verify checksummed archives on network-isolated Linux and on Windows.
  Require passing normal, optimized, runtime-checked, heap-traced and SIMD
  runs, zero leaks, Win32 fallback, and Win32 and Win64 Lazarus 4.8 builds.
  Run a consumer in a fresh profile. Retain the existing regression gates.
- [x] Inspect `kalman-smoothing-reference`, `kalman-smoothing-fixture` and
  `kalman-smoothing-mutations` on both platforms. Require a passing control,
  all 17 targeted faults detected, the 28 reference states within the
  specified 1e-11 bounds and exact terminal parity. Verify rollback,
  ownership, singular solves and history overflow.
- [x] Run all 59 examples and 40 output contracts at the reviewed scope.
  Check Example 57 for filtering and 58 for smoothing. Review allocation,
  peak heap and timing evidence separately, including the spectral and
  wavelet/DCT benchmarks that share the counter.
- [x] Record the SHA, workflow links, artifact digests, offline documentation
  checksums and any timing investigations in the qualification report.
  Hold promotion for missing evidence, API drift or failed correctness
  checks. Fix on the branch and requalify the changed candidate.

## 3. Approve, publish and verify

- [x] Prepare the dated changelog, badges, download links, version manifest,
  security support window and roadmap. Leave 2.23.0 scope open.
- [ ] Obtain review and approval. Confirm the publication date and the
  corresponding 2.21.x support deadline. Recheck branch CI before merging.
- [ ] Verify green Linux and Windows CI on the exact merged `main` commit.
  Tag that commit as `v2.22.0` and publish using the
  [release procedure](../RELEASING.md#publish).
- [ ] Verify qualification on the published tag, source archive contents,
  download checksums, README quick start, Examples 57 and 58, the offline
  ZIP and the live versioned site. Confirm the 2.21.0 pages remain available.
  Record the release URL, tag SHA and verification results in the checklist.
  If a published defect needs a code fix, preserve the tag and prepare a
  patch release.
