"""Require a clean control and one assertion failure per isolated FPCUnit fault."""

import re
import tempfile
from pathlib import Path

from run_numerical_mutation import (
    ROOT,
    Mutation,
    executable_path,
    materialize_mutation,
    run_command,
)

RUNNER = """program TargetedMutation;
{$mode objfpc}{$H+}
uses {$ifdef unix}cthreads,{$endif} consoletestrunner, TEST_UNIT;
begin
  with TTestRunner.Create(nil) do
  try
    Initialize;
    Run;
  finally
    Free;
  end;
end.
"""


def _check(compiler, work, source, unit, cases, fault=None, suite=None):
    name = fault[0] if fault else "control"
    with tempfile.TemporaryDirectory(dir=work) as tmp:
        tree = Path(tmp)
        if fault:
            _, needle, replacement, method, *markers = fault
            if (ROOT / source).read_text(encoding="utf-8-sig").count(needle) != 1:
                raise ValueError(f"{name}: expected exactly one mutation site")
            mutation = Mutation(name, source, needle, replacement, 1, method)
            materialize_mutation(ROOT, tree, mutation)
        (tree / "TargetedMutation.lpr").write_text(RUNNER.replace("TEST_UNIT", unit), encoding="utf-8")
        flags = ["-Fusrc"] if fault else []
        build = run_command(
            [
                compiler,
                "-B",
                "-O3",
                "-FcUTF8",
                *flags,
                f"-Fu{ROOT / 'src'}",
                f"-Fu{ROOT / 'tests'}",
                "-FU.",
                "-FE.",
                "TargetedMutation.lpr",
            ],
            tree,
            work / f"{name}.build.log",
        )
        if build.returncode:
            raise RuntimeError(f"{name}: build failed\n{build.stdout}")

        methods = [fault[3]] if fault else sorted({case[3] for case in cases})
        for test in methods:
            result = run_command(
                [
                    str(executable_path(tree, "TargetedMutation")),
                    f"--suite={suite or ('T' + unit)}.{test}",
                    "--format=plain",
                ],
                tree,
                work / f"{name}.{test}.log",
            )
            counts = [
                int(n)
                for n in re.findall(
                    r"Number of (?:run tests|errors|failures):\s*(\d+)", result.stdout
                )
            ]
            if (
                counts != [1, 0, int(bool(fault))]
                or test not in result.stdout
                or (fault and any(m not in result.stdout for m in markers))
                or bool(result.returncode) != bool(fault)
            ):
                raise RuntimeError(f"{name}: unexpected {test} result\n{result.stdout}")
        print(f"{name}: {'detected by ' + methods[0] if fault else 'passed'}", flush=True)


def check_mutations(compiler, work, source, unit, cases, *, suite=None):
    work = work.resolve()
    work.mkdir(parents=True, exist_ok=True)
    _check(compiler, work, source, unit, cases, suite=suite)
    for fault in cases:
        _check(compiler, work, source, unit, cases, fault, suite=suite)
