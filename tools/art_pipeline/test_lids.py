# Tests for lids.py: the painted lid covers the eye, stays inside its box, and is
# lighter than the open eye, or nobody sees the blink.
import unittest

import numpy as np

import lids

SKIN = (150, 110, 90)
BOX = (20, 20, 50, 38)


def face():
    """Skin with a dark eye in the box."""
    rgb = np.full((60, 70, 3), SKIN, np.uint8)
    rgb[24:34, 26:44] = (20, 15, 12)
    return rgb


class CloseTest(unittest.TestCase):
    def test_the_eye_is_covered_by_a_lid_lighter_than_it(self):
        shut = lids.close(face(), BOX)
        self.assertGreater(shut[24:28, 32:38].mean(), 70)

    def test_nothing_changes_outside_the_box(self):
        before, after = face(), lids.close(face(), BOX)
        after[20:38, 20:50] = before[20:38, 20:50]
        np.testing.assert_array_equal(before, after)

    def test_a_glint_on_the_glass_stays_over_the_lid(self):
        rgb = face()
        rgb[27, 30:40] = (250, 245, 240)
        self.assertGreater(lids.close(rgb, BOX, glass=True)[27, 35].mean(), 240)
        self.assertLess(lids.close(rgb, BOX)[27, 35].mean(), 200)


if __name__ == "__main__":
    unittest.main()
