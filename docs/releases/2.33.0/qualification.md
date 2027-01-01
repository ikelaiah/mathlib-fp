# Qualification for mathlib-fp 2.33.0

The [API snapshot](../../reference/api/public-api-2.33.0.json) preserves
all 3,508 declarations in 57 units, including their classifications.
The default remains portable. The [build option](../../guides/domains/portable-performance.md#opt-in-avx2-double-multiplication)
adds no runtime dependency.

## Release checks

The [Linux run](https://github.com/ikelaiah/mathlib-fp/actions/runs/53201884326)
and [Windows job](https://github.com/ikelaiah/mathlib-fp/actions/runs/53201571989/job/164749685918)
passed the native and forced SSE2 checks and detected six injected
AVX2 faults each. The [public study](../../../benchmarks/avx2-integrated-2.33.md)
covers three process pairs on each host, the initial local timing
variation and the separate CPU emulation run.

See [numerical evidence](numerical-evidence-provenance.md), the
[matrix workflow](workflow-qualification.md) and the
[release checklist](../../../tasks/todo-2.33.md) for the remaining gates.
