# mathlib-fp documentation

Find the route that matches what you need; release evidence is archived separately from maintained user guidance.

## New here?

Start with the [first program and beginner guide](start/beginner-guide.md), then use the [recipes](start/recipes.md), [cheatsheet](start/cheatsheet.md), or checked [runnable examples](../examples/README.md).

## I know my task

Use the [task index](guides/tasks.md), browse [domain guides](guides/domains/index.md), or choose a [focused topic](guides/topics/index.md).

## I need exact behaviour

Version 2.24.0 adds [streaming DSP checkpoints](guides/domains/interchange.md#streaming-dsp-checkpoints).
For 2.25.0, see [FIR design in hertz](guides/domains/engineering.md#fir-design-and-response-in-hertz)
and the [library comparison](guides/topics/comparison.md#choosing-for-a-sensor-workflow).

Version 2.26.0 adds [multidimensional calibration](guides/domains/algebra.md#calibrate-multidimensional-arrays).

Version 2.29.0 adds [multi-axis statistics](guides/domains/algebra.md#reduce-multiple-axes).

[Version 2.29.1](releases/2.29.1/release-notes.md) corrects small
gamma and chi-squared upper tails.

[Version 2.31.0](releases/2.31.0/release-notes.md) adds
[real vector transforms](guides/domains/algebra.md#transform-real-vectors)
with reusable destinations and faster channel calibration.

[Version 2.30.0](releases/2.30.0/release-notes.md) adds
[log probabilities](guides/domains/probability.md#report-log-probabilities).

[Version 2.32.0](releases/2.32.0/release-notes.md) adds
[strided channel views](guides/domains/algebra.md#read-interleaved-channels).

[Version 2.33.0](releases/2.33.0/release-notes.md) adds
[opt-in AVX2 Double products](guides/domains/portable-performance.md#opt-in-avx2-double-multiplication).

[Version 2.34.0](releases/2.34.0/release-notes.md) adds
[reusable Double workers](guides/domains/portable-performance.md#reuse-workers-for-double-products).

The [2.35.0 candidate](releases/2.35.0/release-notes.md) speeds up
[repeated Double solves](guides/domains/dense-linear-algebra.md#solve-repeated-systems)
with LU and Cholesky factors.

Consult the [2.35.0 API reference](reference/api/reference-2.35.0.md),
[capability inventory](reference/capabilities.md),
[support matrix](project/support.md), and
[API conventions](reference/api/conventions-2.0.md).

## Domains

Browse [all domain guides](guides/domains/index.md) when you know the library family rather than the task.

## Project and maintenance

See the [roadmap](project/roadmap.md), [governance](project/governance.md), [project health](project/health.md), [contribution guide](../CONTRIBUTING.md), and [feedback route](project/feedback.md).

## Release history and evidence

The [release archive](releases/index.md) leads with the current release and keeps qualification, audit, and provenance evidence with the release it supports.
