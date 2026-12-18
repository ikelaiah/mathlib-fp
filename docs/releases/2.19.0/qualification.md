# 2.19.0 candidate qualification

The [release checklist](../../../tasks/spec-2.19.md) tracks this candidate.
Full qualification is pending on the candidate commit. The [integrated
workflow](workflow-qualification.md) and [numerical provenance](numerical-evidence-provenance.md)
describe the separate pre-candidate evidence.

## Reproduction

```text
python tools/qualify_release.py --release 2.19.0 --compiler fpc --lazbuild lazbuild
```

The [release workflow](../../../.github/workflows/release-qualification.yml)
checks a clean ZIP on Windows and a tarball with new outbound connections
blocked on Linux. The Linux profile skips Lazarus. Ordinary PR CI also
checks Win32 compilation, tests, dispatch fallback and package builds.
No candidate artifact is a published release download.
