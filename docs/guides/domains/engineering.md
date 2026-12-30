# EngineeringLib

Engineering mathematics domain covering fluid dynamics, thermodynamics,
signal processing, and comprehensive unit conversion for Free Pascal.

Depends on: **MathBase**

## Learning routes

### Beginner route

Copy and run the [double-real engineering quick start](#quick-start). It checks
a Reynolds number, Carnot efficiency, and typed length conversion, including
the output `1 m = 3.2808 ft`. These scalar calls allocate no numerical
workspace.

### Common tasks and algorithm choice

| Task | Start with | Contract or failure guidance |
| --- | --- | --- |
| Apply a dense calibration matrix to a batch of sensor readings | `AlgebraLib.DenseKernels.MultiplyAutoInto` | [Double precision and optional SSE2](portable-performance.md#opt-in-sse2-double-multiplication) |
| Fluid/pipe calculation | `TFluidDynamicsKit` | [Fluid methods](#engineeringlibfluiddynamics-tfluiddynamicskit) |
| Heat/thermodynamic calculation | `TThermodynamicsKit` | [Thermodynamic methods](#engineeringlibthermodynamics-tthermodynamicskit) |
| FFT convolution or filtering | `TDSPKit` | [DSP selection](applied-numerics.md#choose-a-transform-or-convolution) |
| Compress a real signal (2.18.0) | `TDCTPlan` or `TWaveletPlan` | [Choose a basis and depth](applied-numerics.md#cosine-and-wavelet-transforms) |
| Legacy power-of-two spectrum | `TSignalKit` | [Signal methods](#engineeringlibsignal-tsignalkit) |
| Physical unit conversion | `TUnitConversionKit` | [Conversion contract](#engineeringlibunitconversion-tunitconversionkit) |

### Advanced route

Run [example 19](../../../examples/19_applied_data_pipeline.pas) for spectral and
streaming DSP or [example 21](../../../examples/21_release_1_8_workflows.pas) for
block convolution and filters. Array results allocate by default; stateful
filters retain bounded state. Complex spectra and reusable state are explicit
steps beyond the same double-real signal arrays.

For a linear calibration before signal processing, store one reading per
row and one input channel per column. Multiply by a matrix with one row
per input channel and one column per calibrated output. For example,
1,024 readings of 16 channels and eight outputs need a 1,024 × 8
destination. This shape reaches the automatic blocked threshold exactly.
Reuse the destination for each batch. Check the first batch against
`MultiplyInto` before comparing timings with the SSE2 build.

## Units

| Unit | File | Class |
|------|------|-------|
| `EngineeringLib.Common` | [EngineeringLib.Common.pas](../../../src/EngineeringLib.Common.pas) | Shared typed exception hierarchy |
| `EngineeringLib.FluidDynamics` | [EngineeringLib.FluidDynamics.pas](../../../src/EngineeringLib.FluidDynamics.pas) | `TFluidDynamicsKit` — core implementation |
| `EngineeringLib.Thermodynamics` | [EngineeringLib.Thermodynamics.pas](../../../src/EngineeringLib.Thermodynamics.pas) | `TThermodynamicsKit` |
| `EngineeringLib.Signal` | [EngineeringLib.Signal.pas](../../../src/EngineeringLib.Signal.pas) | `TSignalKit` |
| `EngineeringLib.DSP` | [EngineeringLib.DSP.pas](../../../src/EngineeringLib.DSP.pas) | `TDSPKit`, `TOverlapAddConvolver`, `TOverlapSaveConvolver`, `TStreamingFIR`, `TStreamingBiquad` |
| `EngineeringLib.UnitConversion` | [EngineeringLib.UnitConversion.pas](../../../src/EngineeringLib.UnitConversion.pas) | `TUnitConversionKit` |
| `EngineeringLib.Velocity` | [EngineeringLib.Velocity.pas](../../../src/EngineeringLib.Velocity.pas) | Alias → `TVelocityKit = TFluidDynamicsKit` |
| `EngineeringLib.Pressure` | [EngineeringLib.Pressure.pas](../../../src/EngineeringLib.Pressure.pas) | Alias → `TPressureKit = TFluidDynamicsKit` |

---

## Applied DSP in 1.8

`EngineeringLib.DSP` adds arbitrary-length, batched, and 2-D FFTs, explicit
normalisation, direct/FFT and overlap-add/save convolution, rational
resampling, spectral estimation, analytic/cross spectra, an orthonormal Haar
transform, and bounded-state FIR/biquad processing.
Selection, accuracy, ownership, and state-size contracts are in the
[applied numerics guide](applied-numerics.md).

| Workflow | Stable entry point | State/output convention |
| --- | --- | --- |
| Independent same-or-mixed length FFT jobs | `TDSPKit.TransformBatch` | One owned spectrum per input; no shared transform state |
| Finite block convolution | `TOverlapAddConvolver.ProcessBlock` then `Flush` | Block outputs followed by exactly the pending tail |
| Continuous block convolution | `TOverlapSaveConvolver.ProcessBlock` | Output length equals input block length; history is taps minus one |
| Dyadic Haar analysis/synthesis | `TDSPKit.HaarTransform(Input, Inverse)` | Orthonormal scaling; power-of-two length |
| Ordinary causal FIR | `TStreamingFIR.ProcessBlock` | Coefficient snapshot plus taps-minus-one history |

All stateful processors validate an entire block before committing state.
Independent record instances are reentrant; concurrent mutation of one record
requires caller synchronization. The portable serial direct and FFT paths are
the stable oracle. Equiripple and Chebyshev/elliptic/Bessel design, wavelet
packets, and parallel/SIMD dispatch remain outside 1.8.

For the 2.23.0 API, see
[filtered sample-rate conversion](#filtered-sample-rate-conversion).

## Signal compression in 2.18.0

Use `EngineeringLib.DSP` and the existing `TDoubleArray` type. A cosine
coefficient describes a basis function spanning the whole block. A wavelet
detail describes a change at a particular position and scale. To choose a
transform, compare the reconstruction error at the same coefficient count
on representative data.

[Example 55](../../../examples/55_wavelet_dct_compression.pas) keeps the 64
largest magnitudes across all 1,024 coefficients, including approximations.
Ties go to the lower index. The example zeroes the rest, reconstructs the
signal and reports `||x - reconstructed||₂ / ||x||₂`.

| Signal | Haar, full depth | Db2, 6 levels | Db4, 6 levels | Db8, 6 levels | Orthonormal DCT-II |
| --- | ---: | ---: | ---: | ---: | ---: |
| Doppler | 0.169359 | 0.079496 | 0.045040 | 0.038844 | 0.186188 |
| HeaviSine | 0.048720 | 0.006784 | 0.001905 | 0.004492 | 0.029829 |

Db8 gives the smallest error on Doppler, where the DCT loses more detail
than Haar. Db4 gives the smallest error on HeaviSine. These errors measure
the effect of discarding coefficients. A file format would also need to
store positions and values, so the fraction retained alone cannot predict
compressed file size.

For unedited round trips, coefficient offsets and the periodic boundary
convention, see [cosine and wavelet transforms](applied-numerics.md#cosine-and-wavelet-transforms).
The published 2.17 `TDSPKit.HaarTransform` remains available unchanged.

## Exception Hierarchy

```pascal
EEngineeringError
├── EFluidDynamicsError
├── EThermodynamicsError
├── ESignalError
└── EUnitConversionError
```

The focused alias units also export `EVelocityError = EFluidDynamicsError` and
`EPressureError = EFluidDynamicsError`, so existing applications importing only
one focused unit keep the identical exception type. New code should use
`EFluidDynamicsError` with the common `TFluidDynamicsKit` path. The focused
aliases remain supported and receive no 1.9.3 deprecation warning.

Catch a specific subtype when recovering from one engineering domain, or
`EEngineeringError` when a caller handles all EngineeringLib validation
errors uniformly. `Try...` unit-name APIs continue to return `False` for
unknown input; non-`Try` APIs raise `EUnitConversionError`.

---

## EngineeringLib.FluidDynamics — `TFluidDynamicsKit`

### FluidDynamics Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `GravityAcceleration` | 9.80665 m/s² | Standard gravity |
| `WaterDensity` | 997.0 kg/m³ | Water at 25 °C |
| `AirDensity` | 1.225 kg/m³ | Air at standard conditions |
| `DynamicViscosityAir` | 1.81 × 10⁻⁵ Pa·s | Air at 25 °C |
| `KinematicViscosityAir` | 1.48 × 10⁻⁵ m²/s | Air at 25 °C |

### Bernoulli's Principle

Bernoulli equation for incompressible, inviscid flow: P₁ + ½ρv₁² + ρgh₁ = P₂ + ½ρv₂² + ρgh₂

```pascal
class function BernoulliPressure(Density, Pressure1, Velocity1, Height1, Velocity2, Height2: Double): Double;
class function BernoulliVelocity(Density, Pressure1, Velocity1, Height1, Pressure2, Height2: Double): Double;
class function BernoulliHeight(Density, Pressure1, Velocity1, Height1, Pressure2, Velocity2: Double): Double;
```

### Flow Rate

```pascal
class function CalculateVolumeFlowRate(Area, Velocity: Double): Double;              // Q = A·v
class function MassFlowRate(Density, Area, Velocity: Double): Double; overload;     // ṁ = ρ·A·v
class function MassFlowRate(Density, VolumeFlowRate: Double): Double; overload;     // ṁ = ρ·Q
```

### Reynolds Number

```pascal
class function ReynoldsNumber(Density, Velocity, CharacteristicLength, DynamicViscosity: Double): Double;
class function ReynoldsNumberKinematic(Velocity, CharacteristicLength, KinematicViscosity: Double): Double;
```

### Pipe Flow

| Method | Description |
|--------|-------------|
| `FrictionHeadLoss(f, L, D, v)` | Darcy-Weisbach: hf = f·(L/D)·(v²/2g) |
| `HazenWilliamsHeadLoss(L, D, Q, CHW)` | Hazen-Williams formula for water pipes |
| `LaminarFrictionFactor(Re)` | f = 64/Re (laminar flow) |
| `TurbulentFrictionFactor(Re, ε/D [, Tol, MaxIter])` | Colebrook-White equation; `Re >= 4000`, `Tol > 0`, `MaxIter > 0` |
| `BlasiusFrictionFactor(Re)` | f = 0.316/Re^0.25 (smooth pipes, 4000 ≤ Re ≤ 10⁵) |

### Dimensionless Numbers

| Method | Formula | Significance |
|--------|---------|-------------|
| `FroudeNumber(v, L)` | Fr = v/√(g·L) | Inertial vs gravitational forces |
| `WeberNumber(ρ, v, L, σ)` | We = ρv²L/σ | Inertial vs surface tension |
| `EulerNumber(ΔP, ρ, v)` | Eu = ΔP/(ρv²) | Pressure vs inertial forces |
| `MachNumber(v, c)` | Ma = v/c | Flow vs speed of sound |
| `StrouhalNumber(f, L, v)` | St = fL/v | Oscillating flow |
| `PrandtlNumber(μ, cp, k)` | Pr = μcp/k | Momentum vs thermal diffusivity |
| `NusseltNumber(h, L, k)` | Nu = hL/k | Convective vs conductive heat transfer |

### Aerodynamics

```pascal
class function LiftForce(CL, Density, Velocity, ReferenceArea: Double): Double;
class function DragForce(CD, Density, Velocity, ReferenceArea: Double): Double;
class function DynamicPressure(Density, Velocity: Double): Double;          // q = ½ρv²
class function StagnationPressure(StaticPressure, DynamicPressure: Double): Double;
class function PressureCoefficient(P, P_inf, Rho_inf, V_inf: Double): Double;
```

### Compressible Flow

```pascal
class function SpeedOfSound(SpecificHeatRatio, GasConstant, Temperature: Double): Double; // c = √(γRT)
class function StagnationTemperatureRatio(MachNumber, SpecificHeatRatio: Double): Double;
class function StagnationPressureRatio(MachNumber, SpecificHeatRatio: Double): Double;
class function IsentropicAreaRatio(MachNumber, SpecificHeatRatio: Double): Double;
```

### Pumps and Turbines

```pascal
class function PumpPower(Density, FlowRate, Head, Efficiency: Double): Double;    // P = ρgQH/η
class function PumpHead(PressureDiff, Density, InletVelocity,
  OutletVelocity, HeightDiff: Double): Double;
class function PumpSpecificSpeed(RPM, FlowRate, Head: Double): Double;             // Ns = N√Q/H^(3/4)
class function TurbinePower(Efficiency, Density, FlowRate, Head: Double): Double;  // P = η·ρgQH
```

`PumpHead` uses the Bernoulli energy-head relation
`ΔP/(ρg) + (v₂²-v₁²)/(2g) + Δz`. `PressureDiff` and `HeightDiff` are signed
outlet-minus-inlet differences. Pump/turbine flow rate and head must be
non-negative, density must be positive, and efficiency must be in `(0, 1]`.

### Open Channel Flow

```pascal
class function ChezyVelocity(C, R, S: Double): Double;         // v = C·√(R·S)
class function ManningVelocity(n, R, S: Double): Double;        // v = (1/n)·R^(2/3)·S^(1/2)
class function CriticalDepthRectangular(UnitDischarge: Double): Double;  // yc = (q²/g)^(1/3)
class function OpenChannelFroudeNumber(Velocity, Depth: Double): Double;
```

### Fluid Properties

```pascal
class function DensityWater: Double;           // ≈ 997 kg/m³ at 25 °C
class function DynamicViscosityWater: Double;  // Pa·s at 25 °C
class function KinematicViscosityWater: Double; // m²/s at 25 °C
```

---

## EngineeringLib.Thermodynamics — `TThermodynamicsKit`

### Thermodynamics Constants

| Constant | Value |
|----------|-------|
| `BoltzmannConstant` | 1.380649 × 10⁻²³ J/K |
| `StefanBoltzmannConstant` | 5.670374419 × 10⁻⁸ W/(m²·K⁴) |
| `IdealGasConstant` | 8.314462618 J/(mol·K) |
| `AvogadroConstant` | 6.02214076 × 10²³ mol⁻¹ |
| `StandardAtmosphere` | 101325 Pa |
| `StandardTempK` | 273.15 K (= 0 °C) |

### Heat Transfer

| Method | Formula | Description |
|--------|---------|-------------|
| `HeatConductionRate(k, A, ΔT, d)` | Q = k·A·ΔT/d | Fourier's law (conduction) |
| `HeatConvectionRate(h, A, ΔT)` | Q = h·A·ΔT | Newton's law of cooling |
| `HeatRadiationRate(ε, A, T_s, T_sur)` | Q = ε·σ·A·(T_s⁴ − T_sur⁴) | Stefan-Boltzmann radiation; temperatures in K |
| `HeatEnergyChange(m, c, ΔT)` | Q = m·c·ΔT | Sensible heat |

### Entropy

```pascal
class function EntropyChangeReversible(HeatTransfer, AbsoluteTempK: Double): Double;     // ΔS = Q/T
class function EntropyChangeHeating(Mass, Cp, T_initial, T_final: Double): Double;       // ΔS = m·c·ln(T2/T1)
class function EntropyChangeIsothermalExpansion(Moles, V_initial, V_final: Double): Double; // ΔS = nR·ln(V2/V1)
```

### Ideal Gas Law (PV = nRT)

```pascal
class function IdealGasPressure(Moles, Volume, AbsoluteTempK: Double): Double;
class function IdealGasVolume(Moles, Pressure, AbsoluteTempK: Double): Double;
class function IdealGasTemperature(Pressure, Volume, Moles: Double): Double;
class function IdealGasMoles(Pressure, Volume, AbsoluteTempK: Double): Double;
```

### Phase Transitions

```pascal
class function HeatOfFusion(Mass, LatentHeatOfFusion: Double): Double;         // Q = m·Lf
class function HeatOfVaporization(Mass, LatentHeatOfVaporization: Double): Double; // Q = m·Lv
```

### Efficiency

```pascal
class function CarnotEfficiency(HotTempK, ColdTempK: Double): Double;          // η = 1 − T_c/T_h
class function ThermalEfficiency(WorkOutput, HeatInput: Double): Double;        // η = W/Q_in
class function CoefficientOfPerformanceRefrigeration(Q_cold, WorkInput: Double): Double;
class function CoefficientOfPerformanceHeatPump(Q_hot, WorkInput: Double): Double;
```

### Thermodynamic Cycles

| Method | Description |
|--------|-------------|
| `OttoCycleEfficiency(r, γ)` | η = 1 − 1/r^(γ−1); spark-ignition |
| `DieselCycleEfficiency(r, α, γ)` | Diesel cycle; r = compression ratio, α = cutoff ratio |
| `BraytonCycleEfficiency(r, γ)` | η = 1 − 1/r^((γ−1)/γ); gas turbine |
| `RankineCycleEfficiency(W_turbine, W_pump, Q_in)` | Steam power cycle |

### Adiabatic Process

All pressures, volumes, and absolute temperatures supplied here must be
positive, and the specific-heat ratio `γ` must be greater than 1.

```pascal
class function AdiabaticPressure(P1, V1, V2, γ: Double): Double;        // P1·V1^γ = P2·V2^γ
class function AdiabaticVolume(P1, V1, P2, γ: Double): Double;
class function AdiabaticTemperature(T1, V1, V2, γ: Double): Double;     // T1·V1^(γ−1) = T2·V2^(γ−1)
class function AdiabaticTemperatureFromPressure(T1, P1, P2, γ: Double): Double;
```

### Compressible Flow (Isentropic)

```pascal
class function CriticalPressureRatio(SpecificHeatRatio: Double): Double;
class function MachNumberFromPressureRatio(PressureRatio, SpecificHeatRatio: Double): Double;
class function IsentropicTemperatureRatio(MachNumber, SpecificHeatRatio: Double): Double;
class function IsentropicPressureRatio(MachNumber, SpecificHeatRatio: Double): Double;
class function IsentropicDensityRatio(MachNumber, SpecificHeatRatio: Double): Double;
```

`CriticalPressureRatio`, `MachNumberFromPressureRatio`,
`IsentropicPressureRatio`, and `IsentropicDensityRatio` use static-to-stagnation
ratios (`p/p₀` or `ρ/ρ₀`), which lie in `(0, 1]`. By contrast,
`TFluidDynamicsKit.StagnationPressureRatio` returns `p₀/p`, which is at least 1.

### Psychrometrics

```pascal
class function RelativeHumidity(ActualVaporPressure, SaturatedVaporPressure: Double): Double;
class function SaturatedVaporPressure(TemperatureC: Double): Double;  // Pa; water, 1-100°C
class function HumidityRatio(VaporPressure, AtmosphericPressure: Double): Double; // 0 <= Pv < P
class function DewPointTemperature(TemperatureC, RelativeHumidityPercent: Double): Double;
class function MoistAirEnthalpy(TemperatureC, HumidityRatioValue: Double): Double;
```

### Unit Conversion Helpers

```pascal
class function CelsiusToKelvin(TempC: Double): Double;
class function KelvinToCelsius(TempK: Double): Double;
class function BarToPascal(Bar: Double): Double;
class function PascalToBar(Pascal: Double): Double;
```

`CelsiusToKelvin` rejects values below −273.15 °C, and `KelvinToCelsius`
rejects negative Kelvin values.

---

## EngineeringLib.Signal — `TSignalKit`

### Filtering

```pascal
class function MovingAverage(const InputSignal: TDoubleArray; WindowSize: Integer): TDoubleArray;
```

Sliding-window simple moving average. Elements before the first full window are filled with the first valid average.

### Window Functions

```pascal
type TWindowType = (wtRectangular, wtHamming, wtHann, wtBlackman);

class function GenerateWindow(WindowType: TWindowType; Size: Integer): TDoubleArray;
class function ApplyWindow(const InputSignal, Window: TDoubleArray): TDoubleArray;
```

| Window | First/last sample | Centre gain | Sidelobe attenuation |
|--------|-------------------|-------------|----------------------|
| Rectangular | 1.0 | 1.0 | ~13 dB |
| Hann | 0.0 | 1.0 | ~31 dB |
| Hamming | 0.08 | 1.0 | ~41 dB |
| Blackman | 0.0 | 1.0 | ~57 dB |

### FFT / Spectral Analysis

Cooley-Tukey radix-2 DIT FFT. The in-place `FFT` input length must be a power
of 2, and its real and imaginary arrays must have equal lengths.

```pascal
{ In-place FFT/IFFT — modifies RealPart and ImagPart in place }
class procedure FFT(var RealPart, ImagPart: TDoubleArray; Inverse: Boolean = False);

{ Equivalent in-place operation on MathBase.Complex.TComplexArray. }
class procedure FFT(var Data: TComplexArray; Inverse: Boolean = False);

{ Convenience wrapper: real input → complete N-bin complex spectrum.
  Zero-pads to the next power of 2; never truncates. }
class procedure CalculateFFT(const InputSignal: TDoubleArray;
  out OutRealPart, OutImagPart: TDoubleArray);

class procedure CalculateFFT(const InputSignal: TDoubleArray;
  out OutputSpectrum: TComplexArray);

{ Inverse FFT: equal-length complete spectrum → real-valued signal }
class procedure CalculateIFFT(const InRealPart, InImagPart: TDoubleArray;
  out OutputSignal: TDoubleArray);

class procedure CalculateIFFT(const InputSpectrum: TComplexArray;
  out OutputSignal: TDoubleArray);

{ Complete N-bin magnitude and phase spectra }
class procedure CalculateFFTMagnitudePhase(const InputSignal: TDoubleArray;
  out Magnitude, Phase: TDoubleArray);
```

`CalculateFFT(nil, ...)` returns two empty arrays. Passing two empty arrays to
`CalculateIFFT` returns an empty array. Mismatched real/imaginary input lengths
raise `ESignalError`. For a real input signal, callers wanting a one-sided view
can consume bins `0..N div 2` from the complete returned spectrum.

`TComplexArray` is the FFT implementation's native representation. The
split-array overloads remain source-compatible adapters. Both forms preserve
the same length, zero-padding, and inverse-scaling rules while making complex
signal code easier to compose with `MathBase.Complex` and `AlgebraLib.Vectors`.

**Key properties verified by the test suite:**

- Impulse at index 0 → flat magnitude spectrum (all 1s)
- Parseval's theorem: `Σ|x[n]|² = (1/N) Σ|X[k]|²`
- Linearity: `FFT(a·x + b·y) = a·FFT(x) + b·FFT(y)`
- Round-trip: `IFFT(FFT(x)) = x` to floating-point precision

### FIR Filter Design (windowed-sinc)

The `TSignalKit` designers below take **cycles per sample**, 0 < fc < 0.5, where 0.5 = Nyquist frequency.
All designs produce **symmetric (linear-phase)** coefficients. `Order` must be
at least 2. An odd order is incremented to the next even value, so the returned
coefficient count is `adjusted order + 1`.

```pascal
{ Low-pass: passes frequencies below CutoffFreq }
class function DesignFIRLowPass(CutoffFreq: Double; Order: Integer;
  WindowType: TWindowType = wtHamming): TDoubleArray;

{ High-pass: passes frequencies above CutoffFreq }
class function DesignFIRHighPass(CutoffFreq: Double; Order: Integer;
  WindowType: TWindowType = wtHamming): TDoubleArray;

{ Band-pass: passes frequencies between LowCutoff and HighCutoff }
class function DesignFIRBandPass(LowCutoff, HighCutoff: Double; Order: Integer;
  WindowType: TWindowType = wtHamming): TDoubleArray;

{ Band-stop (notch): blocks frequencies between LowCutoff and HighCutoff }
class function DesignFIRBandStop(LowCutoff, HighCutoff: Double; Order: Integer;
  WindowType: TWindowType = wtHamming): TDoubleArray;

{ Direct-form convolution. Output length = Length(Signal) + Length(Coeffs) - 1 }
class function ApplyFIRFilter(const Signal, Coeffs: TDoubleArray): TDoubleArray;
```

**Quick example — low-pass filter:**

```pascal
uses EngineeringLib.Signal;

var
  Coeffs, Filtered: TDoubleArray;
  Signal: TDoubleArray;
begin
  Signal := TDoubleArray.Create(1, 1, 1, 1, 1, 1, 1, 1, 1, 1);

  // Normalised cutoff 0.2 (40% of Nyquist), order 32, Hamming window
  Coeffs   := TSignalKit.DesignFIRLowPass(0.2, 32, wtHamming);
  Filtered := TSignalKit.ApplyFIRFilter(Signal, Coeffs);
end.
```

### FIR design and response in hertz

**2.25.0 development.** A 48 kHz sensor has a Nyquist frequency of
24 kHz. For a cutoff at 20% of Nyquist, pass `4800` Hz to
`DesignFIRLowPassHz`. For the [older designer](#fir-filter-design-windowed-sinc)
pass `4800 / 48000 = 0.1` cycles per sample and an order of 64 for
65 taps. Passing 0.2 would move the cutoff to 9,600 Hz.

`EngineeringLib.DSP` provides these allocating methods on `TDSPKit`.

```pascal
class function DesignFIRLowPassHz(const TapCount: SizeInt;
  const SampleRateHz, CutoffHz: Double;
  const WindowType: TWindowType = wtHamming): TFIRLowPassDesign; static;
class function EvaluateFIRResponse(const Coefficients: TDoubleArray;
  const SampleRateHz: Double; const FrequenciesHz: TDoubleArray): TComplexArray; static;
```

1. Choose an **odd** tap count from 3 through 16,385. For a desired
   integer delay D, request 2D + 1 taps. The windowed-sinc design
   accepts `wtRectangular`, `wtHamming`, `wtHann` or `wtBlackman` from
   `EngineeringLib.Signal`. Require 1e−300 ≤ CutoffHz / SampleRateHz < 0.5.
   The result holds unit-DC `Coefficients` in causal lag order and
   `DelaySamples`. In the example, 32 samples correspond to 0.667 ms.
   Group delay is undefined at response zeros.
2. Pass any nonempty finite real FIR vector and a nonempty grid in
   [0, SampleRateHz/2]. Repeated and unsorted points are allowed.
   Element i is the complex sum of h[k] exp(−2πi k f / Fs) over
   zero-based lags at frequency f = FrequenciesHz[i]. Read `.Re`,
   `.Im` or `.Magnitude` from the result (`MathBase.Complex`).
   Evaluate asymmetric or even-length filters the same way.
3. Feed the coefficients to `TStreamingFIR.Create`. It takes a copy.
   Supply M−1 zeros **once** at the end of a finite stream to recover
   the tail returned by `TSignalKit.ApplyFIRFilter`. Keep the filter
   live across ordinary block boundaries.

Both calls require a finite positive sample rate and leave inputs
unchanged. Invalid arguments, size overflow and response arithmetic
overflow raise `EDSPError`. Each call returns fresh arrays. Assigning
a design record shares its coefficient array, so use `Copy` before
editing a duplicate. Design costs O(M) time and space. Response
evaluation takes O(MK) time for M taps and K probes with O(K) output.

[Example 61](../../../examples/61_fir_response.pas) measures linear gain
0.99989675 at 2,400 Hz and 0.00002029 at 9,600 Hz. Those readings
describe two points. The [100 Hz grid](../../../benchmarks/fir-2.25.md)
finds larger stopband values between them. Choose the order explicitly
and check the bands your application needs. The resampler continues
to use its own fixed filter.

### Signal Properties

```pascal
class function SignalPower(const InputSignal: TDoubleArray): Double;   // Mean of squared samples
class function SignalEnergy(const InputSignal: TDoubleArray): Double;  // Sum of squared samples
class function RootMeanSquare(const InputSignal: TDoubleArray): Double;
```

---

## EngineeringLib.UnitConversion — `TUnitConversionKit`

### Supported Quantity Types

```pascal
TUnitType = (utLength, utMass, utTime, utTemperature, utForce, utEnergy,
  utPower, utPressure, utVelocity, utArea, utVolume, utAngle, utDensity,
  utElectricalCurrent, utElectricalPotential, utFrequency);
```

### Conversion Methods

| Method | Enum Type |
|--------|-----------|
| `ConvertLength(Value, FromUnit, ToUnit)` | `TLengthUnit` |
| `ConvertMass(Value, FromUnit, ToUnit)` | `TMassUnit` |
| `ConvertTime(Value, FromUnit, ToUnit)` | `TTimeUnit` |
| `ConvertTemperature(Value, FromUnit, ToUnit)` | `TTemperatureUnit` |
| `ConvertForce(Value, FromUnit, ToUnit)` | `TForceUnit` |
| `ConvertEnergy(Value, FromUnit, ToUnit)` | `TEnergyUnit` |
| `ConvertPower(Value, FromUnit, ToUnit)` | `TPowerUnit` |
| `ConvertPressure(Value, FromUnit, ToUnit)` | `TPressureUnit` |
| `ConvertVelocity(Value, FromUnit, ToUnit)` | `TVelocityUnit` |
| `ConvertArea(Value, FromUnit, ToUnit)` | `TAreaUnit` |
| `ConvertVolume(Value, FromUnit, ToUnit)` | `TVolumeUnit` |
| `ConvertAngle(Value, FromUnit, ToUnit)` | `TAngleUnit` |
| `ConvertDensity(Value, FromUnit, ToUnit)` | `TDensityUnit` |
| `ConvertElectricalCurrent(Value, FromUnit, ToUnit)` | `TElectricalCurrentUnit` |
| `ConvertElectricalPotential(Value, FromUnit, ToUnit)` | `TElectricalPotentialUnit` |
| `ConvertFrequency(Value, FromUnit, ToUnit)` | `TFrequencyUnit` |

All enum-based conversions first convert through the category's base unit. A
negative value is preserved mathematically; the converter does not impose a
physical-domain policy. Temperature conversions are affine rather than simple
scale-factor conversions.

Time conversions use fixed-duration conventions: `tuMonth` is 2,628,000
seconds (365/12 days) and `tuYear` is 31,536,000 seconds (365 days). They are
duration conversions, not calendar arithmetic.

### Unit Enumerations

- `TLengthUnit`: `luMeter`, `luKilometer`, `luCentimeter`, `luMillimeter`, `luMicrometer`, `luNanometer`, `luMile`, `luYard`, `luFoot`, `luInch`, `luNauticalMile`, `luAngstrom`, `luLightYear`
- `TMassUnit`: `muKilogram`, `muGram`, `muMilligram`, `muMicrogram`, `muTonne`, `muPound`, `muOunce`, `muStone`, `muUSton`, `muImperialTon`
- `TTimeUnit`: `tuSecond`, `tuMinute`, `tuHour`, `tuDay`, `tuWeek`, `tuMonth`, `tuYear`, `tuMillisecond`, `tuMicrosecond`, `tuNanosecond`
- `TTemperatureUnit`: `tpKelvin`, `tpCelsius`, `tpFahrenheit`, `tpRankine`, `tpReaumur`
- `TForceUnit`: `fuNewton`, `fuKilonewton`, `fuPoundForce`, `fuDyne`, `fuKilogramForce`
- `TEnergyUnit`: `euJoule`, `euKilojoule`, `euCalorie`, `euKilocalorie`, `euWattHour`, `euKilowattHour`, `euElectronvolt`, `euBTU`, `euTherm`, `euFootPound`
- `TPowerUnit`: `puWatt`, `puKilowatt`, `puMegawatt`, `puHorsepower`, `puBTUPerHour`
- `TPressureUnit`: `prPascal`, `prKilopascal`, `prBar`, `prAtmosphere`, `prTorr`, `prPSI`
- `TVelocityUnit`: `vuMeterPerSecond`, `vuKilometerPerHour`, `vuMilePerHour`, `vuFootPerSecond`, `vuKnot`
- `TAreaUnit`: `auSquareMeter`, `auSquareKilometer`, `auHectare`, `auAre`, `auSquareMile`, `auAcre`, `auSquareYard`, `auSquareFoot`, `auSquareInch`
- `TVolumeUnit`: `voLiter`, `voCubicMeter`, `voMilliliter`, `voCubicCentimeter`, `voGallonUS`, `voGallonUK`, `voFluidOunceUS`, `voFluidOunceUK`, `voCubicFoot`, `voCubicInch`
- `TAngleUnit`: `anDegree`, `anRadian`, `anGradian`, `anMinuteOfArc`, `anSecondOfArc`, `anRevolution`
- `TDensityUnit`: `deKilogramPerCubicMeter`, `deGramPerCubicCentimeter`, `dePoundPerCubicFoot`, `dePoundPerCubicInch`
- `TElectricalCurrentUnit`: `ecAmpere`, `ecMilliampere`, `ecMicroampere`
- `TElectricalPotentialUnit`: `epVolt`, `epKilovolt`, `epMillivolt`, `epMicrovolt`
- `TFrequencyUnit`: `frHertz`, `frKilohertz`, `frMegahertz`, `frGigahertz`, `frCyclePerSecond`

### Unit Names and Formatting

Each category has a matching name function:

```pascal
GetLengthUnitName       GetMassUnitName          GetTimeUnitName
GetTemperatureUnitName  GetForceUnitName         GetEnergyUnitName
GetPowerUnitName        GetPressureUnitName      GetVelocityUnitName
GetAreaUnitName         GetVolumeUnitName        GetAngleUnitName
GetDensityUnitName      GetElectricalCurrentUnitName
GetElectricalPotentialUnitName                   GetFrequencyUnitName
```

They return canonical symbols such as `m`, `kg`, `°C`, `m/s`, `m²`, `L`, and
`Hz`. Formatting helpers are:

```pascal
class function FormatWithUnit(Value: Double; AUnitName: string;
  Decimals: Integer = 2): string;
class function FormatWithScientificNotation(Value: Double; AUnitName: string;
  SignificantDigits: Integer = 3): string;
class function RoundToSignificantDigits(Value: Double;
  SignificantDigits: Integer): Double;
```

`Decimals` must be non-negative and `SignificantDigits` must be between 1 and
15; otherwise `EUnitConversionError` is raised. Values must be finite.
Significant-digit ties use round-half-to-even consistently on 32- and 64-bit
targets. Formatting uses the process's current Free Pascal locale settings,
including its decimal separator.

### String-Based Conversion and Parsing

```pascal
class function TryConvertByUnitName(Value: Double;
  FromAUnitName, ToAUnitName: string; out ConvertedValue: Double): Boolean;
class function GetUnitTypeFromUnitName(AUnitName: string): TUnitType;
class function TryParseValueWithUnit(const ValueStr: string;
  out Value: Double; out AUnitName: string): Boolean;
class function TryParseAndConvert(const ValueStr, ToAUnitName: string;
  out ConvertedValue: Double): Boolean;
```

Unit-name matching is exact and case-sensitive: use the canonical strings
returned by the `Get*UnitName` functions. The `Try...` APIs return `False` for
unknown, malformed, or incompatible input. `GetUnitTypeFromUnitName` raises
`EUnitConversionError` for an unknown name. Numeric parsing follows the
process's current locale.

The 16 category-specific parsers are:

```pascal
TryGetLengthUnitFromName       TryGetMassUnitFromName
TryGetTimeUnitFromName         TryGetTemperatureUnitFromName
TryGetForceUnitFromName        TryGetEnergyUnitFromName
TryGetPowerUnitFromName        TryGetPressureUnitFromName
TryGetVelocityUnitFromName     TryGetAreaUnitFromName
TryGetVolumeUnitFromName       TryGetAngleUnitFromName
TryGetDensityUnitFromName      TryGetElectricalCurrentUnitFromName
TryGetElectricalPotentialUnitFromName
TryGetFrequencyUnitFromName
```

Each returns `True` and writes the corresponding enum value when the symbol is
known; otherwise it returns `False`.

### Compatibility, Enumeration, and Base Units

```pascal
class function AreUnitsCompatible(UnitType1, UnitType2: TUnitType): Boolean;
class function AreUnitNamesCompatible(AUnitName1, AUnitName2: string): Boolean;
class function GetAllUnitsOfType(UnitType: TUnitType): TStringArray;
class function GetAllUnitTypes: TStringArray;
class function GetBaseUnit(UnitType: TUnitType): string;
```

`GetAllUnitsOfType` returns canonical symbols. `GetAllUnitTypes` returns the
display names `Length`, `Mass`, and so on. Base units are `m`, `kg`, `s`, `K`,
`N`, `J`, `W`, `Pa`, `m/s`, `m²`, `m³`, `rad`, `kg/m³`, `A`, `V`, and `Hz`.

### Common Shortcuts

```pascal
class function MilesToKilometers(Miles: Double): Double;
class function KilometersToMiles(Kilometers: Double): Double;
class function PoundsToKilograms(Pounds: Double): Double;
class function KilogramsToPounds(Kilograms: Double): Double;
class function CelsiusToFahrenheit(Celsius: Double): Double;
class function FahrenheitToCelsius(Fahrenheit: Double): Double;
```

---

## Quick Start

```pascal
uses EngineeringLib.FluidDynamics, EngineeringLib.Thermodynamics, EngineeringLib.UnitConversion;

var
  Re, Efficiency, LengthInFeet: Double;
begin
  // Reynolds number for water flow in a pipe
  Re := TFluidDynamicsKit.ReynoldsNumber(997, 2.0, 0.05, 1.0e-3);
  Writeln('Re = ', Re:0:0);   // ≈ 99700 (turbulent)

  // Carnot efficiency between 500 K and 300 K
  Efficiency := TThermodynamicsKit.CarnotEfficiency(500, 300);
  Writeln('Carnot η = ', Efficiency:0:4);  // 0.4000

  // Convert 1 metre to feet
  LengthInFeet := TUnitConversionKit.ConvertLength(1.0, luMeter, luFoot);
  Writeln('1 m = ', LengthInFeet:0:4, ' ft');  // ≈ 3.2808
end.
```

Expected output:

```text
Re = 99700
Carnot η = 0.4000
1 m = 3.2808 ft
```

## Filtered sample-rate conversion

**New in 2.23.0.** Use `MathBase.SharedTypes` and
`EngineeringLib.DSP`. Choose the method by the time grid you need.

| Goal | Entry point | What happens at the edges |
| --- | --- | --- |
| Interpolate a specified number of points | `TDSPKit.ResampleLinear` | Maps the first and last input points to the endpoints for lengths above one |
| Interpolate a ratio-derived length | `TDSPKit.ResampleRational` | Uses the same endpoint rule with the output length rounded up. No anti-alias filtering |
| Convert a whole uniformly sampled signal | `TDSPKit.ResamplePolyphase` | Starts at rest and returns the complete causal FIR tail |
| Convert incoming blocks at a fixed ratio | `TPolyphaseResampler` | Keeps phase and history between blocks. Call `Flush` once at the end |

For example, converting 48 kHz to 32 kHz uses the ratio 2/3. A 20 kHz
component would otherwise appear at 12 kHz in the output. [Example 59](../../../examples/59_polyphase_resampling.pas)
measures a 12 kHz tone and the unwanted alias separately. With unit inputs
the amplitudes are about 1.00278 and 0.000983 respectively. The latter
measurement applies to that tone only. Check the
[transition response](../../../benchmarks/resampling-2.23.md#filter-and-timing)
against the bandwidth you need.

```pascal
uses
  MathBase.SharedTypes, EngineeringLib.DSP;

var
  Stream: TPolyphaseResampler;
  First, Second, Tail: TDoubleArray;
begin
  Stream := TPolyphaseResampler.Create(2, 3);
  Writeln('Delay in output samples = ', Stream.DelaySamples:0:1);
  Writeln('Total = ', Stream.OutputCount(5, True));
  First := Stream.ProcessBlock(TDoubleArray.Create(1, 2));
  Second := Stream.ProcessBlock(TDoubleArray.Create(3, 4, 5));
  Tail := Stream.Flush;
  Writeln(Length(First), ' + ', Length(Second), ' + ', Length(Tail));
end.
```

Expected output:

```text
Delay in output samples = 16.0
Total = 35
2 + 2 + 31
```

Concatenating these three arrays gives the same samples as calling
`TDSPKit.ResamplePolyphase` once on all five inputs. Real streams can
consume each output block as it arrives. Recreating the stream for each
block would restart the filter and round each block's length separately.

### API and timing

- `TDSPKit.ResamplePolyphase(const Input: TDoubleArray; const UpFactor, DownFactor: SizeInt): TDoubleArray`
  and `TPolyphaseResampler.Create(const UpFactor, DownFactor: SizeInt)`
  use positive factors reduced to P/Q. Both reduced factors must be at
  most 512. A 1/1 ratio copies the input with zero delay and no tail.
- `ProcessBlock(const Input: TDoubleArray): TDoubleArray` accepts finite,
  zero-based Double samples. An empty block leaves the stream alone.
  A nonempty block can produce no output when downsampling.
  Each result has its own storage. Record assignment copies the stream
  position. Advancing or resetting either copy leaves the other intact.
- `OutputCount(const InputCount: SizeInt; const IncludeTail: Boolean = False): SizeInt`
  predicts the next block's length without allocating the output or
  advancing the stream. Pass True to include the final tail. Use
  `OutputCount(0, True)` for the tail alone. The check guards arithmetic
  overflow. It cannot guarantee available memory.
- `Flush: TDoubleArray` emits the remaining samples and closes even an empty
  stream. Further flushes return empty. Call `Reset` to clear history and
  reuse the configured ratio before another block or count query.
- `DelaySamples: Double` returns the group delay in **output** periods,
  including fractional periods. Divide by the output rate for seconds.
  At 2/3 the delay is 16 samples, or 0.5 ms at 32 kHz. The output retains
  this delay. No automatic alignment or trimming occurs.
- Uninitialized use, invalid factors or counts, blocks or count queries
  after closure, nonfinite samples and numerical overflow raise
  `EDSPError`. A rejected call preserves the stream for retry.
  Synchronize access if sharing one mutable stream between threads.

For R = max(P, Q) above one, the filter has T = 32 R + 1 Hamming-windowed
sinc taps. Its cutoff is 7/(16 R) cycles per intermediate sample at P
times the input rate. The taps sum to P. Output index m corresponds to
intermediate tick mQ, starting at zero. Delay is (T − 1)/(2 Q) output
periods. For N positive input samples the stream has emitted ceil(NP/Q)
samples before flush. The final length is 1 + floor(((N − 1)P + T − 1)/Q).
Empty input produces empty output. For unity use T = 1.

The stream stores T coefficients and floor((T − 1)/P) previous inputs.
It evaluates only the applicable taps for each output and never builds a
zero-inserted signal. See the [design and storage analysis](../../../tasks/spec-2.23.md).

### Checkpoint a resampler

Available in 2.24.0. Use record assignment to branch a live
stream in memory. Use `ExportState: TPolyphaseResamplerState` to obtain
a detached snapshot for inspection or transport. Rebuild a separate
stream with `TPolyphaseResampler.FromState(const State: TPolyphaseResamplerState)`.
Both boundaries copy the history. No stream I/O dependency is required.

| State field | Meaning |
| --- | --- |
| `FilterRevision: Byte` | 1 selects the fixed recipe above |
| `UpFactor, DownFactor: SizeInt` | Positive reduced P and Q, each at most 512 |
| `Offset: SizeInt` | Ticks to the next scheduled output, equal to (−NP) mod Q after N inputs on an open stream |
| `History: TDoubleArray` | Last floor((T − 1)/P) inputs, oldest first, left-padded with zeros at startup |
| `Lifecycle: TResamplerLifecycle` | `rlFresh`, `rlStarted` or `rlClosed` |

An open unity stream exports as fresh. A nonunity stream that has
processed zeros is started and can still owe a tail. Fresh and closed
states carry zero offset and positive-zero history. Repeated flush on
a restored closed stream is empty. Reset it before processing again.
Invalid state or an uninitialized export raises `EDSPError`.

For a process restart use the [optional model adapters](interchange.md#streaming-dsp-checkpoints)
to save both the resampler and any upstream SOS filter. They capture
the state at the current block boundary without flushing.

## Unit Aliases

```pascal
// EngineeringLib.Velocity:
EVelocityError = EFluidDynamicsError;
TVelocityKit = TFluidDynamicsKit;

// EngineeringLib.Pressure:
EPressureError = EFluidDynamicsError;
TPressureKit = TFluidDynamicsKit;
```

These focused units intentionally contain aliases, not duplicate
implementations. The one obvious path for new pressure, velocity, and flow code
is `EngineeringLib.FluidDynamics.TFluidDynamicsKit`; `TVelocityKit` and
`TPressureKit` remain exact supported aliases. The 1.9.7 executable migration
and package-boundary rehearsal retained both facade aliases and both focused
error aliases without deprecation. Physical unit conversions remain in
`TUnitConversionKit.ConvertVelocity` and `ConvertPressure`.

## Common mistakes

- **Temperature is affine.** `ConvertTemperature` uses offset-based
  conversions; do not apply a plain scale factor.
- **Time is duration, not calendar.** `tuMonth` and `tuYear` are fixed-duration
  conventions (for example 2,628,000 and 31,536,000 seconds), not calendar
  arithmetic.
- **Block convolution has a tail.** `TOverlapAddConvolver` needs a final
  `Flush` to return the pending tail; `TOverlapSaveConvolver` emits one output
  block per input block.
- **`Try...` versus raising.** The `Try...`-named unit-conversion APIs return
  `False` for unknown input, while non-`Try` APIs raise
  `EUnitConversionError`.
