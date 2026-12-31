# Numerical evidence for 2.29.0

The [catalogue](numerical-evidence.json) retains the [2.28 budgets](../2.28.0/numerical-evidence-provenance.md)
and adds `multi_axis_reductions`. Run
`python3 benchmarks/check_multi_axis.py --library` with FPC 3.2.2 and
NumPy 2.3.5 to exercise the public calls in both build profiles.

The [reference driver](../../../benchmarks/check_multi_axis.py) groups
coordinates by the axes that remain. It computes exact rational sums
and centered moments of the input words. Standard deviations use an
80-digit decimal root before conversion to Double. NumPy checks ordinary
fixtures independently with the population or sample divisor.
The [probe](../../../benchmarks/MultiAxisFeasibility.lpr) compares the
bits and shapes returned for reversed lists and equivalent one-axis calls.

For 4,374 cases and both retention settings, require exact fixture sums,
zeros and channel results. Require absolute error divided by the larger
of one and the reference magnitude at most 10⁻¹². The driver also checks
relative error on nonzero rational references. Invalid operations must
raise `ENDArrayError`. The [study](../../../benchmarks/multi-axis-2.29.md#engineering-results)
reports measured maxima and allocation counts.

The catalogue changes the step between blocks and drops blocks.
The [targeted gate](../../../tools/check_multi_axis_mutations.py)
includes both among nine faults. It also probes retained dimensions,
irregular indexing, duplicate axes, empty means, averaging trial
variances, the sample divisor and compensation. The counts overlap.
