"""Check the decision rule for the 2.34 worker experiment."""
import itertools
from pathlib import Path
import sys
import unittest

BENCHMARKS = Path(__file__).resolve().parents[1] / "benchmarks"
sys.path.insert(0, str(BENCHMARKS))
from worker_study import BUILDS, COUNTS, SHAPES, instrument, validate
from summarize_workers import metrics, qualifying, read_panel, repay


class WorkerStudyTest(unittest.TestCase):
    def test_pairing_and_first_call(self):
        # Four of seven pairs win despite the slow setup and first call.
        warm = [[20, 20, 10]] * 4 + [[1, 1, 10]] * 3
        result = metrics([[1, 1, 500, 20, 50], *warm])
        self.assertTrue(result["passes"])
        self.assertEqual(result["fresh_gain"], 2)
        self.assertEqual(result["calls_vs_fresh"], 58)
        self.assertEqual(result["products_per_s"], 100)

    def test_pair_before_taking_median(self):
        # Four 2x wins, but the ratio of independent medians is only 0.2.
        warm = [[2, 2, 1]] * 3 + [[20, 20, 10]] + [[1, 1, 10]] * 3
        result = metrics([[1, 1, 1, 0, 0], *warm])
        self.assertEqual(result["serial_gain"], 2)
        self.assertEqual(result["serial_ms"] / result["reused_ms"], 0.2)
        self.assertIsNone(result["calls_vs_serial"])

    def test_both_baselines_in_same_process(self):
        def sample(serial, fresh):
            return metrics([[10, 10, 10, 1, 2]] + [[serial, fresh, 10]] * 7)

        case = ("avx2", "128x128x128", 4, 4)
        panel = [((*case, 1), sample(11, 12)), ((*case, 2), sample(10, 12)),
                 ((*case, 3), sample(11, 11))]
        self.assertEqual(qualifying(panel), set())
        panel[-1] = ((*case, 3), sample(10.5, 11.5))
        self.assertEqual(qualifying(panel), {case})
        self.assertTrue(sample(8, 12)["slow_vs_serial"])

    def test_break_even(self):
        self.assertEqual(repay(-5, 2), 1)
        self.assertEqual(repay(8, 2), 5)
        self.assertEqual(repay(9, 2), 6)
        self.assertIsNone(repay(8, 0))
        self.assertIsNone(repay(8, -1))

    def test_panel_integrity(self):
        rows = []
        for build, run, shape, count, index in itertools.product(
                BUILDS, range(1, 4), SHAPES, COUNTS, range(8)):
            active = {"32x32x32": 1, "64x64x64": min(2, count)}.get(shape, count)
            rows.append([build, run, shape, count, active, index, "1", "2", "3",
                         *(["", ""] if index else ["4", "5"])])
        validate(rows)
        for broken in (rows[1:], rows + rows[:1]):
            with self.assertRaises(ValueError):
                validate(broken)
        for column, value in [(4, 8), (6, "nan"), (7, "-1"), (8, "0"), (9, "")]:
            with self.subTest(column=column), self.assertRaises(ValueError):
                first = rows[0].copy()
                first[column] = value
                validate([first, *rows[1:]])

    def test_published_panel_decision(self):
        panels = {}
        for host, repeat in itertools.product(("linux", "win64", "local"), ("", "-repeat")):
            path = BENCHMARKS / f"workers-{host}{repeat}-2.34.csv"
            panels[host + repeat] = qualifying(read_panel(path))
        common = set.intersection(*(panel for host, panel in panels.items()
                                    if not host.startswith("local")))
        self.assertEqual(common, {("avx2", "127x129x65", 8, 8),
                                  ("avx2", "128x128x128", 8, 8)})
        self.assertFalse(panels["local"] & panels["local-repeat"])

    def test_reject_ambiguous_hook(self):
        with self.assertRaises(ValueError):
            instrument("implementation\nimplementation\n")


if __name__ == "__main__":
    unittest.main()
