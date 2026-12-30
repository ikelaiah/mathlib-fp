# Numerical evidence for 2.25.0

The [catalogue](numerical-evidence.json) retains the 2.24.0 budgets
and adds windowed low-pass design and complex response in hertz.
The [reference script](../../../benchmarks/run_fir_evidence.py)
constructs centered windows and evaluates direct sine and cosine sums
using `math.fsum`. The [Pascal probe](../../../benchmarks/FIRResponseProbe.lpr)
uses the library designer and Horner evaluation. Compare the magnitude
of the complex difference to catch phase errors even when gains agree.

Run `python3 benchmarks/run_fir_evidence.py` with Free Pascal 3.2.2.
The coefficient tolerance is 1e−12 and the complex response tolerance
is 1e−11 across 16 designs and 1,020 grid points. The
[measurements](../../../benchmarks/fir-2.25.md) give per-platform maxima.

[Unit tests](../../../tests/TestFIRResponse.pas) check the three-tap
closed form, asymmetric responses, split streams and invalid inputs.
Run `python3 tools/check_fir_mutations.py` for the clean control and
eight isolated changes, including cutoff scaling and phase reversal.
See the [contract](../../../tasks/spec-2.25.md) for mathematical sources.
