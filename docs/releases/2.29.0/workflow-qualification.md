# Compare variation within and across trials

Build [Example 65](../../../examples/65_channel_statistics.pas) using
the [example instructions](../../../examples/README.md). The values
are the calibrated readings from [Example 64](../../../examples/64_reorder_trials.pas)
in [trial, channel, sample] order. Reducing [0,2] gives four observations
per channel.

| Channel | Trial 0 | Trial 1 | Mean | Population variance | Sample variance |
| ---: | --- | --- | ---: | ---: | ---: |
| 0 | 2, 8 | 14, 20 | 11 | 45 | 60 |
| 1 | 2, 5 | 8, 11 | 6.5 | 11.25 | 15 |
| 2 | 1.5, 3 | 4.5, 6 | 3.75 | 2.8125 | 3.75 |

For channel 0 the trial means are 5 and 17. Their population
variance is 36. The average within-trial variance is 9. For these
equal group sizes, adding both contributions gives 45. The
[output contract](../../../examples/output-contracts.json) checks
the following lines.

```text
Channel 0 mean = 11.0
Mean within-trial variance = 9.0
Overall population variance = 45.0
Overall sample variance = 60.0
Centered trial starts = -9.0, 3.0
Channel statistics: success
```

The [tests](../../../tests/TestMultiAxis.pas) also check all 12
centered readings, retained axes, both divisors and reversed lists.
See the [reference calculations](numerical-evidence-provenance.md).
