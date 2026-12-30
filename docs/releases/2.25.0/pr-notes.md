# Review notes for 2.25.0

- Compare [2.25.0](../../reference/api/public-api-2.25.0.json) with
  [2.24.0](../../reference/api/public-api-2.24.0.json). The additions
  are `TFIRLowPassDesign`, its two fields and two `TDSPKit` methods.
- Check the [contract](../../../tasks/spec-2.25.md) for hertz conversion,
  odd length, coefficient ownership and delay. Compare the causal phase
  sign on asymmetric taps and the exact Nyquist boundary at subnormal rates.
- Inspect the [example](workflow-qualification.md) and the
  [comparison](../../guides/topics/comparison.md#choosing-for-a-sensor-workflow).
  Check both the 2.24.0 order-based call and the 2.25.0 tap-count example.
- Review the [qualification results](qualification.md) and
  [remaining release steps](../../../tasks/todo-2.25.md) before tagging. Verify the final commit independently of the candidate.
