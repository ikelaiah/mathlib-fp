# mathlib-fp 2.25.0 — FIR design and response in hertz

Choose the delay of a low-pass FIR filter and check how it affects a
recording before processing the first block. In `EngineeringLib.DSP`,
`TDSPKit.DesignFIRLowPassHz` accepts the sample rate and cutoff in hertz
and an exact odd tap count from 3 through 16,385. The result includes
the coefficients and delay in samples.

Use `TDSPKit.EvaluateFIRResponse` to inspect complex gain at selected
frequencies. It also works with existing real FIR coefficients, including
even-length and asymmetric filters. The measurements describe sampled
points. They do not establish an attenuation bound across a whole band.

[Example 61](../../../examples/61_fir_response.pas) filters a 48 kHz
recording and checks the complete streaming tail against batch output.
For a cutoff of 4,800 Hz and a 32-sample delay, request 65 taps.
The equivalent `TSignalKit.DesignFIRLowPass` call takes 0.1 cycles per
sample and order 64. The [guide](../../guides/domains/engineering.md#fir-design-and-response-in-hertz)
corrects a previous description of 0.2 cycles per sample to 40% of Nyquist.

The [2.25.0 API](../../reference/api/reference-2.25.0.md) adds five
declarations and retains all 3,443 from 2.24.0. Existing low-level
designers, resampling and checkpoint formats are unchanged.

- [Choosing a Pascal library for sensor data](../../guides/topics/comparison.md#choosing-for-a-sensor-workflow)
- [Qualification](qualification.md) and [reference measurements](../../../benchmarks/fir-2.25.md)
