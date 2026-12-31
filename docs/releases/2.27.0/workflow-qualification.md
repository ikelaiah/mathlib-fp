# Qualifying trial centering

Build and run [Example 63](../../../examples/63_center_trials.pas) from
each clean archive. The calibrated readings have shape [2, 2, 3] in
trial, sample and channel order. Keeping axis 1 produces [2, 1, 3].
Channel zero has trial means 5 and 17. The second trial starts at 14,
so the centered value must be −3.

Verify the [output contract](../../../examples/output-contracts.json).

```text
Trial 1, channel 0 mean = 17.0
Centered first reading = -3.0
Population standard deviation = 3.0
Peak sample index = 1
Trial centering: success
```

The [regression test](../../../tests/TestArrayReductions.pas) also
drops axis 1. The resulting shape [2, 3] still broadcasts because the
trial and sample counts happen to match. It subtracts 5 from 14,
giving 9. Check the retained-axis fault in `array-reduction-mutations`.
