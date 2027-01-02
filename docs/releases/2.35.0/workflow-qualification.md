# Solve three loads with one factor

[Example 69](../../../examples/69_repeated_solves.pas) factors the
symmetric positive-definite matrix with rows `[4, 1]` and `[1, 3]`.
Multiplying this matrix by the expected displacements gives the loads
in the table.

| Call | Load column | Expected displacement |
| --- | --- | --- |
| First | (6, 7) | (1, 2) |
| First | (2, −5) | (1, −2) |
| Later | (9, 5) | (2, 1) |

The later call requests diagnostics. Its backward error must be below
10⁻¹⁴ and both earlier solutions must remain available. The program
checks all six entries before printing `Repeated solves: success`.
