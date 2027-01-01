"""Check the 2.33 prototype decision against paired and incomplete panels."""
import contextlib
import io
from pathlib import Path
import sys
import tempfile
import unittest

BENCHMARKS = Path(__file__).resolve().parents[1] / "benchmarks"
sys.path.insert(0, str(BENCHMARKS))
from avx2_study import RUNS, SHAPES, timing_gate


def samples(miss=None):
    rows = []
    for shape in SHAPES:
        for run in RUNS:
            for sample in range(8):
                # A slow first call must not count in the paired median.
                quad = 200 if sample == 0 else 10
                if (shape, run) == miss and 1 <= sample <= 4:
                    quad = 11
                rows.append(f"AVX,{run},{shape},{sample},1,40,30,12,{quad}")
    return rows


class TimingGateTest(unittest.TestCase):
    def check(self, *panels):
        with tempfile.TemporaryDirectory() as work, contextlib.redirect_stdout(io.StringIO()):
            paths = []
            for i, rows in enumerate(panels):
                path = Path(work) / f"panel{i}.csv"
                path.write_text("\n".join(rows), encoding="ascii")
                paths.append(path)
            return timing_gate(paths)

    def test_captured_panels(self):
        paths = [BENCHMARKS / f"avx2-{host}-2.33.csv" for host in ("linux", "win64")]
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertTrue(timing_gate(paths))

    def test_threshold_and_square(self):
        self.assertTrue(self.check(samples()))
        self.assertFalse(self.check(samples((SHAPES[2], 3))))

    def test_common_rectangle(self):
        a = samples((SHAPES[3], 2))
        b = samples((SHAPES[4], 1))
        self.assertTrue(self.check(a))
        self.assertTrue(self.check(b))
        self.assertFalse(self.check(a, b))

    def test_bad_panels(self):
        data = samples()
        for bad in (data[1:], data + data[:1], ["AVX,1,64x64x64,0,1,2,3,4,nan"] + data[1:]):
            with self.assertRaises(ValueError):
                self.check(bad)

    def test_paired_ratios(self):
        # Ratio of medians is 1.20, but four of seven paired ratios are 1.
        rows = samples()
        for i, (sse, quad) in enumerate(((1, 1), (2, 2), (3, 3), (12, 12),
                                        (20, 10), (22, 11), (24, 12)), 1):
            key = f"AVX,1,{SHAPES[2]},{i},"
            index = next(j for j, row in enumerate(rows) if row.startswith(key))
            rows[index] = key + f"1,40,30,{sse},{quad}"
        self.assertFalse(self.check(rows))


if __name__ == "__main__":
    unittest.main()
