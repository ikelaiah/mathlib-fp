"""Compare matched Win64 and Linux reports, allowing host-dependent timings."""

import argparse
import json
import math
from pathlib import Path

from run_masked_kalman import MODES, SIZES, validate

HERE = Path(__file__).resolve().parent


def load(path, target):
    report = json.loads(path.read_text(encoding="utf-8"))
    results = report["results"]
    if report["target"] != target or list(results) != list(map(str, SIZES)):
        raise ValueError(f"{path}: unexpected target or row counts")
    for rows, cases in results.items():
        if set(cases) != set(MODES):
            raise ValueError(f"{path}: incomplete workloads at {rows} rows")
        for case in cases.values():
            if len(case["final"]) != 7 or not all(map(math.isfinite, case["final"])):
                raise ValueError(f"{path}: invalid final result")
    validate(results)
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for host in ("win64", "linux"):
        parser.add_argument("--" + host, type=Path, default=HERE / f"masked-kalman-{host}-2.21.json")
    args = parser.parse_args()
    win = load(args.win64, "x86_64-win64")
    linux = load(args.linux, "x86_64-linux")
    for key in ("sha256_lf", "compiler", "flags"):
        if win[key] != linux[key]:
            raise ValueError(f"unmatched builds: {key}")
    for rows, cases in win["results"].items():
        for name, a in cases.items():
            b = linux["results"][rows][name]
            error = max(abs(x-y) / max(1, abs(x)) for x, y in zip(a["final"], b["final"]))
            if error > 1e-11:
                raise ValueError(f"{rows} {name}: scaled difference {error} exceeds 1e-11")
            print(f"{rows} {name}: scaled difference {error:.3g}, "
                  f"Linux minus Win64 peak {b['peak_bytes']-a['peak_bytes']} B, "
                  f"live {b['live_bytes']-a['live_bytes']} B")


if __name__ == "__main__":
    main()
