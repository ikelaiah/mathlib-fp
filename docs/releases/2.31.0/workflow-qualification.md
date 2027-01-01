# Calibrating a channel and reporting log power

[Example 66](../../../examples/66_vector_transforms.pas) reports 9 W and
3 V RMS for channel 2 with unit resistance. A zero in the next batch
invalidates the logarithm. The caller catches `EVectorError` and can
still read the previous report.

The [timed workflow](../../../tasks/spec-2.31.md#phase-2-results) compares
the 2.30 validation loops with the integrated `AxpyInto`. Both versions
then call the same `LnInto` with prepared buffers. At 1,048,576 elements,
calibration alone ran 3.34× as fast on Linux x86-64 and 3.93× on Win64.
Including the logarithm reduced these ratios to 1.34× and 1.25×.
Prepared calls allocated no memory on the measured inputs.

Each result is the median of three process ratios. Each process alternated
six batches per method. See the [raw measurements](../../../benchmarks/vector-integrated-2.31.csv)
and [subnormal placement checks](../../../tasks/spec-2.31.md#engineering-evidence).
An early subnormal sends most of the input through the original validation
path. Applications with many such readings should measure their own data.
Win32 retains separate scans. The [library comparison](../../guides/topics/comparison.md)
identifies the open questions for a licensed MtxVec installation.
