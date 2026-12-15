# Tests for chroma.py: the flat green background the guide asks for (#00FF00)
# becomes transparency, without leaving a green rim around the figure.
import unittest

import numpy as np

import chroma

GREEN = (0, 255, 0)
BROWN = (86, 60, 49)


def image(rows):
    """An RGB image from rows of (r, g, b)."""
    return np.array(rows, dtype=np.uint8)


class KeyGreenTest(unittest.TestCase):
    def test_flat_green_becomes_transparent_and_the_figure_stays(self):
        out = chroma.key_green(image([[GREEN, BROWN]]), erode_px=0)
        self.assertEqual(0, out[0, 0, 3])
        self.assertEqual(255, out[0, 1, 3])
        self.assertEqual(BROWN, tuple(out[0, 1, :3]))

    def test_dark_green_spill_is_keyed_too(self):
        # A soft edge between green and a dark figure: still clearly green.
        out = chroma.key_green(image([[(40, 110, 35), BROWN]]), erode_px=0)
        self.assertEqual(0, out[0, 0, 3])

    def test_greenish_figure_pixel_loses_its_green_cast(self):
        # Not green enough to key, but greener than red and blue: the palette has
        # no tone like that, so it is a spill and green drops to max(r, b).
        out = chroma.key_green(image([[(100, 110, 90)]]), erode_px=0)
        self.assertEqual(255, out[0, 0, 3])
        self.assertEqual((100, 100, 90), tuple(out[0, 0, :3]))

    def test_warm_tones_are_untouched(self):
        warm = (182, 143, 117)
        out = chroma.key_green(image([[warm]]), erode_px=0)
        self.assertEqual(warm, tuple(out[0, 0, :3]))

    def test_erosion_peels_the_rim_next_to_the_green(self):
        row = [GREEN, BROWN, BROWN, BROWN, BROWN, GREEN]
        out = chroma.key_green(image([row, row, row]), erode_px=1)
        alpha = list(out[1, :, 3])
        self.assertEqual([0, 0, 255, 255, 0, 0], alpha)

    def test_no_key_leaves_everything_opaque(self):
        out = chroma.no_key(image([[GREEN, BROWN]]))
        self.assertEqual([255, 255], list(out[0, :, 3]))


if __name__ == "__main__":
    unittest.main()
