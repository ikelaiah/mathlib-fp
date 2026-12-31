# 2.27.0 qualification

## Candidate evidence

These results apply to [55187c7](https://github.com/ikelaiah/mathlib-fp/commit/55187c7d97f028b5025861683374b2ada1f021cc).

[CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/52918744507), [masked Kalman](https://github.com/ikelaiah/mathlib-fp/actions/runs/52918744662), [smoothing](https://github.com/ikelaiah/mathlib-fp/actions/runs/52918744485) and [release qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/52918736414) passed.

| Clean source archive | Gates passed | Source SHA-256 |
| --- | ---: | --- |
| Linux x86-64, network isolated | 203/203 | `788b90951b9c7cf0b03c7d58d206500dddada334c3d39031cb7865fdbf7d8743` |
| Win64 | 204/204 | `249cd95ce3a55e03845e36acf178ac83ebbd56d8867aebc0b5e5d906482f2139` |

- Each archive passed 1,197 tests in each of four profiles (normal, optimized, checked with heap tracing and dense SSE2), with zero unfreed blocks in the checked runs. All 64 examples ran and 45 output contracts passed, including trial centering.
- Both archives detected all 12 targeted reduction faults and all 33 numerical catalogue mutations. The two sets overlap.
- The [artifact audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/52921039177) verified both evidence bundle digests, source checksums for 944 files and offline manuals against independent builds. All 770 manual paths and contents matched after normalizing line endings.
- The [performance review](https://github.com/ikelaiah/mathlib-fp/actions/runs/52921319533) found no flags in the 34 performance rows per target and no SIMD timing warnings. The separate [reduction benchmark](../../../benchmarks/array-reductions-2.27.md#phase-3-engineering-evidence) records the cost of compensated reductions.
- The local documentation preview passed checks on 7,925 HTML pages across 40 versions. Its offline ZIP checksum passed.

## Array reductions

The [engineering results](../../../benchmarks/array-reductions-2.27.md#phase-3-engineering-evidence)
cover Linux x86-64, Win64 and Win32. Each checked and optimized build
passed 66,848 comparisons with maximum scaled error 1.586e−16.
The [Windows development run](https://github.com/ikelaiah/mathlib-fp/actions/runs/52911259147)
compiled [Example 63](workflow-qualification.md) in clean Lazarus 4.8
profiles on both Windows targets. Candidate CI also verified Win64 SSE2
dispatch, Win32 fallback and both package builds. See the
[numerical catalogue](numerical-evidence-provenance.md) and
[performance contract](performance-evidence.json).

## Final release verification

The stable metadata changes both archive checksums. See
[PR #100](https://github.com/ikelaiah/mathlib-fp/pull/100) for final branch
verification and the [release workflows](https://github.com/ikelaiah/mathlib-fp/actions/workflows/release-qualification.yml)
for tagged qualification.
