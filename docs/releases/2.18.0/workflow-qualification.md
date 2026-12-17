# 2.18.0 compression workflow

[Example 55](../../../examples/55_wavelet_dct_compression.pas) samples the
Doppler and HeaviSine signals at `i/1024` for i from 0 through 1023.
It keeps the 64 largest absolute coefficients across all bands, preferring
lower indices on ties. It sets the rest to zero and reconstructs each block.

| Relative L2 error | Full Haar | Db2, 6 levels | Db4, 6 levels | Db8, 6 levels | Orthonormal DCT-II |
| --- | ---: | ---: | ---: | ---: | ---: |
| Doppler | 0.169359 | 0.079496 | 0.045040 | 0.038844 | 0.186188 |
| HeaviSine | 0.048720 | 0.006784 | 0.001905 | 0.004492 | 0.029829 |

The [output contract](../../../examples/output-contracts.json) checks both
rows and the final success marker. Run `python tools/check_example_output.py`
after building the examples. The [independent generator](../../../tools/generate_wavelet_dct_fixtures.py)
reproduces the same six-decimal results from direct sums.

These errors reflect discarded information. The unedited round-trip limits
are much smaller. No bitstream, quantization or compression ratio is implied.
