# 2.28.0 qualification

## Engineering checks

The [axis permutation study](../../../benchmarks/axis-permutation-2.28.md)
checks complete output shapes and words independently of FPCUnit. See the
[Windows run](https://github.com/ikelaiah/mathlib-fp/actions/runs/52936721171)
for the Win64 and Win32 builds and clean Lazarus package consumers.
The [API snapshot](../../reference/api/public-api-2.28.0.json) contains
3,480 declarations across 57 units. Comparison by unit, owner, kind,
name, signature and classification retained every 2.27.0 declaration.

## Release checks

The [release procedure](../../../RELEASING.md) requires extracted source
archives on Linux and Windows. Include all 1,205 tests, 65 examples,
46 output contracts, the [eight targeted faults](../../../tools/check_axis_permutation_mutations.py)
and [numerical catalogue](numerical-evidence-provenance.md). Check the
source and offline manual digests, gate logs, [performance results](performance-evidence.json)
and the [trial workflow](workflow-qualification.md) for each platform.

Use the [release pull request](https://github.com/ikelaiah/mathlib-fp/pulls?q=is%3Apr+head%3Arelease%2F2.28.0)
for the qualified branch revision, run links and artifact verification.
After the squash merge, use the [tagged runs](https://github.com/ikelaiah/mathlib-fp/actions?query=branch%3Av2.28.0)
for the published commit. Source archives embed the commit ID, so the
published checksums can differ even when the tracked trees agree.
The [release page](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.28.0)
provides source and offline documentation downloads with SHA-256 files.
