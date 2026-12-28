# Tests for the sounds built out of several originals (foley.py, card #182) and their
# command. The originals are made here: the recordings are heavy, and only the last
# test, which checks that every recipe still fits them, reads the real ones.
import functools
import os
import tempfile
import unittest

import numpy as np

import clip
import foley
import loop
from test_cli import run

ORIGINALS = os.path.join(os.path.dirname(__file__), "..", "..", "som", "efeitos")


def noise(_name, seconds=20.0, rate=44100):
    return np.random.default_rng(1).standard_normal((int(seconds * rate), 1)) * 0.01, rate


def seam(samples):
    """The jump from the last sample to the first, against the usual one inside."""
    mono = samples[:, 0]
    return abs(mono[0] - mono[-1]) / np.percentile(np.abs(np.diff(mono)), 99)


class FoleyTest(unittest.TestCase):
    def test_a_sound_of_layers_has_its_length_and_the_level_of_every_cut(self):
        recipe = foley.Once(1.0, (foley.Layer("a", 0, 0.5), foley.Layer("b", 1, 1.4, 0.5, -6.0)))
        y = foley.make(recipe, noise)
        self.assertEqual((foley.RATE, 1), y.shape)
        self.assertAlmostEqual(clip.TARGET_DB, clip.loudness(y[:, 0], foley.RATE), delta=0.3)

    def test_a_layer_lies_where_and_as_loud_as_it_says_whatever_its_original(self):
        def read(name):
            samples, rate = noise(name)
            return samples * (1.0 if name == "loud" else 0.001), rate

        recipe = foley.Once(1.0, (foley.Layer("faint", 0, 0.2, 0.1), foley.Layer("loud", 0, 0.2, 0.6, -12.0)))
        y = foley.make(recipe, read)[:, 0]
        level = lambda at: clip.loudness(y[int(at * foley.RATE) : int((at + 0.2) * foley.RATE)], foley.RATE)
        self.assertEqual(0.0, np.abs(y[: int(0.09 * foley.RATE)]).max())
        self.assertAlmostEqual(12.0, level(0.1) - level(0.6), delta=1.0)

    def test_speed_shortens_a_layer_and_raises_it(self):
        def tone(_name):
            return np.sin(2 * np.pi * 440 * np.arange(44100) / 44100)[:, None], 44100

        piece = foley._stretch(tone, foley.Layer("a", 0, 1), 0.0, 1.0, 2.0)
        self.assertAlmostEqual(0.5, len(piece) / foley.RATE, delta=0.001)
        peak = np.argmax(np.abs(np.fft.rfft(piece))) * foley.RATE / len(piece)
        self.assertAlmostEqual(880.0, peak, delta=3.0)

    def test_a_loop_has_no_seam_and_no_hole(self):
        for layer in (
            foley.Strewn("a", 0, 5, 0.5, 20),
            foley.Clappers("a", (0.0, 1.0), 0.3, 6, (9, 12)),
            foley.Steady("a", 2.0),
        ):
            with self.subTest(type(layer).__name__):
                y = foley.make(foley.Loop(4.0, (layer,)), noise)
                self.assertEqual(4 * foley.RATE, len(y))
                self.assertLess(seam(y), 2.0)
        strewn = foley.make(foley.Loop(4.0, (foley.Strewn("a", 0, 5, 0.6, 24),)), noise)[:, 0]
        tenths = np.sqrt(np.mean(strewn.reshape(40, -1) ** 2, axis=1))
        self.assertGreater(tenths.min(), tenths.max() / 10)

    def test_a_room_rings_after_the_sound(self):
        dry = foley.make(foley.Once(1.0, (foley.Layer("a", 0, 0.2),)), noise)[:, 0]
        wet = foley.make(foley.Once(1.0, (foley.Layer("a", 0, 0.2),), 0.8), noise)[:, 0]
        after = slice(int(0.3 * foley.RATE), int(0.5 * foley.RATE))
        self.assertEqual(0.0, np.abs(dry[after]).max())
        self.assertGreater(np.abs(wet[after]).max(), 0.001)

    def test_the_same_recipe_gives_the_same_sound(self):
        recipe = foley.Loop(2.0, (foley.Strewn("a", 0, 5, 0.5, 10),))
        np.testing.assert_array_equal(foley.make(recipe, noise), foley.make(recipe, noise))

    def test_what_does_not_fit_is_refused(self):
        for recipe in (
            foley.Once(1.0, (foley.Layer("a", 19.9, 20.5),)),
            foley.Once(0.3, (foley.Layer("a", 0, 0.5),)),
            foley.Loop(1.0, (foley.Strewn("a", 0, 0.2, 0.5, 4),)),
        ):
            with self.assertRaises(ValueError):
                foley.make(recipe, noise)

    def test_the_command_says_which_original_is_missing(self):
        with tempfile.TemporaryDirectory() as folder:
            result = run("foley", "eats", os.path.join(folder, "x.wav"), "--originais", folder)
            self.assertEqual(1, result.returncode)
            self.assertIn("erro", result.stderr)
            self.assertFalse(os.path.exists(os.path.join(folder, "x.wav")))

    def test_every_recipe_fits_its_originals(self):
        read = functools.lru_cache(maxsize=None)(lambda name: loop.read_audio(os.path.join(ORIGINALS, name)))
        for name, recipe in foley.RECIPES.items():
            with self.subTest(name):
                y = foley.make(recipe, read)
                self.assertEqual(int(round(recipe.seconds * foley.RATE)), len(y))
                self.assertLessEqual(np.abs(y).max(), 10 ** (clip.PEAK_DB / 20) + 1e-6)
                if isinstance(recipe, foley.Loop):
                    self.assertLess(seam(y), 1.5)


if __name__ == "__main__":
    unittest.main()
