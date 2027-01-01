# Qualification for mathlib-fp 2.32.0

The [snapshot](../../reference/api/public-api-2.32.0.json) contains 3,508
declarations in 57 units. Comparing declarations including classification
preserves all 3,496 existing rows. The additions are a record, ten methods
and a type alias. Existing contiguous operations keep their signatures.

The [numerical checks](numerical-evidence-provenance.md) compare 2,866
selections with contiguous vectors. All ten targeted faults triggered
their expected assertions after a clean control. The [workflow](workflow-qualification.md)
and [study](../../../benchmarks/channel-2.32.md) cover ownership and
storage choices.

## Release checks

The [checklist](../../../tasks/todo-2.32.md) tracks CI, clean archives,
offline manuals, [performance measurements](performance-evidence.json)
and package consumers. The pull request records the final commit checks.
