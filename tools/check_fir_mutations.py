"""Verify selected FIR design and response faults against a clean control."""

import argparse
from pathlib import Path

from run_numerical_mutation import ROOT
from targeted_mutations import check_mutations

FAULTS = (
    ("cutoff", "Cutoff := CutoffHz / SampleRateHz;",
     "Cutoff := 0.5 * CutoffHz / SampleRateHz;", "TestClosedForm"),
    ("delay", "Result.DelaySamples := TapCount div 2;",
     "Result.DelaySamples := TapCount div 2 + 1;", "TestHzAndDelay"),
    ("window", "DesignFIRLowPass(Cutoff, TapCount - 1, WindowType)",
     "DesignFIRLowPass(Cutoff, TapCount - 1, wtHamming)", "TestClosedForm"),
    ("even", "or not Odd(TapCount) then", "then", "TestInvalidDesign"),
    ("limit", "MaxTaps = 16385;", "MaxTaps = 16387;", "TestInvalidDesign"),
    ("phase", "ZIm := -Sin(Angle);", "ZIm := Sin(Angle);", "TestDirectResponse"),
    ("nyquist", "ZRe := -1;", "ZRe := 1;", "TestEndpointsAndOrder"),
    ("first-tap", "Re := SafeSum(NextRe, Coefficients[K], Operation);",
     "Re := SafeSum(NextRe, Coefficients[High(Coefficients)-K], Operation);",
     "TestDirectResponse"),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/fir-mutations")
    args = parser.parse_args()
    check_mutations(args.compiler, args.work_dir, "src/EngineeringLib.DSP.pas",
                    "TestFIRResponse", FAULTS)
    print(f"FIR mutations detected: {len(FAULTS)}")


if __name__ == "__main__":
    main()
