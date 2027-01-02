# Releasing mathlib-fp

Use this checklist for every mathlib-fp release.

## Before tagging

- [ ] Freeze the public API and review exception, rounding, random-state, and
  ownership semantics in the reference docs.
- [ ] Confirm the version matches in `VERSION`, `packages/lazarus/mathlib_fp.lpk`,
  the README badge, and `CHANGELOG.md`.
- [ ] Confirm the release section has the publication date and **Unreleased**
  contains only changes made after that release.
- [ ] Confirm CI passes with FPC 3.2.2 on Linux and Windows and builds with the
  minimum supported Lazarus 4.8 on Windows.
- [ ] Confirm CI compiles and runs every example and builds the Lazarus package.
- [ ] Run the heavyweight `Release qualification` workflow (on release-branch
  pushes, weekly schedule, or manual dispatch) and review its evidence. Unlike
  ordinary PR CI, it owns mutation testing, full performance/portability
  evidence, migration and workflow rehearsal, convergence/2.0 promotion
  checks, and clean-archive, checksum, and network-isolated qualification.
- [ ] Run normal, optimized, runtime-checked, and heap-traced test builds; verify
  the heap-traced run reports zero unfreed blocks.
- [ ] Run `tools/check_performance_evidence.py`; require every exact
  correctness/allocation/storage gate and review same-run and matching-host
  timing movements without treating machine-specific timings as hard limits.
- [ ] Confirm the Lazarus package and complete test suite compile and pass for
  both Win64 and Win32.
- [ ] From 2.35.0, check `repeated-solve-evidence` and the three loads in
  [Example 69](examples/69_repeated_solves.pas) on both clean archives.
  Review [paired solve timings](benchmarks/repeated-solves-2.35.md),
  peak memory, scaled residuals and sensitivity separately. The benchmark
  needs a checkout containing the v2.34.0 tag.
- [ ] From 2.34.0, verify `team-evidence`, the partial-startup check and
  five detected faults in `team-mutations`. Inspect [batch evidence](benchmarks/worker-batches-2.34.md)
  against tuned controls and confirm serial fallback on Unix without `cthreads`.
- [ ] From 2.33.0, check `src/AlgebraLib.DenseAVX2.inc` and the
  `dense-avx2` profile in each archive. On native AVX2 machines inspect
  `avx2-probe`, six `avx2-mutations` faults and `avx2-integrated/samples.csv`.
  Review all slowdowns and verify fallback on Win32 and with forced CPU
  restrictions. Repeat [Example 52](examples/52_parallel_multiply.pas).
- [ ] From 2.19.0, check the extracted archive includes
  `src/AlgebraLib.DenseSSE2.inc`. Verify the separate `dense-sse2` suite
  and Win32 fallback. On Windows and Linux x86-64, require both clean
  controls and all seven faults in `simd-mutations`. Review the ratios in
  `logs/simd-integrated.log` and retain `simd-integrated/samples.csv`.
  A timing review needs investigation before promotion. A bit mismatch,
  missing sample or surviving mutation fails qualification.
- [ ] From 2.20.0, verify the regenerated truncated PCA fixture and all ten
  targeted mutations on both clean archives. Review the independent SVD
  and resource comparisons in the [PCA report](benchmarks/truncated-pca-2.20.md)
  separately. Their NumPy reference runs outside the offline suite.
- [ ] From 2.21.0, check the independent masked Kalman reference tests,
  fixture freshness and all 13 targeted faults on both extracted archives.
  Verify [example 57](examples/57_sensor_dropout.pas) through recovery.
  Compare [heap and numerical results](benchmarks/masked-kalman-2.21.md)
  on matched Win64 and Linux builds. Review timings separately.
- [ ] From 2.22.0, require the smoothing reference tests, fixture freshness
  and all 17 targeted faults with a passing control on both clean archives.
  Check [Example 58](examples/58_historical_trajectory.pas) through recovery
  and review [numeric history, peak heap and timing](benchmarks/kalman-smoothing-2.22.md).
  Confirm the spectral and wavelet/DCT runners still pass with the shared
  allocation counter.
- [ ] From 2.23.0, verify both regenerated resampling fixture digests,
  22,662 outputs, all eight targeted faults and Example 59 on both
  archives. Review [timing, heap and frequency response](benchmarks/resampling-2.23.md)
  separately, including the longer paired FFT runs.
- [ ] From 2.24.0, require `checkpoint-fixtures`, `checkpoint-replay`
  and `checkpoint-mutations` on both clean archives. Check the legacy
  reader, two clean controls, 11 targeted failures and exact separate
  process replay in [Example 60](examples/60_streaming_dsp_checkpoints.pas).
  Review [bounded storage, timings and cross-target replay](benchmarks/checkpoints-2.24.md#phase-3-engineering-evidence)
  and verify the shared allocation counter with the spectral and
  wavelet/DCT runners.
- [ ] From 2.25.0, check `fir-response` and `fir-mutations` on both
  clean archives. Compare [the independent Fourier sums](benchmarks/fir-2.25.md),
  all eight targeted faults and the gain and tail output of
  [Example 61](examples/61_fir_response.pas).
- [ ] From 2.26.0, check Example 62, the clean control and all eight
  `ndarray-mutations` faults on the extracted archives. Run
  [the independent array comparison](benchmarks/arrays-2.26.md)
  separately with NumPy and check temporary storage at fixed rank.
- [ ] From 2.27.0, check Example 63 and all 12 `array-reduction-mutations`
  faults on the extracted archives. Repeat the [public reduction checks](benchmarks/array-reductions-2.27.md#phase-3-engineering-evidence)
  separately with NumPy and inspect storage at fixed output size.
- [ ] From 2.28.0, verify Example 64 and all eight `axis-permutation-mutations`
  faults in both extracted archives. Repeat the [reference checks](benchmarks/axis-permutation-2.28.md)
  separately with NumPy and inspect peak storage.
- [ ] From 2.29.0, verify Example 65 and all nine `multi-axis-mutations`
  faults in both archives. Repeat the [reference and storage checks](benchmarks/multi-axis-2.29.md#engineering-results)
  with `--library` and compare the single-axis path with 2.28.0.
- [ ] From 2.32.0, verify Example 67 and all ten `view-mutations` faults
  on both extracted archives. Review [the channel study](benchmarks/channel-2.32.md)
  for single and repeated passes and peak storage.
- [ ] From 2.31.0, check Example 66 and all 11 `vector-mutations` faults
  on both clean archives. Reproduce the high-precision fixture with
  `python3 tools/generate_vector_reference.py --check` and repeat the
  [dense grid and calibration study](tasks/spec-2.31.md#integration-checks).
- [ ] Register `packages/lazarus/mathlib_fp.lpk` as a package link in a clean
  Lazarus profile and compile a small consumer project. This is a runtime-only
  package and is not installed into the IDE.
- [ ] Check all Markdown links and compare documented public names with the
  declarations in each unit's `interface` section.
- [ ] Build the current release under its versioned static-site path, rebuild
  each listed older version from its tag, and verify the root page identifies
  the current release without replacing an older directory.
- [ ] Verify every output-producing runnable documentation fence and every
  release-facing example output contract, including final success markers.
- [ ] Run milestone-specific automated evidence. For 1.9.3, regenerate the
  exact API snapshot/reference, require a clean second generation, run
  `python tools/test_api_decision.py` and
  `python tools/check_api_decision.py`, then compile/run every selected common
  program with `python tools/check_doc_examples.py --compiler fpc`. Confirm no
  `src/` interface diff and review the exact source/behavior/warning/packaging
  consequences before the checksummed clean-archive qualification.
- [ ] For 1.9.5, run `python tools/test_performance_evidence.py` and
  `python tools/check_performance_evidence.py --compiler fpc`; confirm every
  published claim maps to a checked row, investigate every `review` comparison,
  and retain the generated `performance-results.json` with qualification.
- [ ] For 1.9.6, run `python tools/test_portability_evidence.py` and
  `python tools/check_portability_evidence.py --compiler fpc`; confirm the
  target/ABI matches the manifest, the source/package audit is clean, and the
  generated `portability-results.json` names exact checks and limitations.
- [ ] For 1.9.7, run `python tools/test_migration_rehearsal.py` and
  `python tools/check_migration_rehearsal.py --compiler fpc`; confirm both
  consumer projects assert all 13 domains, the alias-boundary consumer passes,
  compiler warnings match the manifest, and every alias decision records both
  direct-source and Lazarus-package evidence.
- [ ] For 1.9.8, run `python tools/test_workflow_qualification.py` and
  `python tools/check_workflow_qualification.py --compiler fpc`; confirm all
  three workflows exercise multiple domains, their success markers, diagnostic
  paths, and numerical bounds pass, their exported artifacts are produced, and
  their output and exports are byte-identical across two runs.
- [ ] For 1.9.9, run `python tools/test_convergence.py` and
  `python tools/check_convergence.py`; confirm the closed 1.10.0 manifest
  covers the roadmap scope, the final snapshot diff is empty across
  source/behaviour/warnings/packaging, the provenance audit covers every
  `src/` unit, the governance policies are complete, and no API design
  question remains open.
- [ ] Run exact network-isolated clean-archive qualification on Linux with
  `--source-archive`, `--source-checksum`, and `--network-isolated` only after
  the workflow has blocked new outbound connections. Windows cannot
  machine-block outbound without severing the hosted runner's heartbeat, so
  the Windows job verifies the checksummed clean ZIP and runs the full gate
  battery from the extracted archive without isolation. Review the recorded
  digest, archive file count, extracted offline HTML check, and
  target-specific artifacts.
- [ ] Build the deterministic offline documentation ZIP, verify its SHA-256,
  extract it without network access, and compare its `release.json`, examples,
  signatures, and limitations with repository Markdown.
- [ ] Review the MIT license, security contact route, repository URL, and
  supported-version policy.
- [ ] Confirm the exact commit to tag has green `linux` and `windows` CI jobs;
  do not tag an earlier local commit or an unmerged branch.

## GitHub repository check

- [ ] Set the repository description, website, and topics in the **About**
  panel so the project can be discovered.
- [ ] Confirm GitHub detects the MIT license and that Issues are enabled if
  they are the supported bug-reporting route.
- [ ] Under **Settings → Security → Code security**, enable private
  vulnerability reporting and verify that the **Report a vulnerability** form
  linked from `SECURITY.md` opens.
- [ ] Protect the default branch and require the Linux and Windows CI checks
  if the repository's collaboration model permits it.
- [ ] Confirm the issue forms and pull-request template render correctly.

Recommended commands:

```bash
git diff --check

cd tests
mkdir -p lib/release lib/optimized lib/checked lib/heap
fpc -B -FcUTF8 -Fu../src -FUlib/release TestRunner.lpr
./TestRunner -a --format=plain

fpc -B -O2 -FcUTF8 -Fu../src -FUlib/optimized TestRunner.lpr
./TestRunner -a --format=plain

fpc -B -Cr -Co -Ct -Sa -FcUTF8 -Fu../src -FUlib/checked TestRunner.lpr
./TestRunner -a --format=plain

fpc -B -gh -gl -FcUTF8 -Fu../src -FUlib/heap TestRunner.lpr
./TestRunner -a --format=plain

cd ..
sh ./build-examples.sh
for file in examples/*.pas; do
  "./example-bin/$(basename "${file%.pas}")" > /dev/null
done
python tools/check_example_output.py

python tools/build_docs.py --release X.Y.Z \
  --output build-temp/docs-site/X.Y.Z \
  --offline-archive build-temp/mathlib-fp-docs-X.Y.Z.zip
python tools/check_built_docs.py \
  --site build-temp/docs-site/X.Y.Z --release X.Y.Z

python tools/test_performance_evidence.py
python tools/check_performance_evidence.py --compiler fpc \
  --work-dir build-temp/performance

python tools/test_portability_evidence.py
python tools/check_portability_evidence.py --compiler fpc \
  --work-dir build-temp/portability

python tools/test_migration_rehearsal.py
python tools/check_migration_rehearsal.py --compiler fpc \
  --work-dir build-temp/migration-rehearsal

python tools/test_workflow_qualification.py
python tools/check_workflow_qualification.py --compiler fpc \
  --work-dir build-temp/workflow-qualification

lazbuild --build-all packages/lazarus/mathlib_fp.lpk
```

## Prepare the release banner

1. Edit the [reusable SVG](.github/release-banners/release-banner.svg).
   Update the title, version, headline and subtitle. Describe the illustration
   in `desc` when you change it.
2. From the repository root, export a new 1280 × 400 PNG with Inkscape.
   Replace `vX.Y.Z` with the tag and keep previous images intact.

   ```sh
   cd .github/release-banners
   inkscape release-banner.svg --export-filename=vX.Y.Z.png
   ```

3. Check the rendered text and diagram, then commit both files. Start the
   release notes with the following Markdown. Replace `COMMIT` with the
   full commit ID containing the PNG so later edits preserve older releases.
   Include the headline in the alt text and check the image in the preview.

   ```md
   ![mathlib-fp vX.Y.Z — Headline](https://raw.githubusercontent.com/ikelaiah/mathlib-fp/COMMIT/.github/release-banners/vX.Y.Z.png)
   ```

## Publish

1. On the validated release branch, finalize publication metadata: move the
   release entries out of **Unreleased**, add the date, update the README badge
   and current-release text, remove release-candidate wording, and update
   `SECURITY.md` to the maintained release line. Commit these changes and
   confirm the branch CI remains green.
2. Merge the validated release branch into the default branch. Do not tag the
   release branch.
3. Confirm the resulting exact default-branch commit has green required CI.
4. Open **Releases → Draft a new release** and create tag `vX.Y.Z` from that
   exact commit, replacing `X.Y.Z` with the version being published.
5. Use `mathlib-fp X.Y.Z` as the release title and include that version's
   changelog entries below the [release banner](#prepare-the-release-banner).
6. Mark it as the latest release, leave **pre-release** unchecked, and publish.
   GitHub automatically provides source `.zip` and `.tar.gz` downloads for the
   tag; no separately generated source archive is needed. The documentation
   workflow deploys the versioned site and attaches the offline HTML ZIP and
   checksum to the published release.

## Verify the published release

- [ ] Download and extract one of GitHub's source archives.
- [ ] Build the README quick start from the extracted archive, not the working
  tree.
- [ ] Confirm the archive includes `src/`, `docs/`, `examples/`, package
  metadata, tests, and the license, but no compiler output.
- [ ] Verify examples 57, 58, 59, 60 and 61 on both published source archives.
  Run the [restart example](docs/guides/domains/interchange.md#run-the-restart-example)
  across separate processes and compare the combined output with the uninterrupted run.
  Review the
  masked Kalman and smoothing checks in the tagged workflow.
- [ ] From 2.26.0, verify [Example 62](examples/62_array_calibration.pas)
  on both published source archives and check the tagged array fault results.
- [ ] From 2.27.0, verify [Example 63](examples/63_center_trials.pas) on both
  published source archives and check the tagged reduction fault results.
- [ ] From 2.28.0, run [Example 64](examples/64_reorder_trials.pas) from both
  published archives and check the tagged axis permutation fault results.
- [ ] From 2.29.0, verify [Example 65](examples/65_channel_statistics.pas)
  in both published archives and inspect the tagged multi-axis fault results.
- [ ] From 2.35.0, run [Example 69](examples/69_repeated_solves.pas)
  from the source archives and through the Lazarus package link.
- [ ] From 2.34.0, run [Example 68](examples/68_reuse_workers.pas) from both
  downloads and with a clean Lazarus profile. Verify the last reading is 1024.
- [ ] From 2.33.0, rebuild [Example 52](examples/52_parallel_multiply.pas)
  from both downloads with `-B -dMFP_DENSE_AVX2`. Verify serial and
  parallel output and inspect tagged AVX2 evidence on supported hosts.
- [ ] From 2.32.0, run [Example 67](examples/67_strided_channels.pas)
  on both downloads and with the tagged Lazarus package. Inspect all ten
  strided view fault results.
- [ ] From 2.31.0, run [Example 66](examples/66_vector_transforms.pas)
  with both published archives and the tagged Lazarus package. Inspect
  the 11 vector fault results on the tag.
- [ ] Register `packages/lazarus/mathlib_fp.lpk` as a package link in a clean
  Lazarus profile, then compile and run a consumer project.
- [ ] Download the offline documentation ZIP, verify its adjacent SHA-256, and
  confirm its landing page identifies the release and links older versions.
- [ ] Mark only the maintained release lines as supported in `SECURITY.md`.
