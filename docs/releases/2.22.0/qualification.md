# 2.22.0 candidate qualification

**Pending cross-platform archive qualification.** The published stable
release remains [2.21.0](../2.21.0/qualification.md). The
[PR #93 engineering results](../../../tasks/todo-2.22.md#phase-3-engineering-results)
cover the implementation before the release metadata change.

## Compatibility review

The [candidate snapshot](../../reference/api/public-api-2.22.0.json)
contains 3,418 declaration identities in 56 units. The [2.21.0 baseline](../../reference/api/public-api-2.21.0.json)
contributes 3,412 unchanged identities and classifications, including 131
compatibility entries. The six additions belong to `TimeSeriesLib.StateSpace`.

## Local Linux checks

On Linux x86-64 with FPC 3.2.2, all 1,142 tests passed in normal,
optimized, checked-heap and SSE2 builds. The checked run reported zero
unfreed blocks. The simulated fallback passed all nine parallel multiply
tests. All 59 examples ran, 40 output contracts passed and 27 documentation
fragments compiled and ran. All 165 Python tests passed.

The [independent fixture](numerical-evidence-provenance.md) matched exact
joint conditioning. The focused tests detected all 17 smoothing faults and
all 13 masked-filter faults. The two catalogue mutations also failed as
expected. In all ten measured cases the local run matched the
[Win64 engineering report](../../../benchmarks/kalman-smoothing-win64-2.22.json)
on sampled moments and peak and retained bytes. Allocation counts varied.
The performance contract passed 34 rows and three comparisons. Both the
spectral and wavelet/DCT runners completed with the shared counter.

## Remaining checks

Run [Release qualification](../../../.github/workflows/release-qualification.yml)
on the reviewed candidate commit. Record the commit, job URLs, archive
digests and offline ZIP checksums. Verify the isolated Linux tarball,
Windows ZIP, Win32 fallback, both Lazarus builds and a fresh-profile
consumer. Review the three smoothing checks, [trajectory workflow](workflow-qualification.md)
and [performance contract](performance-evidence.json) on both hosts.
Track promotion separately in the [checklist](../../../tasks/todo-2.22.md).
