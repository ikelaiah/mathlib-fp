# Qualifying the FIR sensor workflow

Compile [Example 61](../../../examples/61_fir_response.pas) from each
clean source archive. At 48,000 samples per second, select a 4,800 Hz
cutoff and a 65-tap Hamming window. Check the output against the
[example contract](../../../examples/output-contracts.json).

| Measurement | Expected value |
| --- | ---: |
| Delay in samples | 32 |
| Linear gain at 2,400 Hz | 0.99989675 |
| Linear gain at 9,600 Hz | 0.00002029 |
| Outputs including tail | 545 |

Compare the 481 finite inputs in blocks of up to 37 against full
convolution. Supply 64 zeros once after the last input. All outputs
including the tail must agree within 1e−12. Require the final line
`FIR response: success`. The [frequency sweep](../../../benchmarks/fir-2.25.md)
checks a wider grid independently of the example.
