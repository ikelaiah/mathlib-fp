# Review Double worker reuse

- Review [team lifetime and dispatch](../../../src/AlgebraLib.DenseTeam.inc),
  including partial startup, borrowed contexts and the completion barrier.
- Check [integration tests](../../../tests/TestDoubleTeam.pas) and
  [fault injection](../../../tools/check_team_mutations.py).
- Compare the [measured batches](../../../benchmarks/worker-batches-2.34.md)
  with the fastest existing configuration for each case.
- Follow the [release checklist](../../../tasks/todo-2.34.md).
