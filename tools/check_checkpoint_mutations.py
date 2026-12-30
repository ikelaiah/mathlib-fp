"""Require one named assertion failure per isolated DSP checkpoint fault."""
import argparse
from pathlib import Path

from run_numerical_mutation import ROOT
from targeted_mutations import check_mutations

FIXTURE = "TestCanonicalFixtures"
LIFECYCLE = "TestZeroSignalAndClosure"
INVALID = "TestInvalidFixtures"
BUDGET = "TestReadBudgets"
DSP = (
    ("lost-history", "Candidate.FHistory[I] := State.History[I];",
     "Candidate.FHistory[I] := 0;", FIXTURE, "restored history"),
    ("rotated-history", "J := FNext;", "J := (FNext + 1) mod Length(FHistory);",
     "TestDetachedHistory", "oldest retained sample"),
    ("reset-phase", "Candidate.FOffset := State.Offset;",
     "Candidate.FOffset := 0;", FIXTURE, "restored phase"),
    ("lost-started", "Candidate.FStarted := True;",
     "Candidate.FStarted := False;", LIFECYCLE, "zero signal pending tail"),
    ("lost-closed", "Candidate.FClosed := State.Lifecycle = rlClosed;",
     "Candidate.FClosed := False;", LIFECYCLE, "closed flag"),
    ("unstable", "Diagnostics := TDSPKit.AnalyzeSOSStability(Coefficients);\n"
     "  if not Diagnostics.IsStable then",
     "Diagnostics := TDSPKit.AnalyzeSOSStability(Coefficients);\n  if False then",
     INVALID, "accepted unstable SOS"),
)
MODELS = (
    ("swapped-delays", "Delays[2*I] := ReadDouble(Payload, OffsetBytes);\n"
     "    Delays[2*I+1] := ReadDouble(Payload, OffsetBytes);",
     "Delays[2*I+1] := ReadDouble(Payload, OffsetBytes);\n"
     "    Delays[2*I] := ReadDouble(Payload, OffsetBytes);", FIXTURE, "SOS delay order"),
    ("reordered-sections", "Result := TStreamingSOSFilter.Create(Sections);",
     "Result := TStreamingSOSFilter.Create(TSOSCoefficients.Create(Sections[1], Sections[0]));",
     FIXTURE, "SOS section order"),
    ("sos-cap", "mkStreamingSOS, 8 + 56 * Limit",
     "mkStreamingSOS, 8 + 56 * MaxSections", BUDGET, "SOS read limit"),
    ("history-cap", "mkPolyphaseResampler, 34 + 8 * Limit",
     "mkPolyphaseResampler, 34 + 8 * MaxHistory", BUDGET, "resampler read limit"),
    ("checksum", "if CRC32(Result)<>GetUInt32(Header,20) then",
     "if False then", INVALID, "accepted corrupt checksum"),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/checkpoint-mutations")
    args = parser.parse_args()
    for unit, cases in (("EngineeringLib.DSP", DSP), ("InterchangeLib.Models", MODELS)):
        check_mutations(args.compiler, args.work_dir / unit, f"src/{unit}.pas",
                        "TestDSPCheckpoints", cases, suite="TDSPCheckpointTest")
    print(f"Checkpoint mutations detected: {len(DSP) + len(MODELS)}")


if __name__ == "__main__":
    main()
