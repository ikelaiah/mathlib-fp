"""Check the evidence used to select the 2.35 Double substitution path."""
from contextlib import redirect_stdout
import csv
import io
from pathlib import Path
import sys
import tempfile
import unittest

BENCH = Path(__file__).resolve().parents[1] / "benchmarks"
sys.path.insert(0, str(BENCH))
from repeated_solves import CASES, analyze


def panel(host, stage):
    return BENCH / f"repeated-solves-{host}-{stage}-2.35.csv"


class RepeatedSolveStudyTest(unittest.TestCase):
    def setUp(self):
        with panel("linux", "integrated").open(newline="") as f:
            self.rows = list(csv.reader(f))

    def check(self, rows):
        with tempfile.TemporaryDirectory() as d:
            path = Path(d) / "panel.csv"
            with path.open("w", newline="") as f:
                csv.writer(f).writerows(rows)
            with redirect_stdout(io.StringIO()):
                return analyze(path)

    def test_both_hosts(self):
        for stage in ("prototype", "integrated"):
            with redirect_stdout(io.StringIO()):
                wins = analyze(panel("linux", stage)) & analyze(panel("win64", stage))
            self.assertEqual({case[0] for case in wins}, {"LU", "Cholesky"})

    def test_complete_rows(self):
        for rows in (self.rows[:-1], self.rows + [self.rows[1]]):
            with self.assertRaises(ValueError):
                self.check(rows)

    def test_reject_bad_measurements(self):
        for column, bad in [(8, "1e-9"), (9, "1"), (10, "nan"), (11, "0"), (12, "inf")]:
            rows = [r.copy() for r in self.rows]
            rows[1][column] = bad
            with self.assertRaises(ValueError):
                self.check(rows)

    def test_memory_guard(self):
        for column in (6, 7):
            rows = [r.copy() for r in self.rows]
            row = next(r for r in rows if r[4:6] == ["retained", "trial"])
            row[column] = str(int(row[column]) + 100000)
            with self.assertRaises(ValueError):
                self.check(rows)

    def test_speedups_must_coincide(self):
        # Two winning processes in each phase, but only one wins both.
        for row in self.rows[1:]:
            if row[1:4] != ["LU", "32", "1"] or row[4] not in ("batch", "retained"):
                continue
            lose = (row[0], row[4]) in {("1", "retained"), ("3", "batch")}
            row[10:] = ["10" if row[5] == "control" or lose else "5"] * 5
        self.assertNotIn(CASES[0], self.check(self.rows))


if __name__ == "__main__":
    unittest.main()
