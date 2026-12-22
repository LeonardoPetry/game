# Tests of the murmur (card #111) on synthetic syllables: a train of pulses
# through one resonance stands for a sung sound, noise for a whisper, so the
# pitch and the holes of what comes out can be measured.
import os
import sys
import tempfile
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))

import loop  # noqa: E402
import murmur  # noqa: E402

RATE = 24000
VOICE = murmur.Voice(pitch=180.0, formant=1.15, melody=2.0, drift=1.0, breath=0.3)


def vowel(freq, seconds):
    count = int(RATE * seconds)
    pulses = np.zeros(count)
    pulses[(np.arange(0, seconds * freq - 1) * RATE / freq).astype(int)] = 1.0
    t = np.arange(int(RATE * 0.03)) / RATE
    ring = np.exp(-t * 2 * np.pi * 90) * np.sin(2 * np.pi * 700 * t)
    out = np.convolve(pulses, ring)[:count]
    # Rises and dies away, as a spoken syllable does.
    return 0.3 * out / np.max(np.abs(out)) * np.sin(np.pi * np.arange(count) / count) ** 0.5


def levels(x):
    """The loudness of each 40 ms, in decibels under the middle one."""
    size = int(RATE * 0.04)
    frames = x[: len(x) // size * size].reshape(-1, size)
    rms = np.sqrt(np.mean(frames ** 2, axis=1)) + 1e-9
    return 20 * np.log10(rms / np.median(rms))


class MurmurTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        rng = np.random.default_rng(3)
        cls.sung = [vowel(freq, 0.26) for freq in (104.0, 108.0, 111.0, 115.0)]
        cls.whispers = [0.05 * rng.standard_normal(int(RATE * 0.25)) for _ in range(4)]
        cls.out = murmur.make(cls.sung, cls.whispers, RATE, VOICE, 5.0, seed=1)

    def test_it_lasts_what_was_asked(self):
        self.assertAlmostEqual(len(self.out) / RATE, 5.0, delta=0.01)

    # What Leonardo asked for: one sound with no pause while the line goes on,
    # the place where the game repeats it included.
    def test_there_is_no_hole_even_where_it_repeats(self):
        twice = np.concatenate([self.out, self.out])
        self.assertGreater(levels(twice).min(), -9.0)
        jump = abs(self.out[0] - self.out[-1])
        self.assertLessEqual(jump, 2 * np.max(np.abs(np.diff(self.out))))

    def test_it_murmurs_around_the_pitch_asked(self):
        steady = murmur.make(self.sung, self.whispers, RATE, VOICE._replace(breath=0.0), 3.0, seed=1)
        middle = murmur.middle_pitch(steady, RATE)
        self.assertAlmostEqual(middle, 180.0, delta=180.0 * 0.12)

    def test_the_same_seed_gives_the_same_murmur(self):
        a = murmur.make(self.sung, self.whispers, RATE, VOICE, 2.0, seed=4)
        b = murmur.make(self.sung, self.whispers, RATE, VOICE, 2.0, seed=4)
        np.testing.assert_array_equal(a, b)

    def test_syllables_too_short_to_join_are_refused(self):
        with self.assertRaises(ValueError):
            murmur.make([vowel(110.0, 0.08)] * 3, self.whispers, RATE, VOICE, 2.0, seed=1)


class ReadTest(unittest.TestCase):
    # The burst of a "ta" or a "ka" is a beat, and the beats are what made the
    # voice sound chopped.
    def test_only_the_soft_syllables_and_the_whispers_are_read(self):
        with tempfile.TemporaryDirectory() as folder:
            for name in ("ma_1", "he_2", "ta_1", "sho_1", "whisper_1", "whisper_2"):
                loop.write_wav(os.path.join(folder, name + ".wav"), np.zeros((100, 1)), RATE)
            sung, whispers, rate = murmur.read_folder(folder)
        self.assertEqual((2, 2, RATE), (len(sung), len(whispers), rate))


if __name__ == "__main__":
    unittest.main()
