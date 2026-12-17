# 2.18.0 wavelets and DCT

**Status:** Public names, defaults, conventions and layout frozen 30 November 2026.
Numerical budgets frozen 18 December 2026 after cross-platform testing. Changes
to frozen items need an updated spec and review. Acceptance is tracked in the
[checklist](todo-2.18.md).

## Workflow and evidence

A consumer compresses a 1,024-sample signal by keeping its 64 largest
transform coefficients and reports the reconstruction error. Version 2.17.0
offers only `TDSPKit.HaarTransform`, which is full-depth and limited to
power-of-two lengths, and has no DCT entry point.

Signals are Doppler and HeaviSine from
[Donoho and Johnstone (1994)](https://doi.org/10.1093/biomet/81.3.425),
sampled at `t = i/1024`, `i = 0..1023`:

- Doppler: `sqrt(t(1-t)) * sin(2.1*pi/(t+0.05))`.
- HeaviSine: `4*sin(4*pi*t) - sgn(t-0.3) - sgn(0.72-t)`, with `sgn(0) = 0`.

Relative L2 error after keeping the 64 largest magnitudes over all
coefficients, ties to the lower index:

| Signal | Haar, full depth | Db2, 6 levels | Db4, 6 levels | Db8, 6 levels | Orthonormal DCT-II |
| --- | --- | --- | --- | --- | --- |
| Doppler | 0.169359 | 0.079496 | 0.045040 | 0.038844 | 0.186188 |
| HeaviSine | 0.048720 | 0.006784 | 0.001905 | 0.004492 | 0.029829 |

The DCT loses to Haar on Doppler. Present it as a complementary transform.

The Doppler Haar value and the rejection of length 96 were reproduced with Free
Pascal 3.2.2 on Win64, range and overflow checks enabled, against source
identical to `v2.17.0`. All values come from a Python standard-library prototype
using the conventions below. The checked-in generator must reproduce them.

```pascal
program HaarLimitRepro;

{$mode objfpc}{$H+}

uses
  SysUtils, Math, MathBase.SharedTypes, EngineeringLib.DSP;

const
  N = 1024;
  Kept = 64;
var
  X, C, Y: TDoubleArray;
  I, J, Best: Integer;
  Keep: array[0..N - 1] of Boolean;
  T, Err, Energy: Double;
begin
  SetLength(X, N);
  for I := 0 to N - 1 do
  begin
    T := I / N;
    X[I] := Sqrt(T * (1 - T)) * Sin(2 * Pi * 1.05 / (T + 0.05));
  end;
  C := TDSPKit.HaarTransform(X);
  FillChar(Keep, SizeOf(Keep), 0);
  for J := 1 to Kept do
  begin
    Best := -1;
    for I := 0 to N - 1 do
      if not Keep[I] and ((Best < 0) or (Abs(C[I]) > Abs(C[Best]))) then
        Best := I;
    Keep[Best] := True;
  end;
  for I := 0 to N - 1 do
    if not Keep[I] then
      C[I] := 0.0;
  Y := TDSPKit.HaarTransform(C, True);
  Err := 0.0;
  Energy := 0.0;
  for I := 0 to N - 1 do
  begin
    Err := Err + Sqr(Y[I] - X[I]);
    Energy := Energy + Sqr(X[I]);
  end;
  Writeln('Haar relative error ', Sqrt(Err / Energy):0:6);  { 0.169359 }
  SetLength(X, 96);
  try
    TDSPKit.HaarTransform(X);
    Halt(1);
  except
    on E: EDSPError do
      Writeln(E.Message);  { input length must be a power of two }
  end;
end.
```

## Scope

Real-double, one-dimensional DCT-II/III and periodic multi-level Daubechies
transforms, added to `EngineeringLib.DSP` beside `TFFTPlan` and `HaarTransform`.
Coefficient thresholding stays in the example.

Outside this release: wavelet packets, continuous wavelets, biorthogonal
families, DST, other DCT types, other boundary modes, 2-D, single-precision and
streaming variants, public threshold helpers, and automatic threshold selection.

## Public API

```pascal
type
  TDCTKind = (dkII, dkIII);
  TDCTNormalization = (dnOrthonormal, dnNone);

  TDCTPlan = class
  public
    constructor Create(const ATransformLength: SizeInt);
    destructor Destroy; override;
    function Execute(const Input: TDoubleArray; const Kind: TDCTKind;
      const Normalization: TDCTNormalization = dnOrthonormal): TDoubleArray;
    procedure ExecuteInto(const Input: TDoubleArray;
      var Destination: TDoubleArray; const Kind: TDCTKind;
      const Normalization: TDCTNormalization = dnOrthonormal);
    function TransformLength: SizeInt;
    function RetainedBytes: SizeInt;
  end;

  TWaveletFamily = (wfHaar, wfDb2, wfDb4, wfDb8);

  TWaveletPlan = class
  public
    constructor Create(const ASampleCount: SizeInt;
      const AFamily: TWaveletFamily; const ALevels: SizeInt);
    destructor Destroy; override;
    class function MaximumLevels(const ASampleCount: SizeInt): SizeInt; static;
    function Analyze(const Input: TDoubleArray): TDoubleArray;
    procedure AnalyzeInto(const Input: TDoubleArray;
      var Destination: TDoubleArray);
    function Synthesize(const Coefficients: TDoubleArray): TDoubleArray;
    procedure SynthesizeInto(const Coefficients: TDoubleArray;
      var Destination: TDoubleArray);
    function SampleCount: SizeInt;
    function Family: TWaveletFamily;
    function Levels: SizeInt;
    function ApproximationCount: SizeInt;
    function DetailOffset(const Level: SizeInt): SizeInt;
    function DetailCount(const Level: SizeInt): SizeInt;
    function RetainedBytes: SizeInt;
  end;
```

## DCT contract

Length `N >= 1`, zero-based indices. With `dnNone`:

- DCT-II: `X[k] = 2 * sum(x[n] * cos(pi*k*(2n+1)/(2N)))`.
- DCT-III: `x[n] = X[0] + 2 * sum(k>=1, X[k] * cos(pi*k*(2n+1)/(2N)))`.
- DCT-III of DCT-II returns `2N * x`.

With `dnOrthonormal`:

- DCT-II scales the `dnNone` result by `sqrt(1/(4N))` at `k = 0` and
  `sqrt(1/(2N))` elsewhere. DCT-III is its transpose.
- DCT-III inverts DCT-II, and energy is preserved.

These match the [SciPy `dct`](https://docs.scipy.org/doc/scipy/reference/generated/scipy.fft.dct.html)
type 2/3 `norm="backward"` and `norm="ortho"` forward conventions.

Method: reorder into one length-`N` `TFFTPlan` and apply quarter-wave twiddles
([Makhoul 1980](https://doi.org/10.1109/TASSP.1980.1163351)). This covers odd and
Bluestein lengths. Reduce `k*(2n+1)` modulo `4N` as integers in the direct oracle.

## Wavelet contract

- **Families:** named by vanishing moments. `wfDb2` is the four-tap filter,
  often called D4. Filter length `M` is 2, 4, 8 or 16.
- **Filters:** minimum-phase low-pass `h`, sum `sqrt(2)`, large taps first
  ([Daubechies 1988](https://doi.org/10.1002/cpa.3160410705)). High-pass
  `g[n] = (-1)^n * h[M-1-n]`.
- **Boundary:** periodic extension only. One analysis step on active length `A`:
  `a[k] = sum(h[n] * x[(2k+n) mod A])`,
  `d[k] = sum(g[n] * x[(2k+n) mod A])`, `k = 0..A/2-1`.
  Synthesis is the transpose.
- **Phase:** other packages may shift periodic coefficients circularly. Document
  this; do not promise coefficient-order parity.
- **Geometry:** `N >= 2`, `1 <= Levels <= MaximumLevels(N)`, where
  `MaximumLevels` counts factors of two and raises for `N < 1`. Filters longer
  than the active length wrap repeatedly and stay orthogonal.
- **Layout:** `[a_L, d_L, ..., d_1]`, the `HaarTransform` layout. Detail level 1
  is the finest. `DetailCount(j) = DetailOffset(j) = N / 2^j`. A level outside
  `1..Levels` raises.
- **Haar parity:** `wfHaar` at full depth agrees with `HaarTransform` within the
  round-trip budget, including signs. `HaarTransform` itself is unchanged.

Periodic extension joins both ends of the signal, so unequal ends create large
boundary coefficients. Say so in the guide.

## Ownership, errors and storage

Follow the [2.5 plan conventions](spec-2.5.md):

- Plans own all scratch, retain no caller arrays and expose no internal arrays.
- `Into` destinations must be pre-sized. They are never resized. Input and
  destination may be the same array.
- A busy guard rejects overlapping use. Separate plans may run concurrently.
- Wrong lengths, non-finite input, invalid enums, size overflow and numerical
  overflow raise `EDSPError`, leaving the destination unchanged and the plan
  reusable.
- Valid warm `Into` calls make no heap allocations.
- Retained payload ceilings: DCT, nested `TFFTPlan.RetainedBytes + 32*N`;
  wavelet, `16*N + 16*M`.

## Numerical budgets

| Check | Frozen limit | Win64 | Win32 | Linux x86-64 |
| --- | --- | --- | --- | --- |
| DCT-II/III against direct O(N²) oracle, relative L2 | `1e-12` | 2.051e-14 | 2.059e-14 | 2.044e-14 |
| DCT round trip, relative L2 | `1e-12` | 1.596e-15 | 9.524e-16 | 1.553e-15 |
| Wavelet round trip, relative L2 | `1e-13` | 2.184e-15 | 2.131e-15 | 2.184e-15 |
| Wavelet energy, relative norm difference | `1e-13` | 1.589e-14 | 1.184e-15 | 1.169e-15 |

These are measured maxima from the [Pascal tests](../tests/TestSpectralPlans.pas)
at `f1d36db` using FPC 3.2.2 on local Windows targets and
[hosted Linux](https://github.com/ikelaiah/mathlib-fp/actions/runs/50143918577/job/154623317372).
All 1,115 tests passed on each target. To reproduce, build from `tests` with
`fpc -B -gl -FcUTF8 -Fu../src TestRunner.lpr` and run `TestRunner -a --format=plain`.
Read the two lines beginning with `Spectral maxima`.

The sweep uses the lengths and signals below with seed 218, both DCT
normalizations and all four wavelet families. The direct comparison covers
both DCT directions through N=1009, including Bluestein lengths. Round trips
extend to N=65536. The unnormalized DCT pair is divided by 2N before comparison.
Zero references require zero residual. The largest fraction of any limit was
15.9% for Win64 wavelet energy, so all proposed budgets stand unchanged.
Never widen one without recorded cause.

All 30 derived low-pass taps match the [published tables](../tools/daubechies_reference.txt)
at their printed precision and round to the same binary64 values.

## Acceptance

- Checked-in fixtures use Python `Decimal` at 90 digits: filters by spectral
  factorization, direct DCT sums and direct wavelet sums.
- Binary64 filter constants equal the correctly rounded derived values and agree
  with published Daubechies tables to the tables' printed precision.
- DCT lengths 1, 2, 3, 7, 8, 31, 64, 97, 1009 and 65536. Oracle comparison through
  1009; round trip and energy at 65536.
- Wavelet lengths 2, 4, 8, 48, 96, 1024 and 65536 at minimum and maximum levels.
- Both transforms: zeros, impulses, constants, polynomials, seeded random data
  and amplitudes `1e-6..1e6`.
- Away from wraparound, every family annihilates polynomials below its
  vanishing-moment count.
- Error atomicity, aliasing, plan reuse after failure, busy guard, storage
  ceilings, zero warm allocations and zero leaks are tested.
- Mutation tests detect wrong DCT scaling at `k = 0`, a flipped high-pass sign,
  reversed taps and a dropped boundary wrap.
- The compression example reproduces the evidence table to six decimals with
  an output contract.
- Existing FFT, STFT and Haar results are unchanged. The release adds no unit
  or runtime dependency.
