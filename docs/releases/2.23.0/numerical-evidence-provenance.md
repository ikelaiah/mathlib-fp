# Numerical evidence for 2.23.0

The [catalogue](numerical-evidence.json) retains the
[previous evidence](../2.22.0/numerical-evidence-provenance.md) and
adds rational polyphase resampling. The MIT-licensed
[generator](../../../tools/generate_resampling_reference.py) computes
windowed sinc coefficients at 48 decimal digits, inserts zeros, convolves
the complete vectors and decimates from sample zero. It exports binary64
fixtures without using the Pascal filter designer or phase indexing.

The [runner](../../../benchmarks/run_resampling_evidence.py) regenerates
the 60 cases twice and verifies the [pinned digest](../../../benchmarks/resampling-2.23.md).
All 22,662 outputs, including the causal tail, must agree within
`1e-11 * max(1, abs(reference))`. Block and batch output must agree
exactly on the same build. These tolerances describe bounded test inputs.

```text
python3 tools/test_resampling_reference.py
python3 benchmarks/run_resampling_evidence.py
python3 tools/check_resampling_mutations.py
```

The [eight isolated faults](../../../tools/check_resampling_mutations.py)
cover cutoff units, gain, phase, block rounding, retained history, both
tail errors and premature state changes. Each must cause a test assertion
after the clean control passes. Compilation failures do not count.
