# Qualification for 2.34.0

The [hosted whole-batch measurements](https://github.com/ikelaiah/mathlib-fp/actions/runs/53239129431)
exercise the public API on Linux x86-64 and Win64. The [study](../../../benchmarks/worker-batches-2.34.md)
includes setup, shutdown and all baseline choices. The
[team fault checks](../../../tools/check_team_mutations.py) test lost
rows, stale rounding, failure order, cancelled publication and stale
busy state. A separate injected startup failure checks cleanup.

See [numerical evidence](numerical-evidence-provenance.md), the
[gain workflow](workflow-qualification.md) and the
[release checklist](../../../tasks/todo-2.34.md) for the remaining checks.
