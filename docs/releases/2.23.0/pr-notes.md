# Reviewing 2.23.0

Compare the [contract](../../../tasks/spec-2.23.md) with the
[implementation](../../../src/EngineeringLib.DSP.pas). Check the reduced
ratio, phase at block boundaries, byte-count preflight, signed zero at
unity, and history isolation when copying records. Failed operations
must preserve the stream for retry.

The API snapshot retains 3,418 existing declaration identities and
classifications. The eight additions are advanced declarations in one
existing unit. No new package dependency is needed.

Review the [independent reference](numerical-evidence-provenance.md),
[measurements](../../../benchmarks/resampling-2.23.md), [example](workflow-qualification.md)
and [qualification record](qualification.md) before publication.
