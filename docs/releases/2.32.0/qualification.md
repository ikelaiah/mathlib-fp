# Qualification for mathlib-fp 2.32.0

The [snapshot](../../reference/api/public-api-2.32.0.json) contains 3,508
declarations in 57 units. Comparing declarations including classification
preserves all 3,496 existing rows. The additions are a record, ten methods
and a type alias. Existing contiguous operations keep their signatures.

The [numerical checks](numerical-evidence-provenance.md) compare 2,866
selections with contiguous vectors. All ten targeted faults triggered
their expected assertions after a clean control. The [workflow](workflow-qualification.md)
and [study](../../../benchmarks/channel-2.32.md) cover ownership and
storage choices.

On Linux x86-64 all 1,245 tests passed in normal, checked, optimized
and heap-traced FPC 3.2.2 builds. The trace reported zero unfreed blocks.
The [Windows study](https://github.com/ikelaiah/mathlib-fp/actions/runs/53125943073)
passed all ten view tests in checked and optimized builds on Win32 and
Win64. A clean Lazarus 4.8 project reproduced Example 67. The
[Win64 timing audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/53126513488)
confirmed zero allocations on the direct path across all measured cases.

## Release checks

Candidate `86d8b4b` passed [CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/53126374823)
and [clean archive qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/53126370752).
The [artifact audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/53128546837)
matched both source digests, checked independent offline builds and
compared all 858 manual files after normalizing line endings. Linux
passed 215 gates and Windows passed 216 including Lazarus. Each archive
passed 1,245 tests per profile, a clean heap check, 68 examples and 50
output contracts. The numerical catalogue detected all 45 injected faults
and the targeted view suite detected all ten.

Both 34-row [performance panels](performance-evidence.json) passed without
advisories. Integrated SIMD checks passed. The separate channel timings
favor direct access for a single pass and gathering once for eight passes
over 32 channels on both tested hosts.

[PR #106](https://github.com/ikelaiah/mathlib-fp/pull/106) records the final
commit checks and evidence digests after stable preparation. Follow the
[checklist](../../../tasks/todo-2.32.md) for the merged commit and downloads.
