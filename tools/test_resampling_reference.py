"""Analytical checks for the Phase 1 zero-insertion reference."""

import unittest
from decimal import Decimal as D, getcontext, setcontext

from generate_resampling_reference import design, reference, sin_pi


class ResamplingReferenceTests(unittest.TestCase):
    def setUp(self):
        self.addCleanup(setcontext, getcontext().copy())
        getcontext().prec = 48
        design.cache_clear()
        self.addCleanup(design.cache_clear)

    def test_quadrants(self):
        for n, value in ((0, 0), (1, ".5"), (3, 1), (5, ".5"), (6, 0),
                         (7, "-.5"), (-3, -1), (15, 1)):
            self.assertLess(abs(sin_pi(n, 6) - D(value)), D("1e-44"))

    def test_symmetry_dc_and_sinc_zero(self):
        for r in (2, 3, 4, 147, 160, 512):
            h = design(r)
            self.assertEqual(len(h), 32*r + 1)
            self.assertEqual(h, h[::-1])
            self.assertLess(abs(sum(h) - 1), D("1e-44"))
            self.assertEqual(h[16*r + 8*r], 0)

    def test_identity_and_empty(self):
        x = [D(-1), D(".25"), D(1)]
        self.assertEqual(reference(x, 512, 512), ((D(1),), 3, x))
        self.assertEqual(reference([], 2, 3)[1:], (0, []))

    def test_impulse_and_tail(self):
        h, count, y = reference([D(1)], 3, 2)
        self.assertEqual(count, 2)
        self.assertEqual(len(y), 49)
        self.assertEqual(y, [3*t for t in h[::2]])
        # At 5/3 the delay is 80/3 output periods. An impulse at input 2
        # places the center at (80 + 2*5)/3 = 30 exactly.
        h, _, y = reference([D(0), D(0), D(1)], 5, 3)
        self.assertEqual(y[30], 5*h[80])
        self.assertEqual(y.index(max(y)), 30)

    def test_reduction_and_counts(self):
        x = [D(1), D(-1), D(".25")]
        self.assertEqual(reference(x, 2, 3), reference(x, 1024, 1536))
        h, count, y = reference([D(0)] * 4801, 2, 3)
        self.assertEqual((len(h), count, len(y)), (97, 3201, 3233))


if __name__ == "__main__":
    unittest.main()
