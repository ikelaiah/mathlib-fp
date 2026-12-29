# Reconstructing a cart trajectory

From the repository root, compile [Example 58](../../../examples/58_historical_trajectory.pas)
with FPC 3.2.2 in a fresh output directory.

```text
mkdir trajectory
fpc -B -O2 -FcUTF8 -Fusrc -FUtrajectory -FEtrajectory examples/58_historical_trajectory.pas
```

Run `./trajectory/58_historical_trajectory` on Linux or
`.\trajectory\58_historical_trajectory.exe` on Windows.

1. Check the empty query and a single observation at one second. The
   single smoothed estimate must equal the filtered estimate.
2. Forecast three rows from that first measurement. Call `SmoothMasked`
   before `ProcessMasked` so both start from the same filter state.
   For three rows and two state components, the five stored mean and
   covariance pairs require 240 bytes of numeric history.
3. Check the two missing rows and the return of the sensor against the
   [output contract](../../../examples/output-contracts.json).

| Time (s) | Forecast (m) | Filtered (m) | Smoothed (m) | Filtered SD (m) | Smoothed SD (m) |
| --- | --- | --- | --- | --- | --- |
| 2 | 2.2000 | 2.2000 | 2.6548 | 0.7550 | 0.3746 |
| 3 | 3.2625 | 3.2625 | 4.0221 | 1.1713 | 0.4165 |
| 4 | 4.3250 | 5.3976 | 5.3976 | 0.4777 | 0.4777 |

The terminal moments must match. Require exit code zero and the last line
`historical trajectory: success`. Repeat [Example 57](../2.21.0/workflow-qualification.md)
to check that the online filtering workflow still handles partial outages.
