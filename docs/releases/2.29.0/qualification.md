# 2.29.0 qualification

## Engineering checks

The [public reference run](../../../benchmarks/multi-axis-2.29.md#engineering-results)
covers six statistics with and without retained dimensions. The
[Windows run](https://github.com/ikelaiah/mathlib-fp/actions/runs/52966459042)
covers Win64 and Win32, including clean Lazarus 4.8 package consumers.
The [snapshot](../../reference/api/public-api-2.29.0.json) contains
3,486 declarations across 57 units. Comparison by unit and full
declaration retained all 3,480 entries from 2.28.0.

## Release checks

Follow the [release procedure](../../../RELEASING.md) on extracted
Linux and Windows sources. Verify 1,217 tests per profile, heap traces,
66 examples, 47 output contracts, the [multi-axis faults](../../../tools/check_multi_axis_mutations.py),
the [numerical catalogue](numerical-evidence-provenance.md) and the
[performance contract](performance-evidence.json). Check the source and
manual digests for each platform and compare the normalized offline files.

The [release pull request](https://github.com/ikelaiah/mathlib-fp/pulls?q=is%3Apr+head%3Arelease%2F2.29.0)
records the qualified branch commit and evidence links. Squashing changes
the commit ID embedded in archives. Use the [tagged workflow runs](https://github.com/ikelaiah/mathlib-fp/actions?query=branch%3Av2.29.0)
and [published SHA-256 files](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.29.0)
to verify the shipped sources and offline manual. Rebuild the
[trial workflow](workflow-qualification.md) from the downloads.
