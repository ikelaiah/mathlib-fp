"""Require an assertion failure for each isolated polyphase conversion fault."""

import argparse
from pathlib import Path

from run_numerical_mutation import ROOT
from targeted_mutations import check_mutations

DIRECT = "TestDirectConvolution"
STREAM = "TestPartitions"
CASES = (
    ("cutoff-units", "7 / Double(16 * R)", "7 / Double(8 * R)", DIRECT),
    ("no-gain", "Result.FTaps[I] * Result.FUp", "Result.FTaps[I]", DIRECT),
    ("phase", "Evaluate(Input, I, Skip)", "Evaluate(Input, I, Skip + 1)", DIRECT),
    ("round-each-block", "FOffset := Skip;", "FOffset := 0;", STREAM),
    ("lost-history", "FHistory[FNext] := Input[I];", "FHistory[FNext] := 0;", STREAM),
    ("missing-tail", "Result := Convert(nil, True);", "Result := nil;", STREAM),
    ("duplicate-tail", "if FClosed then Exit(nil);", "if FClosed then FClosed := False;", STREAM),
    ("early-advance", "RequireFinite(Input, 'TPolyphaseResampler');",
     "try RequireFinite(Input, 'TPolyphaseResampler'); except FOffset := 0; raise; end;",
     "TestBlockRollback"),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/resampling-mutations")
    args = parser.parse_args()
    check_mutations(args.compiler, args.work_dir, "src/EngineeringLib.DSP.pas",
                    "TestPolyphaseResampling", CASES)
    print(f"Resampling mutations detected: {len(CASES)}/{len(CASES)}")


if __name__ == "__main__":
    main()
