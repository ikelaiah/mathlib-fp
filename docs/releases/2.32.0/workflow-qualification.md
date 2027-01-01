# A three-sensor recording

[Example 67](../../../examples/67_strided_channels.pas) selects channel
one from three frames. Its values are 3, 4 and 0. The expected mean is
7/3 and its Euclidean norm is 5. After releasing the original variable,
the view still supplies the samples to `ScaleInto`. The output is 1.5,
2.0 and 0.0 volts for a gain of 0.5.

The [storage study](../../../benchmarks/channel-2.32.md) measures sums on
larger recordings. It includes the cost of selecting the channel on both
paths. [Selection tests](../../../tests/TestVectorViews.pas) cover reversed
slices, shared backing storage, independent copies and nonfinite values
outside the selected lane.
