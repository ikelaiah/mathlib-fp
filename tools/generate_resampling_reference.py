"""Phase 1 oracle. Decimal taps and literal upsample/convolve/decimate.

Derived from the equations in tasks/spec-2.23.md. No compiled library,
polyphase indexing or platform trigonometry is used for the fixtures.
"""
import argparse
import hashlib
import math
from decimal import Decimal as D, localcontext
from functools import lru_cache
from pathlib import Path

PI = D("3.14159265358979323846264338327950288419716939937510582097494")


def sin_pi(n, d):
    """Evaluate sin(pi*n/d) with exact quadrant reduction."""
    n %= 2 * d
    if n > d:
        return -sin_pi(2 * d - n, d)
    n = min(n, d - n)
    x = PI * n / d
    term = total = x
    k = 0
    while term:
        k += 2
        term *= -x * x / (k * (k + 1))
        new = total + term
        if new == total:
            break
        total = new
    return total


@lru_cache(None)
def design(r):
    if r == 1:
        return (D(1),)
    half = 16 * r
    center = D(7) / (8 * r)
    right = []
    for k in range(1, half + 1):
        window = D(".54") + D(".46") * sin_pi(half - 2*k, 2*half)
        right.append(window * sin_pi(7*k, 8*r) / (PI * k))
    taps = right[::-1] + [center] + right
    gain = sum(taps)
    return tuple(t / gain for t in taps)


def reference(x, up, down):
    divisor = math.gcd(up, down)
    p, q = up // divisor, down // divisor
    taps = design(max(p, q))
    if not x:
        return taps, 0, []
    expanded = [D(0)] * (p * (len(x) - 1) + 1)
    expanded[::p] = x
    full = [D(0)] * (len(expanded) + len(taps) - 1)
    for start, value in enumerate(expanded):
        if value:
            for j, h in enumerate(taps):
                full[start+j] += value * p * h
    return taps, len(range(0, len(x) * p, q)), full[::q]


def cases():
    data = [D((i*i*13 + i*7 + 3) % 31 - 15) / 16 for i in range(43)]
    for up, down in [(1, 1), (2, 3), (6, 9), (3, 2), (1, 4), (4, 1),
                     (147, 160), (160, 147), (512, 511), (511, 512),
                     (1, 512), (512, 1), (1024, 1536)]:
        yield up, down, data if up != 512 or down != 1 else data[:5]
    for up, down in [(2, 3), (3, 2), (5, 3), (1, 4), (4, 1)]:
        yield up, down, []
        yield up, down, [D(1)]
        for index in range(7):
            yield up, down, [D(j == index) for j in range(7)]
    # Cover every relative phase for the longer audio ratios.
    for up, down in [(147, 160), (160, 147)]:
        yield up, down, data * 5


def generate():
    with localcontext() as ctx:
        ctx.prec = 48
        design.cache_clear()
        corpus = list(cases())
        lines = [str(len(corpus))]
        for up, down, x in corpus:
            taps, count, y = reference(x, up, down)
            lines.append(f"{up} {down} {len(x)} {len(taps)} {count} {len(y)}")
            for values in (x, taps, y):
                lines.extend(format(float(v), ".17g") for v in values)
        return ("\n".join(lines) + "\n").encode("ascii")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("path", type=Path)
    args = parser.parse_args()
    payload = generate()
    args.path.write_bytes(payload)
    print(hashlib.sha256(payload).hexdigest(), args.path)
