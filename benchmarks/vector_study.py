"""Phase 1 vector experiment. Needs FPC and mpmath 1.3.0, no installed library."""

import argparse
import hashlib
import json
import math
import platform
import statistics
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

import mpmath as mp

HERE = Path(__file__).resolve().parent
SIZES = (1024, 65536, 1048576)
METHODS = ("current separate combined resumed scalar_report alloc_report reuse_report fast_report "
           "sin_into exp_into ln_into sqrt_into sin exp ln sqrt").split()


def bits(x):
    return int.from_bytes(struct.pack(">d", x), "big")


def inputs(dense=False):
    small = [0., -0., math.ulp(0.), math.nextafter(sys.float_info.min, 0.),
             sys.float_info.min, 1e-280, 1e-100, 1e-18, .125, .5, 1., 2., 10.]
    positive = small[2:] + [math.ldexp(1.125, i) for i in range(-1022, 1024, 7)]
    positive += [sys.float_info.max, math.nextafter(1., 0.), math.nextafter(1., 2.)]
    if dense:
        positive.extend(math.ldexp(m, e) for m in (1., 1.5, 1.875)
                        for e in range(-1074, 1024))
    sine = small + [math.pi * k for k in (1, 2, 100, 10000)] + [65536.]
    sine += [i * 127.999 for i in range(513)]
    for k in range(1, 20861, 1 if dense else 101):
        x = float(mp.pi * k)
        sine.extend((math.nextafter(x, 0.), x, math.nextafter(x, math.inf)))
    exp = small + [i * 0.5 for i in range(-1500, 1420)]
    for threshold in (-1075, -1074, -1022, 1024):
        x = float(mp.log(2) * threshold)
        exp += [math.nextafter(x, -math.inf), x]
        if threshold < 0:
            exp.append(math.nextafter(x, math.inf))
    sine += [-x for x in sine]
    return (sine, [*exp, -1e4, -sys.float_info.max],
            positive, [0., -0., *positive], sine)


def accuracy(exe, dense=False):
    mp.mp.dps = 90
    grid = inputs(dense)
    cases = "".join(f"{op} {bits(x)}\n" for op, xs in enumerate(grid) for x in xs)
    output = subprocess.check_output([exe, "samples"], text=True, input=cases)
    results = iter(output.splitlines())
    report = {"input_sha256": hashlib.sha256(cases.encode()).hexdigest()}
    for xs, name, fn in zip(grid, ("sin", "exp", "ln", "sqrt", "plain_sin"),
                            (mp.sin, mp.exp, mp.ln, mp.sqrt, mp.sin)):
        failures = 0
        worst = tiny = spacing = 0.
        for x in xs:
            actual_bits = int(next(results))
            y = struct.unpack(">d", actual_bits.to_bytes(8, "big"))[0]
            ref = fn(mp.mpf(x))
            error = abs(mp.mpf(y) - ref)
            scaled = error / max(1, abs(ref))
            valid = math.isfinite(y) and scaled <= mp.mpf("2e-12")
            worst = max(worst, float(scaled))
            if x == 0 and name in ("sin", "sqrt"):
                valid &= actual_bits == bits(x)
            if abs(ref) < sys.float_info.min:
                ulps = error / mp.mpf(math.ulp(0.))
                valid &= ulps <= 1
                spacing = max(spacing, float(ulps))
            elif abs(ref) < mp.mpf("1e-12"):
                relative = error / abs(ref)
                valid &= relative <= mp.mpf("2e-12")
                tiny = max(tiny, float(relative))
            if not valid and name == "plain_sin":
                failures += 1
            elif not valid:
                raise ValueError(f"{name}({x}): {y} vs {ref}")
        report[name] = dict(count=len(xs), scaled=worst, tiny_relative=tiny,
                            subnormal_ulp=spacing, failures=failures)
    if next(results, None) is not None:
        raise ValueError("extra output")
    return report


def measure(exe, placement):
    rows = {str(n): {} for n in SIZES}
    cmd = [exe, placement] if placement else [exe]
    out = subprocess.check_output([*cmd, *map(str, SIZES)], text=True)
    for line in out.splitlines():
        n, method, *fields = line.split()
        calls, peak, reps, ticks, hz = map(int, fields)
        entry = rows[n].setdefault(method, dict(calls=calls, peak=peak, ns=[]))
        if (entry["calls"], entry["peak"]) != (calls, peak) or min(reps, ticks, hz) <= 0:
            raise ValueError(line)
        entry["ns"].append(round(ticks * 1e9 / (hz * reps * int(n)), 5))
    for row in rows.values():
        if set(row) != set(METHODS[:4] if placement else METHODS) or any(len(v["ns"]) != 6 for v in row.values()):
            raise ValueError("missing samples")
        for sample in row.values():
            sample["median"] = statistics.median(sample["ns"])
    return rows


def summary(runs):
    for size in runs[0]:
        for name, base in (("separate", "current"), ("combined", "current"),
                           ("resumed", "current"), ("fast_report", "reuse_report")):
            if name not in runs[0][size]:
                continue
            ratios = [run[size][base]["median"] / run[size][name]["median"] for run in runs]
            print(size, name, [round(r, 3) for r in ratios], "median",
                  round(statistics.median(ratios), 3), file=sys.stderr)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--checks-only", action="store_true")
    parser.add_argument("--dense", action="store_true",
                        help="sweep every multiple of pi in range and all binary64 exponents")
    stress = parser.add_mutually_exclusive_group()
    stress.add_argument("--subnormal", choices=("early", "middle", "late"))
    stress.add_argument("--late-subnormal", action="store_true",
                        help="time only calibration with a subnormal at the end of Y")
    args = parser.parse_args()
    cpu = platform.processor()
    if Path("/proc/cpuinfo").exists():
        cpu = next((line.split(":", 1)[1].strip() for line in Path("/proc/cpuinfo").read_text()
                    .splitlines() if line.startswith("model name")), cpu)
    flags = ["-B", "-FcUTF8", "-O3"]
    report = dict(cpu=cpu, system=platform.platform(), flags=flags, mpmath=mp.__version__,
                  python=platform.python_version())
    for key, flag in [("fpc", "-iV"), ("target", "-iTP"), ("os", "-iTO")]:
        report[key] = subprocess.check_output([args.compiler, flag], text=True).strip()
    with tempfile.TemporaryDirectory() as temp:
        def build(name, *extra):
            subprocess.run([args.compiler, *flags, *extra, f"-Fu{HERE.parent / 'src'}",
                            f"-Fu{HERE}", f"-FU{temp}", f"-FE{temp}", str(HERE / (name + ".lpr"))],
                           cwd=temp, check=True, stdout=sys.stderr)
            return Path(temp) / (name + (".exe" if sys.platform == "win32" else ""))

        for profile, extra in [("checked", ["-Cr", "-Co", "-Sa", "-gl"]), ("optimized", [])]:
            probe = build("VectorValidation", *extra)
            result = subprocess.run([probe], stdout=subprocess.PIPE, text=True)
            scans = result.stdout.splitlines()
            print(profile, scans, file=sys.stderr)
            result.check_returncode()
            checks = build("VectorChecks", *extra)
            subprocess.run([checks], stdout=sys.stderr, check=True)
            report[profile] = dict(validation=scans, accuracy=accuracy(checks, args.dense))
        if not args.checks_only:
            study = build("VectorStudy")
            placement = "late" if args.late_subnormal else args.subnormal
            report["late_subnormal"] = placement == "late"
            report["subnormal"] = placement
            report["runs"] = [measure(study, placement) for _ in range(3)]
            summary(report["runs"])
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
