# 2.18.0 candidate qualification

The [release checklist](../../../tasks/todo-2.18.md) separates local
qualification, hosted clean-archive tests and publication. The candidate
targets FPC 3.2.2 on Win64, Win32 and Linux x86-64.

## Evidence

- [Numerical limits and independent references](numerical-evidence-provenance.md)
- [Compression output contract](workflow-qualification.md)
- [Performance contract](performance-evidence.json) and [spectral benchmarks](../../../benchmarks/wavelet-dct-2.18.md)

The spectral benchmark covers 15 configurations per target. Three runs
each on Win64 and Win32 showed no warm allocations. Timing is advisory.
The release runner also checks reconstruction error and retained bytes.
