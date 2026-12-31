# Qualifying array calibration

Build [Example 62](../../../examples/62_array_calibration.pas) from
each clean source archive. For each trial and sample, subtract
[10, 20, 30] from the channel values and multiply by [2, 1, 0.5].
The first sample [11, 22, 33] becomes [2, 2, 1.5].

Selecting trial 1 gives shape [1, 2, 3]. Reshape it to [2, 3] before
converting to a dense matrix. Verify the [output contract](../../../examples/output-contracts.json).

| Measurement | Expected value |
| --- | ---: |
| Calibrated values across both trials | 12 |
| Trial 1, sample 0, channel 0 | 14.0 |
| Trial 1, sample 1, channel 2 | 6.0 |

Require the final line `Array calibration: success`. The
[shape sweep](../../../benchmarks/arrays-2.26.md) also covers scalars,
empty axes, incompatible shapes and expansion on both operands.
