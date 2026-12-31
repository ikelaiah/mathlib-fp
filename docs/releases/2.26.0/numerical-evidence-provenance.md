# Numerical evidence for 2.26.0

The [catalogue](numerical-evidence.json) preserves all 2.25.0 budgets
and adds immutable Double arrays. The [Pascal probe](../../../benchmarks/NDArrayProbe.lpr)
uses the library for addition, subtraction and elementwise multiplication.
The independent [Python driver](../../../benchmarks/check_ndarrays.py)
uses NumPy 2.3.5 to decide whether each shape pair broadcasts and to
compute the expected outputs.

Run `python3 benchmarks/check_ndarrays.py` with NumPy and FPC 3.2.2.
Check every output shape, including arrays with no values. Compare each
value with a tolerance of 1e−12 times the larger of one and the absolute
reference value. The [measurements](../../../benchmarks/arrays-2.26.md)
cover 7,228 shape pairs and 28,713 values on each of three targets.

The [Pascal tests](../../../tests/TestNDArrays.pas) include exact integer
fixtures. The catalogue exercises reversed subtraction and a mutable
export. Run `python3 tools/check_ndarray_mutations.py` for the control
and all eight isolated faults. These checks run without NumPy.
