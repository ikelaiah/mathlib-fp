# TimeSeriesLib Reference

`TimeSeriesLib.TimeSeries` — time series analysis for Free Pascal.

`TimeSeriesLib.StateSpace` adds stable 1.8 scalar and multivariate
linear-Gaussian Kalman baselines. Their configuration, bounded mutable state,
failure-atomic block processing, and forecast ownership are documented in the
[applied numerics guide](applied-numerics.md).

## Learning routes

### Beginner route

Copy and run the [moving-average quick start](#quick-start). It uses one
`TDoubleArray`, allocates the smoothed result, and prints
`last moving average = 4.50`.

### Common tasks and algorithm choice

| Task | Start with | Contract or failure guidance |
| --- | --- | --- |
| Smooth a series | `SimpleMovingAverage` or `ExponentialSmoothing` | [Smoothing](#smoothing-filtering) |
| Separate trend/seasonality | `Decompose` | [Decomposition](#decomposition) |
| Diagnose ARIMA order | differencing, ACF/PACF, then fit | [ARIMA models](#arima-models) |
| Detect isolated anomalies | `ZScoreAnomalies` / `RollingZScore` | [Detection](#change-point-anomaly-detection) |
| Reconstruct a past trajectory | `Smooth` or `SmoothMasked` | [Fixed-interval Kalman smoothing](#fixed-interval-kalman-smoothing) |
| Model evolving uncertainty | scalar/multivariate Kalman filter | [State-space selection](#state-space-selection-in-18) |

### Advanced route

Run [example 10](../../../examples/10_timeseries.pas) for smoothing through ARIMA and
[example 19](../../../examples/19_applied_data_pipeline.pas) for Kalman state-space
filtering. Both keep double-real arrays/matrices; stateful filters explicitly
retain state rather than requiring a private conversion.

---

## State-space selection in 1.8

Use `TScalarKalmanFilter` when state and observation are both scalar. Its
configuration holds four finite coefficients; each update and forecast step
uses constant retained state.

Use `TMultivariateKalmanFilter` when either state or observation has multiple
components. `TMultivariateKalmanConfiguration.Create` snapshots:

- square state transition and process covariance matrices;
- an observation-by-state observation matrix; and
- a square observation measurement covariance.

`Update` returns the posterior state, state covariance, innovation, innovation
covariance, and log likelihood contribution. `Process` accepts observations
as matrix rows and returns every state/covariance and innovation diagnostic.
`Forecast` returns observation means and covariances without mutating the
filter. `StateMean` and `StateCovariance` return independent copies.
`TDenseDoubleMatrixArray` is the owned covariance-series container used by
the multivariate result records.

Both filters validate a complete block before committing the working state.
Invalid shapes, non-finite values, asymmetric covariance input, failed
positive-definite innovation solves, and overflow raise `EStateSpaceError`
without a partial state advance. Covariance updates use symmetry restoration
and checked dense factors. A filter record is mutable and must not be updated
concurrently.

### Missing observations

[Example 57](../../../examples/57_sensor_dropout.pas) tracks position
and velocity every half second. Its three channels measure position,
velocity and an estimate of position half a second earlier. The receiver
provides a validity flag for each channel. At 1.0 seconds only channels
0 and 2 report. The compact innovation at index 1 therefore belongs to
channel 2. At 2.0 and 2.5 seconds the receiver loses all three channels.

| Time (s) | Channels | Estimated position (m) | Position standard deviation (m) | Row log likelihood |
| ---: | --- | ---: | ---: | ---: |
| 1.5 | 1 | 3.0524 | 0.4967 | -0.5033 |
| 2.0 | None | 3.3871 | 0.6613 | 0 |
| 2.5 | None | 3.7218 | 0.8387 | 0 |
| 3.0 | 0, 1, 2 | 4.4072 | 0.3991 | -2.4187 |

During the outage the estimate advances with the last velocity.
The square root of the position variance grows on each prediction.
When readings resume the correction reduces that uncertainty.

Use `UpdateMasked` on a multivariate filter to correct the current state.
Pass a full measurement vector and a `TKalmanObservationMask` of the same
length. For example, `TKalmanObservationMask.Create(True, False, True)`
selects channels 0 and 2. Both selected readings must be finite. The filter
ignores the middle slot even if it holds NaN or infinity. It retains the
noise covariance between the two selected channels.

The returned `TMaskedKalmanStep.ObservedIndices` maps the compact innovation
vector and covariance in `Values` back to the original channels. With an
all-false mask, the state stays unchanged, both arrays of indices and
innovations are empty, the innovation covariance is `nil`, and the log
likelihood contribution is zero.

`ProcessMasked` accepts a measurement matrix and `TKalmanObservationMasks`,
one mask per row. It predicts before every row, including the first and
any rows with no readings. For streaming parity, call `Predict` and then
`UpdateMasked` for each row. The batch returns independent snapshots in
`Steps` and their total `LogLikelihood`. An empty batch leaves the filter
unchanged. A failed batch rolls back every row. In streaming code a failed
correction leaves the preceding prediction intact.

For d observed channels, select rows of the observation matrix H and
the matching rows **and columns** of the noise covariance R. Compute
the innovation v and its covariance S on this reduced system. The
Cholesky factor supplies the solve and log determinant for the row
contribution `-0.5 * (d * ln(2*pi) + ln(det(S)) + v' * solve(S,v))`.
The Joseph covariance update uses the same reduced H and R. The filter
adds no diagonal jitter. A failed innovation solve raises `EStateSpaceError`.

Choose streaming for long series when you only need the latest estimate.
A batch retains every diagnostic until the caller releases its result.
For bounded blocks, process successive matrices on the same filter.
A later failure leaves earlier successful blocks committed.
[Measurements and heap accounting](../../../benchmarks/masked-kalman-2.21.md)
compare the two paths on the same masks. Neither call infers missingness
from NaN, fills gaps with synthetic measurements or smooths earlier states.

### Fixed-interval Kalman smoothing

Use `Filter.Smooth(Data)` for complete observations or
`Filter.SmoothMasked(Data, Masks)` for the same masks used by
`ProcessMasked`. Both methods start at the filter's current state, predict
before the first row and leave the filter unchanged. To compare with
filtering, smooth first, then call `Process` or `ProcessMasked` from the
same starting state. Processing the interval first would advance the clock.

The Rauch–Tung–Striebel backward pass uses later observations to refine
earlier estimates, including those inside an outage. For T rows and n state
components, `TKalmanSmoothingResult.StateMeans` has T rows and n columns.
`StateCovariances[k]` is the independent n by n covariance at row k.
The final state equals the final filtered state. An empty input of the
configured width returns zero rows. A single row requires no backward solve.
Inputs are borrowed. Two assignments of the same result share managed fields.

Call `Filter.SmoothingHistoryBytes(T)` before allocating history. For
positive T it counts `(2*T-1) * (n+n*n) * 8` bytes for output and saved
predictions. Zero rows need zero bytes. Allow additional space for matrix
handles, alignment, allocator overhead and temporary work. Splitting the
data into intervals limits which later measurements can inform earlier rows.

Invalid dimensions, nonfinite observed readings, negative or overflowing
history sizes and numerical failures raise `EStateSpaceError`. A backward
step requires a positive definite predicted covariance for its Cholesky
solve. The smoother adds no jitter and returns no partial trajectory.

#### Reconstructing a cart's path

[Example 58](../../../examples/58_historical_trajectory.pas) starts with a
position reading of 1.2 m at one second. The cart's receiver misses the
next two samples and reports 5.5 m at four seconds. The example saves a
three-step forecast before processing any of those rows, then smooths
and filters the same interval from the state at one second.

| Time (s) | Forecast (m) | Filtered (m) | Smoothed (m) | Filtered SD (m) | Smoothed SD (m) |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 2 | 2.2000 | 2.2000 | 2.6548 | 0.7550 | 0.3746 |
| 3 | 3.2625 | 3.2625 | 4.0221 | 1.1713 | 0.4165 |
| 4 | 4.3250 | 5.3976 | 5.3976 | 0.4777 | 0.4777 |

The single observation channel measures position directly, so its forecast
mean agrees with the predicted position during the outage. The standard
deviations describe uncertainty in the state. Only the smoother can use
the final reading to revise the estimate at three seconds. Using that
revision to evaluate a live forecast would leak future information.

See the [backward equations](applied-numerics.md#fixed-interval-backward-pass)
and [Win64 and Linux measurements](../../../benchmarks/kalman-smoothing-2.22.md).

---

## Quick Start

```pascal
uses MathBase.SharedTypes, TimeSeriesLib.TimeSeries;

var
  Values, Smoothed: TDoubleArray;
begin
  Values := TDoubleArray.Create(1, 2, 3, 4, 5);
  Smoothed := TTimeSeriesKit.SimpleMovingAverage(Values, 3);
  WriteLn('last moving average = ', Smoothed[High(Smoothed)]:0:2);
end.
```

Expected output:

```text
last moving average = 4.50
```

All methods are **class static** — no `Create`/`Free` needed.

---

## Result Records

```pascal
TDecomposition = record
  Trend:    TDoubleArray;   { smoothed trend }
  Seasonal: TDoubleArray;   { repeating seasonal component }
  Residual: TDoubleArray;   { remainder }
  DecompType: TDecompType;
end;

TARIMAModel = record
  ARCoeffs: TDoubleArray;   { phi_1 .. phi_p }
  MACoeffs: TDoubleArray;   { theta_1 .. theta_q }
  D:        Integer;         { integration order }
  Mu:       Double;          { mean of differenced series }
  Sigma2:   Double;          { innovation variance }
  P, Q:     Integer;
end;

TLinearTrend = record
  Intercept: Double;
  Slope:     Double;
  RSquared:  Double;
end;

TADFResult = record
  Statistic:    Double;
  Crit1Pct:     Double;   { MacKinnon 1% critical value }
  Crit5Pct:     Double;   { MacKinnon 5% critical value }
  Crit10Pct:    Double;   { MacKinnon 10% critical value }
  IsStationary: Boolean;  { True if Statistic < Crit5Pct }
end;

TCUSUMResult = record
  CUSUMValues: TDoubleArray;
  ChangePoint: Integer;   { -1 if not detected }
  Detected:    Boolean;
end;
```

---

## Smoothing & Filtering

### SimpleMovingAverage

```pascal
smooth := TTimeSeriesKit.SimpleMovingAverage(Y, Window);
```

Centred moving average. Each output point is the mean of `Window` surrounding values. Edge points use whatever data is available (no padding). Output is the same length as input.

**When to use:** removing short-term noise while preserving long-term trend.

### WeightedMovingAverage

```pascal
smooth := TTimeSeriesKit.WeightedMovingAverage(Y, Window);
```

Like SMA but assigns linearly increasing weights to more recent values (weight ∝ position). Reacts faster to recent changes than SMA.

### ExponentialSmoothing

```pascal
smooth := TTimeSeriesKit.ExponentialSmoothing(Y, Alpha);
smooth := TTimeSeriesKit.ExponentialSmoothing(Y, Alpha, InitValue);
```

S_t = Alpha × Y_t + (1 − Alpha) × S_{t−1}

- **Alpha near 0:** heavy smoothing, slow response
- **Alpha near 1:** tracks data closely (Alpha=1 is identity)
- `InitValue`: seed value for S_0 (defaults to Y[0])

### DoubleExponentialSmoothing (Holt's Method)

```pascal
smooth := TTimeSeriesKit.DoubleExponentialSmoothing(Y, Alpha, Beta);
```

Tracks **level** and **trend** separately. Good for data with a linear trend but no seasonality.

- `Alpha`: level smoothing (0..1)
- `Beta`: trend smoothing (0..1)

### TripleExponentialSmoothing (Holt-Winters)

```pascal
smooth := TTimeSeriesKit.TripleExponentialSmoothing(Y, Alpha, Beta, Gamma, Period);
smooth := TTimeSeriesKit.TripleExponentialSmoothing(Y, Alpha, Beta, Gamma, Period, dtMultiplicative);
```

Handles data with both **trend** and **seasonality**.

- `Alpha`: level smoothing
- `Beta`: trend smoothing
- `Gamma`: seasonal smoothing
- `Period`: seasonal cycle length (e.g. 12 for monthly, 7 for daily-with-weekly-cycle)
- `DType`: `dtAdditive` (default) or `dtMultiplicative`

### HoltWintersForecast

```pascal
fcast := TTimeSeriesKit.HoltWintersForecast(Y, Alpha, Beta, Gamma, Period, H);
```

Projects H steps ahead using the Holt-Winters state at the end of Y. Returns array of length H.
Pass `Period >= 2`, at least two full seasons, `H >= 1`, and smoothing
parameters in `(0,1]`. `TripleExponentialSmoothing` validates these controls;
`HoltWintersForecast` does not currently validate all of them.

---

## Decomposition

### Decompose

```pascal
D := TTimeSeriesKit.Decompose(Y, Period);
D := TTimeSeriesKit.Decompose(Y, Period, dtMultiplicative);
```

Classical decomposition:
1. Trend = centred moving average of width `Period`
2. Seasonal indices = average detrended values per cycle position
3. Residual = Y − Trend − Seasonal (additive) or Y / (Trend × Seasonal) (multiplicative)

Edge values in Trend are NaN (cannot centre the window at the boundaries).
Residual calculation substitutes the observed value for an undefined edge
trend. Pass `Period >= 2` and at least two complete periods; period validity is
otherwise a caller requirement.

---

## Differencing & Stationarity

### Difference

```pascal
d1 := TTimeSeriesKit.Difference(Y, 1);   // first differences:  Y[t] - Y[t-1]
d2 := TTimeSeriesKit.Difference(Y, 2);   // second differences: Diff(Diff(Y))
```

Output length = N − d. Used to convert a non-stationary series to stationary before fitting ARIMA.

### Undifference

```pascal
orig := TTimeSeriesKit.Undifference(DiffY, InitVals, D);
```

Inverts differencing. `InitVals` must contain at least the first `D` values of
the original series (needed to reconstruct the integration constants). Extra
values are ignored.

### AugmentedDickeyFuller

```pascal
adf := TTimeSeriesKit.AugmentedDickeyFuller(Y);
adf := TTimeSeriesKit.AugmentedDickeyFuller(Y, Lags);
```

Tests whether the series has a **unit root** (non-stationary).

- H₀: series has a unit root → non-stationary
- H₁: series is stationary
- Reject H₀ when `adf.Statistic < adf.Crit5Pct`
- `adf.IsStationary` = True means you can reject H₀ at the 5% level

**Rule of thumb:** if `IsStationary = False`, apply one round of differencing and test again.

---

## Autocorrelation

### ACF

```pascal
acf := TTimeSeriesKit.ACF(Y, MaxLag);
// acf[0] = 1.0, acf[k] = autocorrelation at lag k
```

Use the ACF plot to identify the **MA order q**: ACF cuts off sharply after lag q.

### PACF

```pascal
pacf := TTimeSeriesKit.PACF(Y, MaxLag);
// pacf[0] = 1.0, pacf[k] = partial autocorrelation at lag k
```

Computed via Yule-Walker equations. Use to identify the **AR order p**: PACF cuts off after lag p.

### LjungBox

```pascal
Q := TTimeSeriesKit.LjungBox(Y, MaxLag);
```

Tests whether the first `MaxLag` autocorrelations are jointly zero.
Compare to chi-squared critical value with `MaxLag` degrees of freedom.
**Rule of thumb:** Q > 3.84 (χ² df=1, 5%) → series is not white noise.

---

## ARIMA Models

### Model Order Selection Cheat Sheet

| Pattern | Likely model |
|---|---|
| ACF decays, PACF cuts off at lag p | AR(p) |
| ACF cuts off at lag q, PACF decays | MA(q) |
| Both decay | ARMA(p,q) |
| ADF non-stationary | Difference once → try again |

### ARFit

```pascal
model := TTimeSeriesKit.ARFit(Y, P);
// model.ARCoeffs[0..P-1] = phi coefficients
```

Fits AR(p) via Yule-Walker equations. Fast and exact for pure AR series.

### ARForecast

```pascal
fcast := TTimeSeriesKit.ARForecast(model, History, H);
```

Recursive H-step forecast from the last P values of History.

### MAFit

```pascal
model := TTimeSeriesKit.MAFit(Y, Q);
```

Fits MA(q) via the innovations algorithm. Returns theta coefficients and innovation variance.

### ARIMAFit

```pascal
model := TTimeSeriesKit.ARIMAFit(Y, P, D, Q);
```

Full ARIMA(p,d,q) fit:
1. Differences Y by order D
2. Fits AR(p) to differenced series
3. Fits MA(q) to AR residuals

### ARIMAForecast

```pascal
fcast := TTimeSeriesKit.ARIMAForecast(model, OriginalY, H);
```

Forecasts H steps ahead and undifferences the result back to original scale.
Historical AR residuals are reconstructed to seed the MA terms; unknown future
innovations are set to zero, as in the standard conditional-mean forecast.
Integrated models retain the last required difference states and return exactly
`H` forecasts on the original scale for any supported `D`.

---

## Change-point & Anomaly Detection

### CUSUMDetect

```pascal
R := TTimeSeriesKit.CUSUMDetect(Y);
R := TTimeSeriesKit.CUSUMDetect(Y, Threshold, Target);
```

Accumulates deviations from `Target` (defaults to sample mean).
`ChangePoint` = first index where |CUSUM| exceeds `Threshold × StdDev`.
Set `Threshold = 0` to return the CUSUM series without detection.

### ZScoreAnomalies

```pascal
idx := TTimeSeriesKit.ZScoreAnomalies(Y);
idx := TTimeSeriesKit.ZScoreAnomalies(Y, Threshold);  // default 3.0
```

Returns indices of points more than `Threshold` standard deviations from the series mean.

### RollingZScore

```pascal
idx := TTimeSeriesKit.RollingZScore(Y, Window);
idx := TTimeSeriesKit.RollingZScore(Y, Window, Threshold);
```

Like ZScoreAnomalies but computed within a rolling window. Catches **local** anomalies that a global z-score would miss (e.g. a spike in an otherwise flat segment of a trending series).

---

## Trend & Seasonality Utilities

### LinearTrend

```pascal
T := TTimeSeriesKit.LinearTrend(Y);
// T.Intercept, T.Slope, T.RSquared
```

OLS fit of y = a + b×t (t = 0, 1, ..., N−1).

### DetrendLinear

```pascal
residuals := TTimeSeriesKit.DetrendLinear(Y);
```

Subtracts the fitted linear trend. OLS residuals always sum to zero.

### SeasonalStrength

```pascal
strength := TTimeSeriesKit.SeasonalStrength(Decomp);
```

= max(0, 1 − Var(Residual) / Var(Seasonal + Residual))

- Near 1.0 → strong, dominant seasonality
- Near 0.0 → little to no seasonality

### PeriodogramPeak

```pascal
period := TTimeSeriesKit.PeriodogramPeak(Y);
period := TTimeSeriesKit.PeriodogramPeak(Y, MinPeriod, MaxPeriod);
```

FFT-based dominant period detection. Returns the period (in samples) of the
largest spectral peak, excluding the DC component. Non-power-of-two inputs are
zero-padded to `NPow`, and period conversion uses that FFT length, so the same
frequency-bin mapping applies to every input length.

### Periodogram

```pascal
psd := TTimeSeriesKit.Periodogram(Y);
// psd[k] = power at frequency k/NPow, where NPow is the next power of two
```

One-sided power spectrum. The input is zero-padded to `NPow`, the next power of
two. Returned bin `k` therefore corresponds to `k / NPow`, not `k / N`; the
result contains `NPow div 2 + 1` bins, including DC and Nyquist.

---

## Error Handling

`ETimeSeriesError` is raised by the relevant methods for:

- empty input in SMA, WMA, and exponential smoothing
- insufficient observations for Holt smoothing, decomposition, ADF, ACF, AR,
  CUSUM, or linear trend
- invalid smoothing parameters in exponential, double, and triple smoothing
- invalid positive window/order/horizon controls where explicitly checked
- `ACF` with `MaxLag >= N`
- `Difference` with `D < 0` or an order too large for the series
- `Undifference` with fewer than `D` initial values
- non-finite observations or coefficients in model fitting and forecasting
- incompatible AR/MA/ARIMA orders, history lengths, or non-positive horizons
- invalid period bounds or series too short to contain a searchable FFT bin

---

## Dependencies

- `MathBase.SharedTypes` — `TDoubleArray`, `TIntegerArray`

No other external libraries required.

## Common mistakes

- **Forecasting undifferences.** `ARIMAForecast(Model, OriginalY, H)` needs the
  original series so the forecast returns to the original scale; forecasting
  from the differenced series alone mis-scales the result.
- **Kalman is linear-Gaussian.** `TScalarKalmanFilter` and
  `TMultivariateKalmanFilter` are time-invariant linear-Gaussian baselines.
  Only the multivariate masked calls support missing observations. Controls,
  nonlinear filters and parameter estimation remain out of scope.
- **History requirements.** `Undifference` requires at least `D` initial
  values, and `ACF` requires `MaxLag < N`.
- **Mutable filter records.** A filter record is mutable and must not be
  updated concurrently; callers own the state.
