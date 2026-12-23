# 2.20.0 candidate qualification

The [release workflow](../../../.github/workflows/release-qualification.yml)
verifies a clean ZIP on Windows and a tarball with new outbound connections
blocked on Linux. Windows also builds the Lazarus package. The [checklist](../../../tasks/todo-2.20.md)
tracks both profiles and publication separately.

## Local reproduction

```text
python tools/qualify_release.py --release 2.20.0 --compiler fpc --lazbuild lazbuild
```

See the [worked example](workflow-qualification.md), [numerical evidence](numerical-evidence-provenance.md)
and [integrated benchmarks](../../../benchmarks/truncated-pca-2.20.md#integrated-library-results).
