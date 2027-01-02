"""Exercise the integrated Double dispatch test against isolated source faults."""

import argparse
from pathlib import Path
import re
import shutil
import tempfile

from run_numerical_mutation import ROOT, executable_path, run_command

UNIT = "AlgebraLib.DenseKernels.pas"
PAIR = "AlgebraLib.DenseSSE2.inc"
QUAD = "AlgebraLib.DenseAVX2.inc"
TEST = "TParallelMultiplyTest.TestDoubleDispatch"
# name, source, unique fragment, replacement, simulate missing CPU support
CASES = (
    ("omit-correction", PAIR, "addpd xmm0, xmm1", "xorpd xmm1, xmm1", False),
    ("wrong-magnitude", PAIR, "cmpltpd xmm3, xmm4", "cmpnltpd xmm3, xmm4", False),
    ("missing-broadcast", PAIR, "unpcklpd xmm2, xmm2", "xorpd xmm3, xmm3", False),
    ("skip-tail", UNIT, "if J < Cols then", "if False then", False),
    ("skip-dispatch", UNIT, "if DenseHasSSE2 and", "if False and", False),
    ("ignore-cpu", UNIT, "if DenseHasSSE2 and", "if True and", True),
    ("ignore-block-size", UNIT, "and (BlockSize = DENSE_MULTIPLY_BLOCK_SIZE)",
     "and (BlockSize > 0)", False),
)

AVX2_CASES = (
    ("quad-no-correction", QUAD, "vaddpd ymm0, ymm0, ymm1", "vxorpd ymm1, ymm1, ymm1", False),
    ("quad-wrong-magnitude", QUAD, "vcmppd ymm3, ymm3, ymm4, 1", "vcmppd ymm3, ymm3, ymm4, 5", False),
    ("quad-skip", UNIT, "if DenseHasAVX2 then", "if False then", False),
    ("quad-tail", UNIT, "while J + 3 < Cols do", "while J + 4 < Cols do", False),
    ("quad-ignore-fallback", UNIT, "DenseHasAVX2 := False;", "DenseHasAVX2 := DenseTestNativeAVX2;", True),
    ("quad-ignore-block", UNIT, "and (BlockSize = DENSE_MULTIPLY_BLOCK_SIZE)",
     "and (BlockSize > 0)", False),
)

RUNNER = """program SimdMutation;
{$mode objfpc}{$H+}
uses {$ifdef unix}cthreads,{$endif} consoletestrunner, TestParallelMultiply;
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


def check_case(compiler, work, name, source, needle, replacement, fallback, avx2):
    # FPC resolves an include beside its owning unit before searching -Fi.
    # Copy all files into the same fresh directory for each build.
    with tempfile.TemporaryDirectory(dir=work) as tmp:
        tree = Path(tmp)
        for filename in (UNIT, PAIR, QUAD, "AlgebraLib.DenseTeam.inc"):
            shutil.copyfile(ROOT / "src" / filename, tree / filename)
        if source:
            path = tree / source
            text = path.read_text(encoding="utf-8-sig")
            if text.count(needle) != 1:
                raise ValueError(f"{name}: expected exactly one mutation site")
            path.write_text(text.replace(needle, replacement), encoding="utf-8")
        (tree / "SimdMutation.lpr").write_text(RUNNER, encoding="utf-8")
        flags = ["-dMFP_DENSE_AVX2", "-dMFP_TEST_REQUIRE_AVX2"] if avx2 else ["-dMFP_DENSE_SSE2"]
        if fallback:
            flags.append("-dMFP_TEST_NO_AVX2" if avx2 else "-dMFP_TEST_NO_SSE2")
        build = run_command(
            [compiler, "-B", "-O3", "-FcUTF8", "-dMFP_TEST_SIMD",
             *flags, "-Fu.", f"-Fu{ROOT / 'tests'}", f"-Fu{ROOT / 'src'}",
             "-FU.", "-FE.", "SimdMutation.lpr"], tree, work / f"{name}.build.log")
        if build.returncode:
            raise RuntimeError(f"{name}: build failed\n{build.stdout}")
        test = run_command(
            [str(executable_path(tree, "SimdMutation")), f"--suite={TEST}", "--format=plain"],
            tree, work / f"{name}.test.log")
        counts = [int(n) for n in re.findall(
            r"Number of (?:run tests|errors|failures):\s*(\d+)", test.stdout)]
        expected = [1, 0, int(bool(source))]
        if (counts != expected or bool(test.returncode) != bool(source)
                or "TestDoubleDispatch" not in test.stdout):
            raise RuntimeError(f"{name}: expected {expected}\n{test.stdout}")
        print(f"{name}: {'detected' if source else 'passed'}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/simd-mutations")
    parser.add_argument("--avx2", action="store_true", help="Require and test native AVX2")
    args = parser.parse_args()
    cases = AVX2_CASES if args.avx2 else CASES
    work = args.work_dir.resolve()
    work.mkdir(parents=True, exist_ok=True)
    for fallback in (False, True):
        check_case(args.compiler, work, "fallback" if fallback else "enabled",
                   None, None, None, fallback, args.avx2)
    for case in cases:
        check_case(args.compiler, work, *case, args.avx2)
    print(f"SIMD mutations detected: {len(cases)}/{len(cases)}")


if __name__ == "__main__":
    main()
