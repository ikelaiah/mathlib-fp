# Reorder a recording for a matrix consumer

Build and run [Example 64](../../../examples/64_reorder_trials.pas) with
the [example instructions](../../../examples/README.md). The recorder has
three channels, two samples and two trials. Offsets [10,20,30] and gains
[2,1,0.5] broadcast as [3,1,1]. Reordering by [2,1,0] gives [2,2,3].
The second trial should contain these rows.

| Sample | Channel 0 | Channel 1 | Channel 2 |
| --- | ---: | ---: | ---: |
| 0 | 14 | 8 | 4.5 |
| 1 | 20 | 11 | 6 |

The sample mean for channel 0 is 17. Subtracting it from 14 gives −3.
The [output contract](../../../examples/output-contracts.json) also
checks the incorrect mean from reshaping without moving data.

```text
Trial 1, channel 0 samples = 14.0, 20.0
Reordered mean = 17.00
Reshape alone = 4.75
Centered first reading = -3.0
Axis permutation: success
```

The [tests](../../../tests/TestAxisPermutation.pas) check the mapping
against input coordinates. The [independent probe](numerical-evidence-provenance.md)
covers asymmetric cyclic orders where reversing the mapping changes the result.
