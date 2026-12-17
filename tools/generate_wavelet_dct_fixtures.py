#!/usr/bin/env python3
"""Generate tests/WaveletDCTFixtures.inc and verify the 2.18 evidence table.

Run with --check to verify the committed include without rewriting it.
Only the Python standard library is required.
"""
import argparse
from dataclasses import dataclass
from decimal import Decimal as D, ROUND_DOWN, localcontext
from functools import cache
from math import comb
from pathlib import Path
from random import Random

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "tests/WaveletDCTFixtures.inc"
PI = D("3.141592653589793238462643383279502884197169399375105820974944592307816406286208998628034825342117068")
FAMILIES = {1: "Haar", 2: "Db2", 4: "Db4", 8: "Db8"}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def cosine(x):
    x %= 2 * PI
    if x > PI:
        x -= 2 * PI
    term = total = D(1)
    for i in range(2, 200, 2):
        term *= -x * x / (i * (i - 1))
        total += term
        if abs(term) < D("1e-92"):
            return total
    raise ArithmeticError("cosine series failed to converge")


@dataclass(frozen=True)
class Complex:
    """Decimal complex arithmetic for spectral factorization."""
    re: D
    im: D = D(0)

    def __add__(self, other):
        return Complex(self.re + other.re, self.im + other.im)

    def __sub__(self, other):
        return Complex(self.re - other.re, self.im - other.im)

    def __mul__(self, other):
        return Complex(self.re * other.re - self.im * other.im,
                       self.re * other.im + self.im * other.re)

    def norm2(self):
        return self.re ** 2 + self.im ** 2

    def inverse(self):
        square = self.norm2()
        return Complex(self.re / square, -self.im / square)

    def sqrt(self):
        radius = self.norm2().sqrt()
        real = ((radius + self.re) / 2).sqrt()
        if real:
            return Complex(real, self.im / (2 * real))
        return Complex(D(0), radius.sqrt())


ONE = Complex(D(1))


def spectral_roots(p):
    # Durand-Kerner on P(y) = sum C(p-1+j,j) y^j, in monic form.
    if p == 1:
        return []
    leading = comb(2 * p - 2, p - 1)
    coefficients = [Complex(D(comb(p - 1 + j, j)) / leading)
                    for j in reversed(range(p - 1))]
    angles = [PI * (2 * j + 1) / (p - 1) for j in range(p - 1)]
    roots = [Complex(cosine(a), cosine(PI / 2 - a)) for a in angles]
    for _ in range(100):
        updated = []
        for i, z in enumerate(roots):
            value = divisor = ONE
            for c in coefficients:
                value = value * z + c
            for j, w in enumerate(roots):
                if i != j:
                    divisor = divisor * (z - w)
            updated.append(z - value * divisor.inverse())
        if max((z - w).norm2() for z, w in zip(roots, updated)) < D("1e-166"):
            return updated
        roots = updated
    raise ArithmeticError(f"db{p} roots failed to converge")


def filters(p):
    # Start with (z+1)^p. For each y, choose the inner root of
    # z + 1/z = 2 - 4y, then normalize the resulting polynomial at z=1.
    poly = [Complex(D(comb(p, j))) for j in range(p + 1)]
    zero = Complex(D(0))
    for y in spectral_roots(p):
        a = ONE - y - y
        b = (a * a - ONE).sqrt()
        root = min((a + b, a - b), key=Complex.norm2)
        require(root.norm2() < 1, f"db{p} phase")
        poly = [u - root * v for u, v in zip(poly + [zero], [zero] + poly)]
    require(max(abs(c.im) for c in poly) < D("1e-80"), f"db{p} imaginary residue")
    scale = D(2).sqrt() / sum(c.re for c in poly)
    h = [c.re * scale for c in poly]
    g = [(-1)**j * c for j, c in enumerate(reversed(h))]
    for shift in range(0, 2 * p, 2):
        dot = sum(x * y for x, y in zip(h, h[shift:]))
        require(abs(dot - int(shift == 0)) < D("1e-80"), f"db{p} shift {shift}")
    for degree in range(p):
        moment = sum(c * (j ** degree) for j, c in enumerate(g))
        require(abs(moment) < D("1e-72"), f"db{p} moment {degree}")
    return h, g


def check_tables(banks):
    source = Path(__file__).with_name("daubechies_reference.txt")
    table = [D(s) for s in source.read_text().splitlines() if s and not s.startswith("#")]
    taps = [x for h, _ in banks.values() for x in h]
    for i, (x, printed) in enumerate(zip(taps, table, strict=True)):
        # Hatano's table truncates toward zero at 61 significant digits.
        require(x.quantize(printed, rounding=ROUND_DOWN) == printed and float(x) == float(printed),
                f"published tap {i}: {x} vs {printed}")


@cache
def cosine_table(n):
    quarter = [cosine(PI * j / (2 * n)) for j in range(n)] + [D(0)]
    half = quarter + [-v for v in quarter[-2::-1]]
    return half + half[-2:0:-1]


def dct(x, inverse=False, ortho=True):
    n = len(x)
    table = cosine_table(n)
    dc = D(1) / D(n).sqrt() if ortho else D(1)
    ac = (D(2) / n).sqrt() if ortho else D(2)
    if inverse:
        weighted = [dc * x[0]] + [ac * v for v in x[1:]]
        return [sum(v * table[(k * (2*j + 1)) % (4*n)] for k, v in enumerate(weighted))
                for j in range(n)]
    return [(dc if ortho and k == 0 else ac) *
            sum(v * table[(k * (2*j + 1)) % (4*n)] for j, v in enumerate(x))
            for k in range(n)]


def wavelet(x, bank, levels, inverse=False):
    result = x.copy()
    for level in (reversed(range(levels)) if inverse else range(levels)):
        size = len(x) >> level
        out = [D(0)] * size
        for band, taps in enumerate(bank):
            for k in range(size // 2):
                row = band * (size // 2) + k
                for j, tap in enumerate(taps):
                    col = (2*k + j) % size
                    if inverse:
                        out[col] += tap * result[row]
                    else:
                        out[row] += tap * result[col]
        result[:size] = out
    return result


def check_pair(x, transform, factor=1):
    y = transform(x, False)
    restored = transform(y, True)
    require(max(abs(a * factor - b) for a, b in zip(x, restored)) < D("1e-78"),
            "round trip failed")
    if factor == 1:
        require(abs(sum(v*v for v in x) - sum(v*v for v in y)) < D("1e-77"),
                "energy changed")
    return y


def evidence(banks):
    spec = (ROOT / "tasks/spec-2.18.md").read_text(encoding="utf-8").splitlines()
    times = [D(i) / 1024 for i in range(1024)]
    doppler = [(t * (1-t)).sqrt() * cosine(PI/2 - D("2.1")*PI/(t+D(".05"))) for t in times]
    heavisine = [4*cosine(PI/2 - 4*PI*t) - (1 if t > D(".3") else -1)
                 - (1 if t < D(".72") else -1) for t in times]
    for name, x in (("Doppler", doppler), ("HeaviSine", heavisine)):
        errors = []
        for p in (*banks, None):
            def transform(values, inverse):
                if p is None:
                    return dct(values, inverse)
                return wavelet(values, banks[p], 10 if p == 1 else 6, inverse)

            y = transform(x, False)
            for i in sorted(range(len(y)), key=lambda i: -abs(y[i]))[64:]:
                y[i] = D(0)
            restored = transform(y, True)
            error = sum((a-b)**2 for a, b in zip(x, restored)) / sum(v*v for v in x)
            errors.append(f"{error.sqrt():.6f}")
        row = "| " + " | ".join([name] + errors) + " |"
        print(row)
        require(row in spec, "compression evidence differs from spec")


def generate():
    banks = {p: filters(p) for p in FAMILIES}
    check_tables(banks)
    lines = ["{ Generated by tools/generate_wavelet_dct_fixtures.py, Decimal precision 90. }",
             "const"]

    def emit(name, values):
        lines.append(f"  {name}: array[0..{len(values)-1}] of Double = (")
        # Extra digits avoid double rounding of shortest decimals via FPC Extended.
        lines.append("    " + ",\n    ".join(f"{float(v):.20e}" for v in values) + ");")

    for p, (h, g) in banks.items():
        emit(FAMILIES[p] + "FixtureLow", h)
        emit(FAMILIES[p] + "FixtureHigh", g)

    # Exact dyadic inputs give identical samples in Pascal and Decimal.
    # Use the same input as arbitrary coefficients for independent inverse cases.
    rng = Random(218)
    for n in (1, 2, 3, 7, 8, 31, 64, 97, 1009):
        x = [D(rng.randrange(-1024, 1024)) / 512 for _ in range(n)]
        prefix = f"DCTFixture{n}"
        emit(prefix + "Input", x)
        for ortho in (True, False):
            suffix = "Ortho" if ortho else "None"
            y = check_pair(x, lambda v, inv: dct(v, inv, ortho), 1 if ortho else 2*n)
            emit(prefix + "II" + suffix, y)
            emit(prefix + "III" + suffix, dct(x, True, ortho))

    for n in (2, 4, 8, 48, 96, 1024):
        x = [D(rng.randrange(-1024, 1024)) / 512 for _ in range(n)]
        emit(f"WaveletFixture{n}Input", x)
        for p, bank in banks.items():
            for depth in sorted({1, (n & -n).bit_length() - 1}):
                prefix = f"{FAMILIES[p]}Fixture{n}L{depth}"
                y = check_pair(x, lambda v, inv: wavelet(v, bank, depth, inv))
                emit(prefix + "Analysis", y)
                emit(prefix + "Synthesis", wavelet(x, bank, depth, True))
    evidence(banks)
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    with localcontext() as context:
        context.prec = 90
        check = parser.parse_args().check
        content = generate()
        if check:
            require(OUTPUT.read_text(encoding="ascii") == content, f"stale {OUTPUT}")
        else:
            OUTPUT.write_text(content, encoding="ascii", newline="\n")
