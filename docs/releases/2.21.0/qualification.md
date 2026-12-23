# 2.21.0 release candidate qualification

The [candidate](release-notes.md) is under review on
[PR #92](https://github.com/ikelaiah/mathlib-fp/pull/92).
[Phase 3](../../../tasks/todo-2.21.md#phase-3-results) covers the
cross-platform numerical, heap and timing comparisons. Clean-archive
qualification is pending for this candidate.

## Local reproduction

```text
python tools/qualify_release.py --release 2.21.0 --compiler fpc --lazbuild lazbuild
```

See [sensor recovery](workflow-qualification.md), [numerical evidence](numerical-evidence-provenance.md)
and the [standard performance contract](performance-evidence.json).
