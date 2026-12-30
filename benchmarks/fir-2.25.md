# FIR design and complex response in hertz

## Reproduce the checks

From the repository root with Python 3 and FPC 3.2.2, run

```sh
python3 benchmarks/run_fir_evidence.py
python3 tools/check_fir_mutations.py
```

Both commands accept `--compiler` and `--work-dir`. They build from
source without network access. The first compiles a [Pascal probe](FIRResponseProbe.lpr)
and compares its full output with a [Python reference](run_fir_evidence.py).
The reference constructs each window about its midpoint, sums with
`math.fsum` and evaluates the real and imaginary Fourier sums directly.
It uses the requested frequencies and independently calculated taps.
The library calls the original windowed-sinc designer and uses Horner
evaluation for the response. See the [contract](../tasks/spec-2.25.md)
for the formulas, bounds and references.

## Fixtures

Each row runs with rectangular, Hamming, Hann and Blackman windows.

| Taps | Sample rate (Hz) | Cutoff (Hz) | Points per window |
| ---: | ---: | ---: | ---: |
| 3 | 8,000 | 2,000 | 3 |
| 33 | 44,100 | 3,700 | 5 |
| 65 | 48,000 | 4,800 | 241 |
| 16,385 | 512 | 0.4375 | 6 |

On 2026-12-30, Free Pascal 3.2.2 with `-O3` produced the following
maximum errors over 16 designs and 1,020 frequency points per target.
The magnitude of the complex **difference** checks phase as well as gain.

| Target | Absolute coefficient error | Complex response error |
| --- | ---: | ---: |
| Linux x86-64 | 1.11e−16 | 2.547e−13 |
| Win64 | 1.11e−16 | 3.696e−13 |
| Win32 | 1.11e−16 | 2.547e−13 |
| Acceptance limit | 1e−12 | 1e−11 |

[Example 61](../examples/61_fir_response.pas) uses the 65-tap Hamming
design. Its 32-sample delay is independent of the input block length.

| Measurement | Linear gain or error |
| --- | ---: |
| Gain at 2,400 Hz | 0.99989675 |
| Gain at 9,600 Hz | 0.00002029 |
| Largest deviation from unity, 0 through 3,000 Hz | 0.001402517 |
| Largest gain, 6,600 through 24,000 Hz | 0.0018274345 |

The last two rows sample a 100 Hz grid. They exclude the transition
region. A single stopband tone understates the largest sampled gain.
Neither the grid nor the cutoff specification bounds unsampled peaks.

## Regression checks

The [unit tests](../tests/TestFIRResponse.pas) include an analytical
three-tap filter, asymmetric taps, unsorted and duplicate frequencies,
the maximum length, invalid data and all split points of a short record.
A regression fixture uses sample rates of three and five times the
smallest positive binary64 value. Rounding half the rate to a Double can
admit a frequency above Nyquist or misclassify a lower frequency as the
endpoint. Comparing f with Fs − f preserves the boundary.

The [fault check](../tools/check_fir_mutations.py) first runs the selected
tests unchanged, then changes one expression per build. All three targets detected
all eight changes to frequency scaling, delay, window choice, parity,
the tap limit, phase sign, Nyquist and coefficient order.

Linux x86-64 passed 1,172 tests in optimized and checked builds.
The checked heap reported zero unfreed blocks. The [Windows run](https://github.com/ikelaiah/mathlib-fp/actions/runs/52726672934)
passed 1,172 tests and Example 61 on Win32 and Win64, then built both
Lazarus 4.8 packages. Linux and Win64 ran all 62 example programs and
verified 43 output contracts. On Linux, 28 Pascal documentation fragments
ran across 13 learning routes and 27 output contracts passed.

The tested implementation was `e63623a`. The hosted verification commit
added only the workflow used to run these checks. This is development
evidence. Clean-archive release qualification is still pending.
