"""Analytic and structural checks for the independent smoothing oracle."""

import unittest
from fractions import Fraction as F
from itertools import product

from generate_kalman_smoothing_reference import CASES, generate, smooth
from generate_masked_kalman_reference import ROWS, flatten, reference


class SmoothingReferenceTests(unittest.TestCase):
    def test_two_step_random_walk(self):
        # x0 = 0, independent unit process and measurement variances.
        # Var(x1) = 1, Var(x2) = 2, Cov(x1,x2) = 1. Only y2 = 3 is known.
        rows = [("0", [None]), ("1", [3])]
        result = smooth(rows, [0], [[0]], [[1]], [[1]], [[1]], [[1]])
        self.assertEqual(result, [([1], [[F(2, 3)]]), ([2], [[F(2, 3)]])])

    def test_empty_and_first_prediction(self):
        self.assertEqual(smooth([]), [])
        self.assertEqual(
            smooth([("000", [None] * 3)]),
            [([F(9, 4), F(1, 2)], [[F(23, 16), F(33, 64)], [F(33, 64), F(17, 32)]])],
        )

    def test_terminal_matches_prefix_conditioning(self):
        for name, rows in CASES.items():
            with self.subTest(case=name):
                filtered = list(reference(rows))[-1]
                mean, covariance = smooth(rows)[-1]
                self.assertEqual(mean, filtered["Mean"])
                self.assertEqual(flatten(covariance), filtered["Covariance"])

    def test_gaps_and_recovery(self):
        self.assertEqual(
            {m for m, _ in ROWS}, {"".join(p) for p in product("01", repeat=3)}
        )
        hidden = [
            (m, [y if f == "1" else None for f, y in zip(m, row, strict=True)])
            for m, row in ROWS
        ]
        result = smooth(ROWS)
        self.assertEqual(result, smooth(hidden))
        prefix = smooth(ROWS[:-1])
        for k, (mask, _) in enumerate(ROWS):
            if mask == "000":
                self.assertNotEqual(result[k][0][0], prefix[k][0][0])
                self.assertLess(result[k][1][0][0], prefix[k][1][0][0])

    def test_no_observations(self):
        rows = CASES["Absent"]
        for (mean, cov), prediction in zip(smooth(rows), reference(rows), strict=True):
            self.assertEqual(mean, prediction["Mean"])
            self.assertEqual(flatten(cov), prediction["Covariance"])

    def test_reproducible(self):
        self.assertEqual(generate(), generate())


if __name__ == "__main__":
    unittest.main()
