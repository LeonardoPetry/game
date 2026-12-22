# Tests for phrase.py: a phrase of music keeps its level and its sides, and
# neither starts nor ends with a click.
import unittest

import numpy as np

import phrase

RATE = 1000


class PhraseTest(unittest.TestCase):
    def setUp(self):
        self.samples = np.column_stack([np.full(10 * RATE, 0.5), np.full(10 * RATE, -0.25)])

    def test_it_keeps_the_level_and_both_channels(self):
        out = phrase.make(self.samples, RATE, 2.0, 8.0, 1.0)
        self.assertEqual(out.shape, (6 * RATE, 2))
        np.testing.assert_allclose(out[3 * RATE], [0.5, -0.25])

    def test_it_comes_out_of_silence_and_dies_away_over_the_fade(self):
        out = np.abs(phrase.make(self.samples, RATE, 2.0, 8.0, 2.0)[:, 0])
        self.assertLess(out[0], 0.01)
        self.assertAlmostEqual(out[int(phrase.FADE_IN_S * RATE) + 1], 0.5)
        self.assertAlmostEqual(out[4 * RATE - 1], 0.5, places=2)
        self.assertTrue(0.05 < out[5 * RATE] < 0.45)
        self.assertLess(out[-1], 0.01)

    def test_the_original_is_left_as_it_was(self):
        phrase.make(self.samples, RATE, 0.0, 10.0, 2.0)
        self.assertEqual(self.samples[0, 0], 0.5)

    def test_a_cut_outside_the_sound_or_shorter_than_its_fades_is_refused(self):
        for start, end, fade in ((-1.0, 5.0, 1.0), (5.0, 11.0, 1.0), (5.0, 5.0, 1.0), (2.0, 3.0, 1.0), (2.0, 3.0, -1.0)):
            with self.assertRaises(ValueError):
                phrase.make(self.samples, RATE, start, end, fade)


if __name__ == "__main__":
    unittest.main()
