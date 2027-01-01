# Qualification for mathlib-fp 2.31.0

The [API snapshot](../../reference/api/public-api-2.31.0.json) contains
3,496 declarations across 57 units. All 3,488 previous declarations remain.
The only additions are eight methods on `TVectorKit`. The checked-in
snapshot and reference match the design preview byte for byte.

## Numerical and performance checks

On Linux x86-64 the checked and optimized FPC 3.2.2 profiles each passed
142,372 [dense reference cases](numerical-evidence-provenance.md).
The largest scaled error was below 1.33 × 10⁻¹⁶ and the largest tiny
normal relative error was below 2.19 × 10⁻¹⁶. All 11 targeted vector
faults triggered their expected assertions after the unmodified control
passed. See [engineering evidence](../../../tasks/spec-2.31.md#engineering-evidence)
and the [end-to-end workflow](workflow-qualification.md).

The [Win32 and Win64 study](https://github.com/ikelaiah/mathlib-fp/actions/runs/53112337961)
passed the same 142,372 cases per build, in both profiles. Scaled error
stayed below 1.12 × 10⁻¹⁶ on Win32 and 1.75 × 10⁻¹⁶ on Win64.
Tiny normal relative error stayed below 2.19 × 10⁻¹⁶ on both.
A separate Lazarus 4.8 project registered the package in a clean profile,
built Example 66 and reproduced all five output lines.

## Release checks

Candidate `8f905e5` passed [CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/53113052312)
and [archive qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/53113047566).
The [artifact audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/53114882713)
matched source digests, checked the offline manuals against independent
builds and compared all 843 manual files after normalizing line endings.
Linux passed 212 gates and Windows passed 213 including Lazarus. Each
archive passed 1,235 tests per profile, a clean heap check, 67 examples,
49 output contracts, 43 numerical fault injections and 11 vector injections.

Both hosts passed the 34-row [performance panel](performance-evidence.json)
without advisories. Integrated SIMD measurements passed on both hosts.
The separate [vector study](../../../tasks/spec-2.31.md#engineering-evidence)
reports variability when the first input is subnormal.

[PR #105](https://github.com/ikelaiah/mathlib-fp/pull/105) records the final
commit checks and artifact digests after the metadata update. Follow the
[checklist](../../../tasks/todo-2.31.md) for the merged commit and published downloads.
