"""Integrated checkpoint tests. Only synthetic sample and state files travel between hosts."""
import argparse
import math
import os
import re
import statistics
import struct
import subprocess
import tempfile
from pathlib import Path

from build import ROOT, build, build_legacy_reader
from fixtures import converter, doubles, envelope, fixtures

# up, down, number of samples, prefix length
CASES = [(2, 3, 4801, cut) for cut in (2400, 2401, 2402)] + [
    (1, 1, 71, 27), (6, 9, 201, 81), (3, 2, 211, 105),
    (147, 160, 641, 317), (160, 147, 641, 316),
    (1, 512, 17001, 16403), (512, 1, 67, 37),
    (2, 3, 23, 0), (2, 3, 23, 23),
]
PARTS = ("filtered", "open", "tail", "delay")


def require(condition, label):
    if not condition:
        raise ValueError(label)


def invoke(exe, cwd, *args, checked=False):
    env = dict(os.environ)
    heap = cwd / "heap.log"
    if checked:
        heap.write_bytes(b"")
        env["HEAPTRC"] = "log=" + str(heap)
    result = subprocess.run([exe, *map(str, args)], cwd=cwd, env=env, text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            errors="replace", timeout=300)
    require(result.returncode == 0, f"{args}: {result.stdout[-1200:]}")
    if checked:
        counts = re.findall(rb"(?m)^\s*(\d+) unfreed memory blocks\s*:\s*(\d+)",
                            heap.read_bytes())
        require(counts == [(b"0", b"0")], f"{args}: heap {counts}")
    return result.stdout.strip()


def error(actual, expected, scaled=True):
    require(len(actual) == len(expected), "length changed")
    worst = 0.0
    for (a,), (b,) in zip(struct.iter_unpack("<d", actual), struct.iter_unpack("<d", expected)):
        require(math.isfinite(a) and math.isfinite(b), "nonfinite output")
        worst = max(worst, abs(a-b) / (max(1, abs(b)) if scaled else 1))
    return worst


def validate_wire(blob, prefix, filtered, p, q):
    # Independent direct-form II transposed recurrence, with the actual
    # producer's two sections. Check both delay slots before replay.
    require(len(blob) >= 144 and blob[:144] == envelope(7, blob[24:144]), "SOS header")
    require(struct.unpack_from("<Q", blob, 24)[0] == 2, "section count")
    values = [x for x, in struct.iter_unpack("<d", prefix)]
    for row in struct.iter_unpack("<7d", blob[32:144]):
        b0, b1, b2, a1, a2, saved1, saved2 = row
        z1 = z2 = 0.0
        for i, x in enumerate(values):
            y = b0*x + z1
            z1, z2 = (b1*x - a1*y) + z2, b2*x - a2*y
            values[i] = y
        require(error(doubles([z1, z2]), doubles([saved1, saved2])) <= 1e-11, "SOS delays")
    require(error(doubles(values), filtered) <= 1e-11, "SOS reference")
    h = 0 if p == q else 32 * max(p, q) // p
    history = filtered[-8*h:].rjust(8*h, b"\0") if h else b""
    active = int(p != q and len(prefix) > 0)
    offset = (-(len(prefix)//8) * p) % q
    body = converter(p, q, offset, active, [v for v, in struct.iter_unpack("<d", history)])
    require(blob[144:] == envelope(8, body), "history, phase, mode or encoding changed")


def produce(exe, pack, checked):
    for index, (up, down, n, k) in enumerate(CASES):
        folder = pack / str(index)
        folder.mkdir(parents=True, exist_ok=True)
        div = math.gcd(up, down)
        p, q = up // div, down // div
        signal = doubles([math.sin(2*math.pi*1000*i/48000) + 0.25*math.cos(2*math.pi*9000*i/48000)
                          for i in range(n)])
        prefix = signal[:8*k]
        (folder / "suffix").write_bytes(signal[8*k:])
        with tempfile.TemporaryDirectory(dir=pack.parent) as tmp:
            work = Path(tmp)
            (work / "whole").write_bytes(signal)
            (work / "prefix").write_bytes(prefix)
            state = folder / "checkpoint"
            for mode, source in (("control", "whole"), ("write", "prefix")):
                invoke(exe, work, mode, source, mode, state, up, down, checked=checked)
            validate_wire(state.read_bytes(), prefix, (work / "write.filtered").read_bytes(), p, q)
            opened = (n*p + q-1)//q
            total = n if p == q else 1 + ((n-1)*p + 32*max(p, q))//q
            lengths = dict(filtered=n, open=opened, tail=total-opened, delay=1)
            delay = 0.0 if p == q else 16*max(p, q)/q
            for part in PARTS:
                expected = (work / ("control." + part)).read_bytes()
                require(len(expected) == 8*lengths[part], f"{index} {part} count")
                if part == "delay":
                    require(expected == doubles([delay]), "delay")
                if part in ("filtered", "open"):
                    emitted = (work / ("write." + part)).read_bytes()
                    count = k if part == "filtered" else (k*p + q-1)//q
                    require(len(emitted) == 8*count and expected.startswith(emitted), "prefix")
                    expected = expected[len(emitted):]
                (folder / part).write_bytes(expected)
            if index < 3 and not checked:
                for mode in ("fresh-rate", "fresh-sos"):
                    invoke(exe, work, mode, folder / "suffix", mode, state, up, down)
                    before = (work / "write.open").read_bytes() + (work / (mode + ".open")).read_bytes()
                    tail = (work / (mode + ".tail")).read_bytes()
                    ref = (work / "control.open").read_bytes() + (work / "control.tail").read_bytes()
                    delta = error(before + tail, ref, scaled=False)
                    require(delta > 0.1, "negative control failed")
                    print(f"cut={k} {mode} open={len(before)//8} tail={len(tail)//8} error={delta:.8f}")


def replay(exe, pack, checked=False, exact=False):
    errors = dict.fromkeys(PARTS, 0.0)
    with tempfile.TemporaryDirectory(dir=exe.parent) as tmp:
        work = Path(tmp)
        for index in range(len(CASES)):
            folder = pack / str(index)
            # The reader receives no prefix, rate, filter design or absolute cursor.
            invoke(exe, work, "resume", folder / "suffix", "out", folder / "checkpoint",
                   0, 0, checked=checked)
            for part in PARTS:
                actual = (work / ("out." + part)).read_bytes()
                expected = (folder / part).read_bytes()
                if exact or part == "delay":
                    require(actual == expected, f"{pack} {index} {part} bit mismatch")
                delta = error(actual, expected)
                require(delta <= 1e-11, f"{pack} {index} {part} drift {delta}")
                errors[part] = max(errors[part], delta)
    print(f"replay {pack.name} cases={len(CASES)} exact={exact} max={errors}", flush=True)


def measure(exe):
    for p, q, size in ((2, 3, 586), (1, 512, 131274)):
        baseline = None
        for n in (100, 10000):
            metrics, save, load = invoke(exe, exe.parent, "measure", n, p, q).splitlines()
            values = {k: int(v) for k, v in re.findall(r"(\w+)=(\d+)", metrics)}
            require(values.keys() == {"bytes", "live", "peak", "save_calls", "save_heap",
                                      "load_calls", "load_heap"} and min(values.values()) > 0,
                    f"invalid resource counters: {metrics}")
            require(values["bytes"] == size and (baseline is None or baseline == values),
                    f"size or heap mismatch {baseline} vs {values}")
            baseline = values
            print(f"{p}/{q} blocks={n} {metrics}", flush=True)
            for label, line in (("save_ns", save), ("load_ns", load)):
                key, *times = line.split()
                samples = list(map(int, times))
                require(key == label and len(samples) == 5 and min(samples) > 0, line)
                print(f"{label} median={statistics.median(samples)} trials={','.join(times)}")



def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--out", type=Path, default=ROOT / "build-temp/checkpoints224")
    parser.add_argument("--peer", action="append", type=Path, default=[])
    parser.add_argument("--replay-only", action="store_true")
    args = parser.parse_args()
    compiler = args.compiler
    version, cpu, system = [subprocess.check_output([compiler, "-i" + key], text=True).strip()
                            for key in ("V", "TP", "TO")]
    require(version == "3.2.2", "Expected FPC 3.2.2")
    target = cpu + "-" + system
    print(target, version, flush=True)
    out = args.out.resolve() / target
    if not args.replay_only:
        for checked in [False, True]:
            folder = out / ("checked" if checked else "optimized")
            exe = build(compiler, folder, checked)
            count = fixtures(folder)
            result = invoke(exe, folder, "check", checked=checked)
            require(f"invalid={count}\n" in result and "splits=360" in result, result)
            print(folder.name, result, flush=True)
            pack = folder / target
            produce(exe, pack, checked)
            replay(exe, pack, checked, exact=True)
            if not checked:
                # Read actual bytes emitted by this library with the released adapter.
                reader = build_legacy_reader(compiler, out / "legacy")
                legacy = invoke(reader, reader.parent, folder / "roundtrip.bin")
                require("2.23 reader preserved kinds 1-6 and rejected kinds 7-8" in legacy, legacy)
                print(legacy, flush=True)
                measure(exe)
            else:
                print("checked heap clean", flush=True)
    else:
        require(args.peer, "No peers")
    if args.peer:
        exe = build(compiler, out / "reader", False)
        for peer in args.peer:
            replay(exe, peer.resolve())
    print("Checkpoint integration passed", flush=True)


if __name__ == "__main__":
    main()
