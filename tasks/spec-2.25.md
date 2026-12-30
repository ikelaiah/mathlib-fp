# 2.25.0 FIR design and response contract

`EngineeringLib.DSP` exposes two allocating operations on Double arrays.

- `TDSPKit.DesignFIRLowPassHz(TapCount, SampleRateHz, CutoffHz, WindowType)`
  returns `TFIRLowPassDesign`. Its `Coefficients` are in causal lag order
  and `DelaySamples` is the integer group delay (TapCount − 1) / 2 away
  from response zeros. Require 3 through 16,385 odd taps, matching the
  upper bound of the existing resampler recipe. Default to Hamming.
  Accept rectangular, Hann and Blackman as well. Use the existing
  `TSignalKit.DesignFIRLowPass` with order TapCount − 1 and cutoff in
  cycles per sample. Require a representable normalized cutoff in
  [1e−300, 0.5) so the kernel can normalize DC. O(M) time and space.
- `TDSPKit.EvaluateFIRResponse(Coefficients, SampleRateHz, FrequenciesHz)`
  returns a new `TComplexArray` of linear gains at the requested points.
  For zero-based lag k, sum h[k] exp(−2πi k f / Fs). Accept any nonempty
  finite real taps including even lengths and asymmetric filters. Require
  a nonempty grid of finite values in [0, Fs/2]. Keep order and duplicates.
  DC and Nyquist are real. Use Horner evaluation, O(MK) time for M taps
  and K points, O(K) output and constant auxiliary storage.
- Both require a positive finite rate. Invalid geometry, nonfinite input,
  unrepresentable normalized geometry, size overflow and numerical overflow
  raise `EDSPError`. Validate before allocating the result. Inputs are
  read-only. Each call owns its output. Record assignment shares dynamic
  arrays under normal Pascal rules. `TStreamingFIR.Create` copies the taps.
- Use analytical small filters and independent direct sums as references
  for the [window method](https://www.dspguide.com/ch16.htm) and
  [frequency response](https://www.dspguide.com/ch9.htm). The reference
  code uses mathematical formulas and is MIT-licensed with this repository.
  Require absolute error ≤ 1e−11 per real and imaginary component on bounded
  fixtures, DC and symmetry within 1e−12, and causal streaming agreement
  within 1e−12 including an explicit M−1 zero-input tail.
- No automatic order selection, equiripple optimization, continuous-band
  guarantee or modification to SOS, resampling or checkpoint formats.
