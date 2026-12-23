"""Isolated PCA timing and independent full-spectrum reference checks."""

import argparse
import hashlib
import json
import os
import platform
import subprocess
import sys
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parents[1]
WORK = ROOT / "build-temp/pca220"
sys.path.insert(0, str(WORK / "deps"))
os.environ["OPENBLAS_NUM_THREADS"] = "1"
import numpy as np

# name, rows, columns, requested rank
PRIMARY = [("tall", 512, 48, 4), ("medium", 256, 80, 8), ("wide", 64, 96, 4)]
CONTROLS = [("canonical_small", 32, 4, 2), ("canonical_large", 1024, 8, 4)]
SPECIAL = [
    "repeated",
    "split_tie",
    "deficient",
    "constant_column",
    "conditioned",
    "narrow_gap",
    "slow",
    "zero",
    "short_rank",
    "bad_k",
    "high_k",
    "bad_budget",
    "exhausted",
    "high_budget",
    "nonfinite",
]
FAILURES = {
    "zero": "zero",
    "short_rank": "rank",
    "bad_k": "invalid_k",
    "high_k": "invalid_k",
    "bad_budget": "invalid_budget",
    "exhausted": "exhausted",
    "high_budget": "invalid_budget",
    "nonfinite": "nonfinite",
}
LIMITS = {
    "mean": 1e-12,
    "singular": 1e-7,
    "variance": 1e-7,
    "fraction": 1e-8,
    "orthogonality": 1e-10,
    "left": 1e-7,
    "right": 1e-7,
    "space": 1e-5,
    "reconstruction": 1e-8,
    "training": 1e-10,
    "held_out": 1e-10,
}


def require(ok, message):
    if not ok:
        raise ValueError(message)


def fixture(index, name, n, p, k):
    rng = np.random.default_rng(220 + index)
    if name.startswith("canonical_"):
        i, j = np.ogrid[:n, :p]
        x = np.sin((i + 1) * (j + 2) * 0.003) + 0.05 * np.cos((i + j + 1) * 0.017)
        return x, rng.normal(7, 1, (3, p))
    r = min(n - 1, p - int(name == "constant_column"))
    r = {"short_rank": 2, "deficient": 4}.get(name, r)
    left = rng.standard_normal((n, r))
    u = np.linalg.qr(left - left.mean(axis=0))[0]
    v = np.linalg.qr(rng.standard_normal((p, r)))[0]
    s = np.r_[np.linspace(16, 8, k), np.geomspace(2, 0.1, max(r - k, 0))][:r]
    if name == "repeated":
        s[1:3] = 12
    if name == "split_tie":
        s[k] = s[k - 1]
    if name == "conditioned":
        s[k:] = np.geomspace(1, 1e-10, r - k)
    if name == "narrow_gap":
        s[k] = s[k - 1] * (1 - 1e-6)
    if name == "slow":
        s = np.linspace(10, 9, r)
    x = (u * s) @ v.T + np.linspace(-3, 3, p)
    if name == "constant_column":
        x[:, -1] = 2
    if name == "zero":
        x.fill(3)
    if name == "nonfinite":
        x[-1, -1] = np.nan
    held = rng.normal(7, 1, (3, p))
    return x, held


def reference(x):
    mean = x.mean(axis=0)
    a = x - mean
    _, s, vt = np.linalg.svd(a, full_matrices=False)
    return mean, a, s, vt


def validate(ref, held, k, model):
    mean, a, sv, vt = ref
    mu, s, var, frac, v, scores, projected = model
    require(all(np.isfinite(t).all() for t in model), "non-finite model")
    require(np.all(s > 0) and np.all(np.diff(s) <= 0), "unordered spectrum")
    norm = np.linalg.norm
    expected = sv[:k]
    energy = norm(a)
    u = scores / norm(scores, axis=0)
    # Include all vectors above a boundary tie, allow rotations inside it.
    projector = v.T @ v
    delta = 1e-12 * sv[0]
    above = vt[sv > expected[-1] + delta]
    allowed = vt[sv >= expected[-1] - delta]
    if len(allowed) == k:
        space = norm(projector - allowed.T @ allowed)
    else:
        space = max(norm(above - above @ projector), norm(v - (v @ allowed.T) @ allowed))
    residual = norm(a - scores @ v) / energy
    errors = {
        "mean": max(abs(mu - mean)),
        "singular": max(abs(s / expected - 1)),
        "variance": max(abs(var * (len(a) - 1) / expected**2 - 1)),
        "fraction": max(abs(frac - (expected / energy) ** 2)),
        "orthogonality": norm(v @ v.T - np.eye(k)),
        "left": max(norm(a @ v.T - u * s, axis=0) / s),
        "right": max(norm(a.T @ u - v.T * s, axis=0) / s),
        "space": space,
        "reconstruction": abs(residual - norm(sv[k:]) / energy),
        "training": np.max(abs(scores - a @ v.T)),
        "held_out": np.max(abs(projected - (held - mean) @ v.T)),
    }
    for key, value in errors.items():
        require(value <= LIMITS[key], f"{key}: {value} exceeds {LIMITS[key]}")
    return errors, residual


def build(checked):
    out = WORK / ("checked" if checked else "optimized")
    out.mkdir(parents=True, exist_ok=True)
    flags = ["-O2", "-Cr", "-Co", "-Ci", "-Sa", "-gl", "-gh"] if checked else ["-O3"]
    subprocess.run(
        [
            "fpc",
            "-B",
            *flags,
            "-FcUTF8",
            "-Fusrc",
            "-Fubenchmarks",
            f"-FU{out}",
            f"-FE{out}",
            "benchmarks/TruncatedPCAEvidence.lpr",
        ],
        cwd=ROOT,
        check=True,
    )
    return out / ("TruncatedPCAEvidence.exe" if os.name == "nt" else "TruncatedPCAEvidence")


def run(exe, path, method, n, p, k, budget):
    dest = path.with_suffix(f".{method}.fit")
    dest.unlink(missing_ok=True)
    proc = subprocess.run(
        [exe, method, path, dest, str(n), str(p), str(k), str(budget)],
        capture_output=True,
        text=True,
        check=False,
    )
    require(proc.returncode == 0, proc.stderr or proc.stdout)
    if exe.parent.name == "checked":
        require("0 unfreed memory blocks : 0" in proc.stderr.splitlines(), proc.stderr)
    fields = proc.stdout.strip().split()
    if fields[0] != "ok":
        require(not dest.exists(), "partial result on failure")
        return fields[0], None, None
    _, ticks, frequency, live, before, after, steps = fields
    heap = int(after) - int(live)
    require(
        int(after) > int(before) >= int(live) and int(ticks) > 0,
        "invalid clock or pre-fit peak dominates heap",
    )
    sample = {
        "milliseconds": 1000 * int(ticks) / int(frequency),
        "heap_bytes": heap,
        "iterations": int(steps),
    }
    with dest.open("rb") as f:

        def read(*shape):
            return np.fromfile(f, "<f8", int(np.prod(shape))).reshape(shape)

        diagnostics = read(2)
        model = [read(p), read(k), read(k), read(k), read(k, p), read(n, k), read(3, k)]
        require(not f.read(1), "extra output")
    return sample, diagnostics, model


def experiment(exe, case, index, checked, replay=None, library=False):
    name, n, p, k = case
    path = exe.parent / (name + ".bin")
    if replay is None:
        x, held = fixture(index, *case)
        np.vstack([x, held]).astype("<f8").tofile(path)
    else:
        # QR and transcendental functions can round differently across hosts.
        # Read data only. Recompute the reference SVD on the replaying host.
        folder, hashes = replay
        data = (folder / path.name).read_bytes()
        require(len(data) == (n + 3) * p * 8, f"{name}: unexpected input size")
        require(hashlib.sha256(data).hexdigest() == hashes[name], f"{name}: input mismatch")
        values = np.frombuffer(data, dtype="<f8").reshape(n + 3, p)
        x, held = values[:n], values[n:]
        path.write_bytes(data)
    k = {"bad_k": 0, "high_k": min(n - 1, p)}.get(name, k)
    budget = {"bad_budget": 0, "high_budget": 33, "exhausted": 1}.get(name, 32)
    result = {
        "name": name,
        "shape": [n, p],
        "k": k,
        "budget": budget,
        "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
    }
    candidate = "library" if library else "partial"
    if name in FAILURES:
        expected = FAILURES[name]
        if library:
            if name in ("zero", "short_rank"):
                expected = "rank"
            elif name != "exhausted":
                expected = "invalid"
        status = run(exe, path, candidate, n, p, k, budget)[0]
        require(status == expected, f"{name}: {status}")
        return dict(result, status=status)
    ref = reference(x)
    measured = case in PRIMARY + CONTROLS and not checked
    methods = ("full", "partial")
    for repeat in range(6 if measured else 2):
        for method in methods if repeat % 2 == 0 else reversed(methods):
            method_arg = candidate if method == "partial" else method
            sample, diag, model = run(exe, path, method_arg, n, p, k, budget)
            if name == "slow" and method == "partial" and sample == "exhausted":
                require(result.get(method, "exhausted") == "exhausted", "unstable status")
                result[method] = "exhausted"
                continue
            require(isinstance(sample, dict), f"{name} {method}: {sample}")
            errors, residual = validate(ref, held, k, model)
            if method == "partial":
                require(
                    0 < sample["iterations"] <= budget
                    and 0 <= diag[0] <= 1e-9
                    and abs(diag[1] - residual) <= 1e-10,
                    "invalid diagnostics",
                )
            digest = hashlib.sha256(path.with_suffix(f".{method_arg}.fit").read_bytes()).hexdigest()
            if repeat == 0:
                result[method] = {
                    "errors": errors,
                    "replay": digest,
                    "samples": [],
                    "reconstruction": residual,
                    "iterations": sample["iterations"],
                }
                if method == "partial":
                    result[method]["stopping_residual"] = diag[0]
            else:
                require(digest == result[method]["replay"], f"{method}: replay differs")
                if measured:
                    result[method]["samples"].append(sample)
    if measured:

        def ratio(key):
            full, partial = [median(s[key] for s in result[m]["samples"]) for m in methods]
            return partial / full

        time, heap = ratio("milliseconds"), ratio("heap_bytes")
        result.update(speedup=1 / time, heap_ratio=heap)
        if case in PRIMARY:
            result["passes"] = (time <= 1 / 1.5 and heap <= 1.20) or (heap <= 0.75 and time <= 1.20)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--checked", action="store_true")
    mode.add_argument("--output", type=Path)
    parser.add_argument(
        "--library", action="store_true", help="Exercise the public fit and transform"
    )
    parser.add_argument(
        "--replay-inputs",
        type=Path,
        help="Path to the extracted Actions JSON with inputs in the adjacent optimized/ directory",
    )
    args = parser.parse_args()
    require(np.__version__ == "2.2.6", "install the pinned reference version")
    exe = build(args.checked)
    cases = PRIMARY + [(name, 48, 24, 4) for name in SPECIAL] + CONTROLS
    replay = None
    if args.replay_inputs:
        report = json.loads(args.replay_inputs.read_text(encoding="utf8"))
        require([r["name"] for r in report["cases"]] == [c[0] for c in cases], "wrong cases")
        replay = (
            args.replay_inputs.parent / "optimized",
            {r["name"]: r["sha256"] for r in report["cases"]},
        )
    results = []
    for index, case in enumerate(cases):
        print(case[0], end=" ", flush=True)
        row = experiment(exe, case, index, args.checked, replay, args.library)
        results.append(row)
        print(
            row.get("status", "PASS"),
            row.get("speedup", ""),
            row.get("heap_ratio", ""),
            "exhausted" if row.get("partial") == "exhausted" else "",
            flush=True,
        )
    if args.output:
        passed = sum(row.get("passes", False) for row in results)
        report = {
            "platform": platform.platform(),
            "cpu": platform.processor(),
            "python": platform.python_version(),
            "numpy": np.__version__,
            "fpc": subprocess.check_output(["fpc", "-iV"], text=True).strip(),
            "limits": LIMITS,
            "cases": results,
            "shapes_passed": passed,
        }
        if args.library:
            report["implementation"] = "TAnalysisKit.FitTruncatedPCA"
        args.output.write_text(
            json.dumps(report, indent=2, allow_nan=False) + "\n", encoding="utf8"
        )
        require(passed >= 2, "insufficient resource savings")


if __name__ == "__main__":
    main()
