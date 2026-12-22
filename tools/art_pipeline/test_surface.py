# Tests for surface.py: a material's image (wood, iron, leather) becomes a
# colourless multiplier, repeated without a seam, that leaves a tone's mean as it was.
import unittest

import numpy as np

import surface


def linear(gray):
    return surface.to_linear(gray.astype(np.float64) / 255)


def noise(size=512, seed=3):
    grain = np.random.default_rng(seed).integers(60, 120, (size // 8, size // 8))
    return np.repeat(np.repeat(grain, 8, axis=0), 8, axis=1).astype(np.uint8)


def as_rgb(gray):
    return np.stack([gray] * 3, axis=-1)


class SurfaceTest(unittest.TestCase):
    def test_the_mean_is_the_one_the_models_divide_their_tones_by(self):
        for dark in (1.0, 0.3):
            out = surface.multiplier(as_rgb((noise() * dark).astype(np.uint8)))
            self.assertEqual((surface.SIDE, surface.SIDE), out.shape)
            self.assertAlmostEqual(surface.MEAN, linear(out).mean(), delta=0.01)

    def test_the_mean_holds_at_the_most_contrast_and_past_it_there_is_an_error(self):
        out = linear(surface.multiplier(as_rgb(noise()), contrast=0.5))
        self.assertAlmostEqual(surface.MEAN, out.mean(), delta=0.01)
        for contrast in (-0.1, 0.0, 0.6):
            with self.assertRaises(ValueError):
                surface.multiplier(as_rgb(noise()), contrast=contrast)

    def test_the_contrast_is_the_asked_one_whatever_the_picture_s(self):
        for flat in (1, 3):
            out = linear(surface.multiplier(as_rgb(80 + noise() // flat // 2), contrast=0.2))
            self.assertAlmostEqual(0.2, out.std() / out.mean(), delta=0.03)

    def test_a_highlight_in_a_corner_is_levelled(self):
        gray = noise().astype(np.float64)
        ramp = np.linspace(2.0, 1.0, gray.shape[0])
        out = linear(surface.multiplier(as_rgb((gray * ramp[:, None]).clip(0, 255).astype(np.uint8))))
        half = surface.SIDE // 2
        # Untreated, the lit half is over twice as light.
        self.assertAlmostEqual(1.0, out[:half].mean() / out[half:].mean(), delta=0.15)

    def test_the_repetition_has_no_seam(self):
        # Smooth inside, but its last row does not meet its first.
        rows = np.linspace(40, 200, 512)
        out = linear(surface.multiplier(as_rgb(np.repeat(rows[:, None], 512, axis=1).astype(np.uint8)), contrast=0.2))
        steps = np.abs(np.diff(out, axis=0)).mean(axis=1)
        seam = np.abs(out[0] - out[-1]).mean()
        self.assertLessEqual(seam, 1.5 * steps.max())

    def test_a_blank_picture_stays_blank(self):
        out = surface.multiplier(as_rgb(np.full((512, 512), 90, dtype=np.uint8)))
        self.assertEqual(1, len(np.unique(out)))


if __name__ == "__main__":
    unittest.main()
