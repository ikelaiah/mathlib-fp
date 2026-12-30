# 2.25.0 candidate qualification

## Development evidence

The [Linux measurements](../../../benchmarks/fir-2.25.md) and
[Windows run](https://github.com/ikelaiah/mathlib-fp/actions/runs/52726672934)
cover Linux x86-64, Win64 and Win32 with Free Pascal 3.2.2. Each passed
1,172 tests and detected all eight targeted FIR faults. Linux and Win64
ran 62 examples and 43 output contracts. Win32 also ran Example 61.
The largest observed complex response error was 3.696e−13 on Win64.

## Candidate and tag checks

Use the [release checklist](../../../tasks/todo-2.25.md) to verify each
commit independently. Check both clean archive receipts, Linux network
isolation, Windows packages, Win32 fallback, all test profiles, zero
unfreed blocks and the enclosed offline manuals. Inspect the
[example output](workflow-qualification.md), the `fir-response` and
`fir-mutations` logs, [numerical catalogue](numerical-evidence.json)
and [performance comparisons](performance-evidence.json).
