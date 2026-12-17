# 2.18.0 numerical evidence

The [catalogue](numerical-evidence.json) adds the wavelet and DCT family
and retains prior coverage, including [exact arithmetic](../2.17.0/numerical-evidence-provenance.md).

Run `python tools/generate_wavelet_dct_fixtures.py --check`. The standard
library generator derives the minimum-phase filters by spectral factorization
and evaluates direct DCT and periodic wavelet sums at 90 decimal digits.
All 30 low-pass taps agree with the [Hatano tables](../../../tools/daubechies_reference.txt)
to their printed precision and round to the same binary64 values.
Independent synthesis inputs exercise the transpose without relying on a
matching analysis mistake.

| Metric | Limit | Win64 | Win32 | Linux x86-64 |
| --- | ---: | ---: | ---: | ---: |
| DCT direct relative L2 | 1e-12 | 2.051e-14 | 2.059e-14 | 2.044e-14 |
| DCT round-trip relative L2 | 1e-12 | 1.596e-15 | 9.524e-16 | 1.553e-15 |
| Wavelet round-trip relative L2 | 1e-13 | 2.184e-15 | 2.131e-15 | 2.184e-15 |
| Wavelet relative norm difference | 1e-13 | 1.589e-14 | 1.184e-15 | 1.169e-15 |

The [budget review](../../../tasks/spec-2.18.md#numerical-budgets) records
the FPC 3.2.2 corpus and measurements. Direct comparisons include prime
length 1009. Round trips extend to 65,536. The [spectral tests](../../../tests/TestSpectralPlans.pas)
also check vanishing moments, repeated wrap, full-depth Haar parity and
atomic failure. The four isolated mutations change DC scaling, high-pass
sign, low-pass order and periodic wrap. Run them with
`python tools/run_numerical_mutation.py --family wavelet_dct`.
