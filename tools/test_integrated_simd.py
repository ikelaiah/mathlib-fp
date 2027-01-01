"""Check integrated measurement coverage and per-process decision rules."""

import contextlib
import io
from pathlib import Path
import sys
import unittest

BENCHMARKS = Path(__file__).resolve().parents[1] / "benchmarks"
sys.path.insert(0, str(BENCHMARKS))
from run_integrated_simd import BUILDS, RUNS, SAMPLES, SHAPES, summarize


def measurements():
    for build in BUILDS:
        for run in RUNS:
            for shape in SHAPES:
                workers = 2 if shape == "64x64x64" else 4
                for sample in SAMPLES:
                    blocked = 120 if build == "default" else 100
                    yield f"API,{build},{run},{shape},{sample},{workers},{blocked},100,70,110"


class IntegratedEvidenceTest(unittest.TestCase):
    def check_rows(self, rows):
        with contextlib.redirect_stdout(io.StringIO()):
            return summarize(rows)

    def test_captured_results(self):
        for host in ("win64", "linux"):
            data = BENCHMARKS / f"simd-integrated-{host}-2.19.csv"
            self.assertTrue(self.check_rows(data.read_text(encoding="ascii").splitlines()))

    def test_avx2_public_products(self):
        for host in ("win64", "linux", "local"):
            data = BENCHMARKS / f"avx2-integrated-{host}-2.33.csv"
            with contextlib.redirect_stdout(io.StringIO()):
                self.assertTrue(summarize(data.read_text(encoding="ascii").splitlines(),
                                          ("sse2", "avx2")))

    def test_rejects_incomplete_duplicate_nonfinite_and_wrong_worker_count(self):
        rows = list(measurements())
        for invalid in (rows[1:], rows + rows[:1],
                        [rows[0].replace(",120,", ",nan,"), *rows[1:]],
                        [rows[0].replace(",2,120,", ",4,120,"), *rows[1:]]):
            with self.assertRaises(ValueError):
                self.check_rows(invalid)

    def test_requires_square_and_same_rectangle_in_every_run(self):
        rows = list(measurements())
        self.assertTrue(self.check_rows(rows))
        # Lose one rectangle in run 1. The other still qualifies.
        rows = [r.replace(",120,", ",119,") if r.startswith("API,default,1,512x")
                else r for r in rows]
        self.assertTrue(self.check_rows(rows))
        # Losing the other in run 2 leaves no common rectangle.
        rows = [r.replace(",110", ",109") if r.startswith("API,sse2,2,128x")
                else r for r in rows]
        self.assertFalse(self.check_rows(rows))
        self.assertFalse(self.check_rows(
            r.replace(",110", ",109") if r.startswith("API,sse2,3,256x") else r
            for r in measurements()))


if __name__ == "__main__":
    unittest.main()
