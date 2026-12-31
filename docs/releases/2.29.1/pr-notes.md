# Reviewing the 2.29.1 correction

- Compare the [gamma kernel](../../../src/ProbabilityLib.Distributions.pas)
  with the two algorithm branches described in the [evidence](numerical-evidence-provenance.md).
  Confirm that CDF calls request the lower ratio and survival calls the upper ratio.
- Verify validation precedes the support checks, and decimal rounding
  applies only to the final probability.
- Check [the unit tests](../../../tests/TestProbabilityLib.pas) and
  [the contingency workflow](workflow-qualification.md) on the same source tree.
  The previous implementation fails three new tests, including the
  small-shape case below the usual continued-fraction switch.
- Compare all declarations with the [2.29.0 snapshot](../../reference/api/public-api-2.29.0.json).
  No new public declarations or runtime dependencies are expected.

See the [qualification procedure](qualification.md).
