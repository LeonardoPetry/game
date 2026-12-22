# Tests for map_sheet.py: the images in the game are the ones it makes, and each
# place has its study and its share of the drawing.
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import numpy as np
from PIL import Image

import map_sheet

NAMES = ("ink", "sketch", "places", "paper")


class MapSheetTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with tempfile.TemporaryDirectory() as folder, mock.patch.object(sys, "argv", ["map_sheet.py", folder]):
            map_sheet.main()
            cls.made = {n: np.asarray(Image.open(Path(folder) / f"{n}.png")).astype(int) for n in NAMES}

    def test_the_images_of_the_game_are_the_ones_the_script_makes(self):
        for name in NAMES:
            kept = np.asarray(Image.open(map_sheet.ROOT / "assets" / "graphics" / "map" / f"{name}.png")).astype(int)
            self.assertEqual(kept.shape, self.made[name].shape, name)
            # A little room for another version of Pillow.
            self.assertLess(np.abs(kept - self.made[name]).mean(), 1.0, name)

    def test_each_place_has_a_study_and_is_drawn_by_its_own_channel(self):
        for channel, (name, (x, y)) in enumerate(map_sheet.PLACES.items()):
            around = self.made["sketch"][max(y - 90, 0):y + 60, max(x - 90, 0):x + 90, 1]
            self.assertGreater(around.mean(), 20, name)
            weights = self.made["places"][y, x]
            own = weights[channel] if channel < 4 else 255 - weights.sum()
            self.assertGreater(own, 200, name)


if __name__ == "__main__":
    unittest.main()
