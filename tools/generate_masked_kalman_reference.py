"""Generate independent masked Kalman fixtures by conditioning joint Gaussians."""

import argparse
from decimal import Decimal, localcontext
from fractions import Fraction
from pathlib import Path

OUTPUT = Path(__file__).resolve().parents[1] / "tests" / "MaskedKalmanFixtures.inc"
PI = Decimal(
    "3.141592653589793238462643383279502884197169399375105820974944592307816406286"
)
# Dyadic inputs are represented exactly by both Fraction and Pascal Double.
A = [[1, 0.5], [0, 1]]
H = [[1, 0], [0, 1], [1, -0.5]]
Q = [[0.0625, 0.015625], [0.015625, 0.03125]]
R = [[0.5, 0.0625, -0.125], [0.0625, 0.25, 0.03125], [-0.125, 0.03125, 0.375]]
MEAN = [2, 0.5]
P = [[1, 0.25], [0.25, 0.5]]
# In channel order. Masked entries carry deliberately implausible readings.
ROWS = [
    ("111", [2.5, 0.75, 2]),
    ("101", [3, -90, 2.125]),
    ("010", [99, 0.625, -80]),
    ("110", [3.5, 0.875, 72]),
    ("001", [81, 50, 3.75]),
    ("011", [-90, 1.25, 4.25]),
    ("100", [5.625, 45, 68]),
    ("000", [100, -100, 40]),
    ("000", [-80, 61, 77]),
    ("111", [8.5, 2, 7.5]),
]
DIRECT = [("101", [2.125, 90, 1.625])]


def dot(left, right):
    return sum(a * b for a, b in zip(left, right, strict=True))


class Joint:
    """Prior moments of all states and readings, before any conditioning."""

    def __init__(self, mean, covariance):
        self.mean = list(map(Fraction, mean))
        self.cov = [list(map(Fraction, row)) for row in covariance]

    def append(self, source, transform, noise):
        """Append transform * source + independent noise, retaining all cross-terms."""
        start = len(self.mean)
        means = [self.mean[i] for i in source]
        cross = []
        for row in transform:
            weights = list(map(Fraction, row))
            self.mean.append(dot(weights, means))
            cross.append([dot(weights, [col[i] for i in source]) for col in self.cov])
        for old, extra in zip(self.cov, zip(*cross), strict=True):
            old.extend(extra)
        for i, row in enumerate(cross):
            projected = [row[j] for j in source]
            block = [
                dot(projected, map(Fraction, weights)) + Fraction(noise[i][j])
                for j, weights in enumerate(transform)
            ]
            self.cov.append(row + block)
        return list(range(start, len(self.mean)))

    def condition(self, observed, values, target):
        """Eliminate the observed prefix of the joint covariance over the rationals.

        The trailing Schur complement gives conditional covariance. Eliminating
        the residual column in parallel gives the mean shift and joint density.
        """
        order = observed + target
        n = len(observed)
        work = [[self.cov[i][j] for j in order] for i in order]
        rhs = [
            Fraction(y) - self.mean[i] for i, y in zip(observed, values, strict=True)
        ]
        rhs.extend([Fraction(0)] * len(target))
        det, quadratic = Fraction(1), Fraction(0)
        for k in range(n):
            pivot = work[k][k]
            if pivot <= 0:
                raise ValueError("singular observation history")
            det *= pivot
            quadratic += rhs[k] ** 2 / pivot
            for i in range(k + 1, len(order)):
                scale = work[i][k] / pivot
                rhs[i] -= scale * rhs[k]
                for j in range(k + 1, len(order)):
                    work[i][j] -= scale * work[k][j]
        mean = [self.mean[j] - rhs[n + i] for i, j in enumerate(target)]
        cov = [row[n:] for row in work[n:]]
        log_density = -(n * (2 * PI).ln() + decimal(det).ln() + decimal(quadratic)) / 2
        return mean, cov, log_density


def decimal(value):
    return Decimal(value.numerator) / Decimal(value.denominator)


def flatten(matrix):
    return [value for row in matrix for value in row]


def reference(rows, predict=True):
    joint = Joint(MEAN, P)
    state = list(range(len(MEAN)))
    observed, values = [], []
    for mask, readings in rows:
        if predict:
            state = joint.append(state, A, Q)
        sensors = joint.append(state, H, R)
        active = [i for i, flag in enumerate(mask) if flag == "1"]
        ids = [sensors[i] for i in active]
        predicted, innovation_cov, before = joint.condition(observed, values, ids)
        selected = [readings[i] for i in active]
        innovations = [
            y - mu for y, mu in zip(map(Fraction, selected), predicted, strict=True)
        ]
        observed.extend(ids)
        values.extend(selected)
        mean, cov, after = joint.condition(observed, values, state)
        yield {
            "Mask": [flag == "1" for flag in mask],
            "Measurement": readings,
            "Count": len(active),
            "Indices": active,
            "Mean": mean,
            "Covariance": flatten(cov),
            "Innovation": innovations,
            "InnovationCovariance": flatten(innovation_cov),
            "LogLikelihood": after - before,
            "Cumulative": after,
        }


def numbers(values):
    return ", ".join(repr(float(value)) for value in values)


def generate():
    lines = [
        "{ Generated by tools/generate_masked_kalman_reference.py. Row-major,",
        "  active diagnostics packed first. Ignore padding beyond Count or Count^2. }",
        "type",
        "  TMaskedKalmanReference = record",
        "    Mask: array[0..2] of Boolean;",
        "    Measurement: array[0..2] of Double;",
        "    Count: Integer;",
        "    Indices: array[0..2] of Integer;",
        "    Mean: array[0..1] of Double;",
        "    Covariance: array[0..3] of Double;",
        "    Innovation: array[0..2] of Double;",
        "    InnovationCovariance: array[0..8] of Double;",
        "    LogLikelihood, Cumulative: Double;",
        "  end;",
        "const",
    ]
    for name, matrix in [
        ("Transition", A),
        ("Observation", H),
        ("ProcessNoise", Q),
        ("MeasurementNoise", R),
        ("InitialMean", [MEAN]),
        ("InitialCovariance", P),
    ]:
        data = flatten(matrix)
        lines.append(
            f"  MK{name}: array[0..{len(data) - 1}] of Double = ({numbers(data)});"
        )

    with localcontext() as ctx:
        ctx.prec = 70
        for name, rows, predict in [
            ("Dropout", ROWS, True),
            ("Complete", [("111", y) for _, y in ROWS], True),
            ("Direct", DIRECT, False),
        ]:
            lines.append(
                f"  MK{name}: array[0..{len(rows) - 1}] of TMaskedKalmanReference = ("
            )
            for i, step in enumerate(reference(rows, predict)):
                fields = []
                for key, value in step.items():
                    if key == "Mask":
                        text = "(" + ", ".join(map(str, value)) + ")"
                    elif key == "Indices":
                        text = (
                            "("
                            + ", ".join(map(str, value + [-1] * (3 - len(value))))
                            + ")"
                        )
                    elif isinstance(value, list):
                        width = {"Innovation": 3, "InnovationCovariance": 9}.get(
                            key, len(value)
                        )
                        text = "(" + numbers(value + [0] * (width - len(value))) + ")"
                    else:
                        text = str(value) if key == "Count" else repr(float(value))
                    fields.append(f"{key}: {text}")
                lines.append(
                    "    ("
                    + ";\n     ".join(fields)
                    + ("));" if i == len(rows) - 1 else "),")
                )
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    data = generate()
    if parser.parse_args().check:
        if not OUTPUT.is_file() or OUTPUT.read_text(encoding="utf-8") != data:
            raise SystemExit("Stale or missing masked Kalman fixture")
        print("Masked Kalman fixture matches independent joint conditioning.")
    else:
        OUTPUT.write_bytes(data.encode("utf-8"))
