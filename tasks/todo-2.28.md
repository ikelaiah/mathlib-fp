# 2.28.0 execution checklist

## Planning

- [x] Review the [roadmap](../docs/project/roadmap.md), comparison guide and 2.27.0 evidence. GitHub had no open issues, pull requests or milestones on 2026-12-31.
- [x] Reproduce the [layout mismatch](plan-2.28.md#reproduce-on-v2270) on v2.27.0 in checked and optimized Linux builds.

## Phase 1 feasibility

- [x] Build a private FPC 3.2.2 probe. Compare direct copying, adjacent swaps and a public `ValueAt` gather followed by `FromValues`. For a single trial, compare filling a samples × channels matrix directly. For a mean alone, reduce the source layout.
- [x] Check shape and every output element against an independent coordinate loop and [NumPy transpose](https://numpy.org/doc/stable/reference/generated/numpy.transpose.html). Enumerate ranks 0–4 with extents 0–3 and every order (6,565 shape/order pairs). Add asymmetric and repeated extents, rank 32, cyclic orders, inverse and composition checks.
- [x] Check bits using integer representations of signed zeros, infinities, NaNs and finite sentinels. Reject malformed orders even on empty arrays. Exercise [0, High(SizeInt), High(SizeInt)] without forming overflowing strides.
- [x] In checked and optimized builds, reproduce all 12 readings and the matrix, mean, centering and peak checks. Inject reversed mapping and wrong-stride faults and require the reference checks to catch each.
- [x] At fixed rank, measure peak extra heap and allocation counts separately from timing for [8,1024,16] and [8,8192,16]. Include identity, last-axis-preserving and last-axis-moving orders. Report medians and ranges alongside payload bytes. Require at most one full result buffer plus rank-dependent overhead for the direct path.
- [x] Record reproduction commands, results, practical tradeoffs and a proceed or defer decision in the [plan](plan-2.28.md).

## Phase 2 API and implementation

- [x] Specify the method, mapping, defaults, errors, ownership, scalar and empty behavior, and size bounds. Keep the implementation portable and dependency-free.
- [x] Add FPCUnit coverage and Example 64 with a checked output contract. Exercise the array-to-matrix handoff and independent aliases. Compare an API preview with all 3,479 declarations in [2.27.0](../docs/reference/api/public-api-2.27.0.json).

## Phase 3 engineering evidence

- [x] Repeat reference, storage and fault checks on the integrated API on Linux x86-64, Win64 and Win32. Verify normal, optimized and checked builds, heap traces, examples, output contracts and clean Lazarus consumers.
- [x] Document when to reorder, reshape or keep the input layout in the [array guide](../docs/guides/domains/algebra.md) and [library comparison](../docs/guides/topics/comparison.md). Update task links and the capability inventory. Keep timing claims specific to the measured workloads.

## Phase 4 release

- [x] Prepare stable metadata, API snapshot, changelog, release notes and evidence.
- [ ] Verify hosted CI, both extracted archives, checksums and offline manuals before review.
- [ ] Follow [RELEASING.md](../RELEASING.md) for stable metadata, merged-commit CI, tagging, qualification, publication and verification of downloads and live documentation.
