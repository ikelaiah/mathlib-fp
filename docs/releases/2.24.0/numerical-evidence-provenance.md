# Numerical evidence for 2.24.0

The [catalogue](numerical-evidence.json) carries forward the 2.23.0
algorithm budgets. The new checkpoint tests compare resumed processing
with uninterrupted filtering and rate conversion on the same inputs.

Run `python3 benchmarks/checkpoints/run.py` from the source root.
The [independent fixture generator](../../../benchmarks/checkpoints/fixtures.py)
encodes canonical bytes and malformed objects. The
[Pascal tests](../../../tests/TestDSPCheckpoints.pas) cover history
ownership, continuation and bounded reads. The
[mutation checks](../../../tools/check_checkpoint_mutations.py) run two
passing controls and require detection of all 11 targeted faults.

The [integrated tests](../../../benchmarks/checkpoints-2.24.md#phase-3-engineering-evidence)
covered 360 small splits, 649 rejected inputs and 12 bitwise replay
controls per profile. Across six directed platform pairs the 72 bounded
exchange cases had maximum `abs(actual-reference) / max(1, abs(reference))`
of 1.234e-15 against a 1e-11 limit. This tolerance applies only to the
tested fixtures. Exact replay requires the same build and floating-point
profile. See [ADR 0005](../../decisions/0005-streaming-dsp-checkpoints.md)
for filter revision and compatibility requirements.
