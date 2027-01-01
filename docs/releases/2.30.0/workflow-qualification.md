# Reporting log p-values from counts

Start from the [two-row table](../2.29.1/workflow-qualification.md).
Multiply all six cells by 16, then repeat with 20. Expected counts scale
by the same factor, giving χ² = 1,600 and 2,000. In both cases the
degrees of freedom remain two. The exact log upper tail is −χ²/2.

[Example 7](../../../examples/07_probability.pas) feeds `ChiSquare`
and `DegreesOfFreedom` from `TInferenceKit.ChiSquareContingency` to
`TProbabilityKit.ChiSquaredLogSurvival`. The [output contract](../../../examples/output-contracts.json)
expects these lines in order.

```text
Chi-square 1600, df 2, ln(p) = -800
Chi-square 2000, df 2, ln(p) = -1000
```

The [inference test](../../../tests/TestAppliedNumerics.pas) also checks
that the ordinary p-values are zero and compares unformatted log results
with the exact values. No inference record fields change.
