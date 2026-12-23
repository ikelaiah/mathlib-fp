"""Analytic checks on the offline joint Gaussian reference calculation."""

import math
import unittest
from fractions import Fraction as F
from itertools import product

from generate_masked_kalman_reference import DIRECT, ROWS, Joint, reference


class MaskedReferenceTests(unittest.TestCase):
    def test_repeated_observations_of_one_constant(self):
        # Unit prior and two independent unit-variance readings of a constant.
        joint = Joint([0], [[1]])
        first = joint.append([0], [[1]], [[1]])
        second = joint.append([0], [[1]], [[1]])
        mean, cov, logp = joint.condition(first + second, [1, 2], [0])
        self.assertEqual(mean, [1])
        self.assertEqual(cov, [[F(1, 3)]])
        # The observations have covariance [[2, 1], [1, 2]].
        self.assertAlmostEqual(
            float(logp), -math.log(2 * math.pi) - math.log(3) / 2 - 1, 14
        )

    def test_noncontiguous_correlated_pair(self):
        row = next(reference(DIRECT, predict=False))
        self.assertEqual(row["Indices"], [0, 2])
        self.assertEqual(row["Innovation"], [F(1, 8), F(-1, 8)])
        self.assertEqual(
            row["InnovationCovariance"], [F(3, 2), F(3, 4), F(3, 4), F(5, 4)]
        )
        self.assertEqual(row["Mean"], [F(673, 336), F(23, 42)])
        self.assertEqual(
            row["Covariance"], [F(29, 168), F(23, 168), F(23, 168), F(37, 84)]
        )
        logp = -math.log(2 * math.pi) - (math.log(21 / 16) + 17 / 336) / 2
        self.assertAlmostEqual(float(row["LogLikelihood"]), logp, 14)

    def test_first_missing_row(self):
        row = next(reference([("000", [None] * 3)]))
        self.assertEqual(row["Mean"], [F(9, 4), F(1, 2)])
        self.assertEqual(
            row["Covariance"], [F(23, 16), F(33, 64), F(33, 64), F(17, 32)]
        )
        self.assertEqual(row["Innovation"], [])
        self.assertEqual(row["InnovationCovariance"], [])
        self.assertEqual(row["LogLikelihood"], 0)

    def test_all_masks_and_hidden_readings(self):
        self.assertEqual(
            {tuple(mask) for mask, _ in ROWS}, set(product("01", repeat=3))
        )
        hidden = [
            (
                mask,
                [
                    y if flag == "1" else None
                    for flag, y in zip(mask, readings, strict=True)
                ],
            )
            for mask, readings in ROWS
        ]
        for expected, actual in zip(reference(ROWS), reference(hidden), strict=True):
            expected.pop("Measurement")
            actual.pop("Measurement")
            self.assertEqual(expected, actual)

    def test_singular_observation_history(self):
        joint = Joint([0], [[1]])
        with self.assertRaises(ValueError):
            joint.condition([0, 0], [1, 1], [])


if __name__ == "__main__":
    unittest.main()
