# Reporting a small contingency-table p-value

Pass these two rows to `TInferenceKit.ChiSquareContingency` as a
`TCountMatrix`. Each row totals 75 and each column totals 50.

| Group | Category A | Category B | Category C |
| --- | ---: | ---: | ---: |
| First | 50 | 25 | 0 |
| Second | 0 | 25 | 50 |

Under independence the expected count in every cell is 25. Four cells
contribute 25 each to the Pearson statistic. The result has `ChiSquare`
100 and `DegreesOfFreedom` 2. For two degrees of freedom, the upper
probability is `exp(-100/2)`, about 1.9287498479639178 × 10⁻²².

The [inference regression](../../../tests/TestAppliedNumerics.pas) checks
the statistic, degrees of freedom and relative error in `PValue`.
[Example 7](../../../examples/07_probability.pas) evaluates the same
tail from the statistic and prints it in scientific notation.

For a statistic of 1,600 with two degrees of freedom the mathematical
tail is `exp(-800)`. It rounds to zero in binary64. Report the statistic
and degrees of freedom when the probability is below the available range.
