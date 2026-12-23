# Projecting a second batch of temperature readings

Build [example 56](../../../examples/56_truncated_pca.pas) from the
repository root with FPC 3.2.2. Create an empty output directory first.

```text
mkdir pca-example
fpc -B -O2 -FcUTF8 -Fusrc -FUpca-example -FEpca-example examples/56_truncated_pca.pas
```

Run `./pca-example/56_truncated_pca` on Linux or
`.\pca-example\56_truncated_pca.exe` on Windows. The final line must be
`truncated PCA: success`.

1. Fit two components on 96 observations of 12 synthetic sensors. The
   retained directions explain 99.705% of the training variance. The
   example checks the residual and reconciles discarded variance with
   squared relative reconstruction error.
2. Pass only the model to the second batch. Its 32 observations come
   from a cycle that is 2 °C warmer, sampled at different times.
   Recentring on this batch would remove the shift being measured.
3. Reconstruct in degrees Celsius by adding the training mean to the
   weighted component rows. Root mean square error falls from 3.1056 °C
   for the mean alone to 0.1291 °C using the two projected scores.

The [machine learning guide](../../guides/domains/machine-learning.md#truncated-pca)
explains feature ordering, scaling and error handling. This synthetic
experiment tests projection. It does not predict future temperatures.
