# Tests for ground.py: every ground texture has the same mean, whatever the
# picture, and each stop's data matches the earth of its own painting.
import glob
import os
import re
import unittest

import numpy as np
from PIL import Image

import ground

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
STOPS = sorted(glob.glob(os.path.join(REPO, "content", "regions", "*", "stop_*.tres")))


def read(*parts):
    with open(os.path.join(REPO, *parts), encoding="utf-8") as f:
        return f.read()


class BuildTest(unittest.TestCase):
    def test_dark_and_light_pictures_come_out_with_the_same_mean(self):
        rng = np.random.default_rng(1)
        for level in (30, 160):
            rgb = np.clip(rng.normal(level, 15, (512, 512, 3)), 0, 255).astype(np.uint8)
            out = ground.build(rgb)
            self.assertEqual((ground.SIDE, ground.SIDE), out.shape)
            self.assertAlmostEqual(ground.MEAN, ground.to_linear(out / 255.0).mean(), delta=0.004)

    def test_a_bright_bone_is_held_down_and_the_mean_stays(self):
        rgb = np.full((256, 256, 3), 30, np.uint8)
        rgb[100:110, 100:160] = 250
        light = ground.to_linear(ground.build(rgb) / 255.0)
        self.assertLessEqual(light.max(), ground.MEAN * ground.BRIGHTEST + 0.01)
        self.assertAlmostEqual(ground.MEAN, light.mean(), delta=0.004)

    def test_a_picture_that_is_not_square_or_is_black_is_refused(self):
        with self.assertRaises(ValueError):
            ground.build(np.full((100, 200, 3), 50, np.uint8))
        with self.assertRaises(ValueError):
            ground.build(np.zeros((256, 256, 3), np.uint8))

    def test_the_seam_tells_a_ramp_from_a_wave(self):
        x = np.arange(256)
        ramp = np.tile(x, (256, 1)).astype(np.uint8)
        wave = np.tile(127 + 100 * np.sin(x / 256 * 2 * np.pi), (256, 1)).astype(np.uint8)
        self.assertGreater(ground.seam(ramp), ground.SEAM_LIMIT)
        self.assertLess(ground.seam(wave), ground.SEAM_LIMIT)

    def test_the_game_divides_by_the_mean_the_pipeline_gives(self):
        found = re.search(r"const EARTH_MEAN := ([\d.]+)", read("game", "stage", "stage.gd"))
        self.assertEqual(ground.MEAN, float(found.group(1)))

    def test_the_ground_of_the_feira_has_the_mean_and_tiles(self):
        with Image.open(os.path.join(REPO, "assets", "graphics", "stage", "feira", "ground.png")) as img:
            gray = np.array(img.convert("L"))
        self.assertAlmostEqual(ground.MEAN, ground.to_linear(gray / 255.0).mean(), delta=0.004)
        self.assertLess(ground.seam(gray), ground.SEAM_LIMIT)


class EndTest(unittest.TestCase):
    def test_the_height_follows_the_painting_s_and_the_tone_is_the_earth_s(self):
        rgba = np.zeros((270, 600, 4), np.uint8)
        rgba[216:] = (51, 40, 30, 255)
        tone, earth = ground.end_of(rgba, 10.0)
        self.assertEqual((0.2, 0.157, 0.118), tone)
        self.assertEqual(2.0, earth)

    def test_a_painting_with_no_earth_at_its_end_is_refused(self):
        with self.assertRaises(ValueError):
            ground.end_of(np.zeros((270, 600, 4), np.uint8), 7.0)

    # REGRESSÃO — card #119: a painting made again would leave the ground beside
    # it with the old tone, and the cut would be back.
    def test_each_stop_has_the_tone_and_the_height_of_its_painted_earth(self):
        self.assertGreaterEqual(len(STOPS), 4)
        for name in STOPS:
            data = read(name)
            painting = re.search(r'path="res://(assets/graphics/stop/[^"]+)"', data).group(1)
            height = float(re.search(r"^height = ([\d.]+)", data, re.M).group(1))
            with Image.open(os.path.join(REPO, painting)) as img:
                tone, earth = ground.end_of(np.array(img.convert("RGBA")), height)
            written = re.search(r"^ground_color = Color\((.+)\)", data, re.M).group(1)
            for want, got in zip(tone, written.split(",")):
                self.assertAlmostEqual(want, float(got), delta=0.01, msg=name)
            got = float(re.search(r"^earth_height = ([\d.]+)", data, re.M).group(1))
            self.assertAlmostEqual(earth, got, delta=0.06, msg=name)


if __name__ == "__main__":
    unittest.main()
