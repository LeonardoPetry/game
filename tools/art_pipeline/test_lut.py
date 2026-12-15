# Tests for lut.py: the palette textures the game's shader reads are built from
# the art guide, and the copies in assets/ never drift from it.
import os
import subprocess
import sys
import tempfile
import unittest

import numpy as np
from PIL import Image

import lut
import palette

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
GUIDE = os.path.join(REPO, "docs", "guia-prompts-arte.md")


def strip(path):
    with Image.open(path) as img:
        return img.mode, [tuple(int(c) for c in px) for px in np.array(img)[0]]


class BuildLutTest(unittest.TestCase):
    def test_red_goes_to_its_own_strip_and_each_strip_runs_dark_to_light(self):
        tones = [(169, 130, 105), (188, 79, 61), (7, 3, 2), (145, 51, 38), (86, 60, 49)]
        base, accent = lut.build_lut(tones, red={1, 3})
        self.assertEqual([(7, 3, 2), (86, 60, 49), (169, 130, 105)], base)
        self.assertEqual([(145, 51, 38), (188, 79, 61)], accent)

    def test_shadow_reds_join_the_accent_strip(self):
        tones = [(7, 3, 2), (188, 79, 61), (54, 21, 16), (86, 60, 49)]
        base, accent = lut.build_lut(tones, red={1}, shadow={2})
        self.assertEqual([(7, 3, 2), (86, 60, 49)], base)
        self.assertEqual([(54, 21, 16), (188, 79, 61)], accent)

    def test_guide_gives_thirteen_base_tones_and_four_reds(self):
        base, accent = lut.build_lut(*palette.load_palette(GUIDE))
        self.assertEqual(13, len(base))
        self.assertEqual([(54, 21, 16), (93, 33, 26), (145, 51, 38), (188, 79, 61)], accent)

    def test_a_palette_without_red_is_an_error(self):
        # The shader lets red through only on the accent layer; with no red tone
        # the accent strip would be empty and the shader would sample nothing.
        with self.assertRaises(ValueError):
            lut.build_lut([(7, 3, 2), (86, 60, 49)], red=set())

    def test_a_palette_with_only_red_is_an_error(self):
        with self.assertRaises(ValueError):
            lut.build_lut([(145, 51, 38)], red={0})


class CommittedLutTest(unittest.TestCase):
    """The PNGs the game loads are the guide's palette as it stands now."""

    def test_assets_match_the_guide(self):
        base, accent = lut.build_lut(*palette.load_palette(GUIDE))
        msg = "a paleta do guia mudou: rode 'python tools/art_pipeline lut' e commite os PNGs"
        self.assertEqual(("RGB", base), strip(lut.BASE_PATH), msg)
        self.assertEqual(("RGB", accent), strip(lut.ACCENT_PATH), msg)


class LutCommandTest(unittest.TestCase):
    def test_lut_writes_both_strips_one_pixel_high(self):
        with tempfile.TemporaryDirectory() as out:
            result = subprocess.run(
                [sys.executable, HERE, "lut", "--out", out],
                capture_output=True, text=True, encoding="utf-8",
            )
            self.assertEqual(0, result.returncode, result.stderr)
            with Image.open(os.path.join(out, "palette.png")) as img:
                self.assertEqual(("RGB", (13, 1)), (img.mode, img.size))
            with Image.open(os.path.join(out, "palette_accent.png")) as img:
                self.assertEqual(("RGB", (4, 1)), (img.mode, img.size))


if __name__ == "__main__":
    unittest.main()
