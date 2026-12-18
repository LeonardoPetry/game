# Tests for loop.py: reading and writing WAV, the decimation to the game's rate
# and the crossfaded loop, on synthetic signals so each property is measurable.
import os
import struct
import tempfile
import unittest
import wave

import numpy as np

import loop


def tone(freq, rate, seconds, amp=0.5):
    t = np.arange(int(rate * seconds)) / rate
    return (amp * np.sin(2 * np.pi * freq * t)).astype(np.float64)[:, None]


def rms(x):
    return float(np.sqrt(np.mean(np.square(x))))


class WavTest(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)

    def path(self, name):
        return os.path.join(self.dir.name, name)

    def test_16_bit_round_trip_keeps_rate_channels_and_samples(self):
        x = np.stack([np.linspace(-0.5, 0.5, 1000), np.linspace(0.5, -0.5, 1000)], axis=1)
        loop.write_wav(self.path("a.wav"), x, 44100)
        y, rate = loop.read_wav(self.path("a.wav"))
        self.assertEqual(44100, rate)
        self.assertEqual((1000, 2), y.shape)
        self.assertLess(np.max(np.abs(y - x)), 1 / 32768 + 1e-9)

    def test_reads_24_bit_pcm(self):
        # The wind and the creak originals are 24 bits; wave has no 24-bit
        # helper, so the samples are packed by hand here as in the file.
        values = [0, 4194304, -4194304, 8388607, -8388608]  # 0, 0.5, -0.5, max, min
        frames = b"".join(struct.pack("<i", v)[:3] for v in values)
        with wave.open(self.path("b.wav"), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(3)
            w.setframerate(96000)
            w.writeframes(frames)
        y, rate = loop.read_wav(self.path("b.wav"))
        self.assertEqual(96000, rate)
        np.testing.assert_allclose(y[:, 0], [0, 0.5, -0.5, 8388607 / 8388608, -1.0])

    def test_write_clips_instead_of_wrapping_around(self):
        loop.write_wav(self.path("c.wav"), np.array([[1.5], [-1.5]]), 48000)
        y, _ = loop.read_wav(self.path("c.wav"))
        self.assertGreater(y[0, 0], 0.99)
        self.assertLess(y[1, 0], -0.99)


class DecimateTest(unittest.TestCase):
    def test_halves_96k_to_48k_and_keeps_an_audible_tone(self):
        x = tone(1000, 96000, 1.0)
        y, rate = loop.decimate(x, 96000, 48000)
        self.assertEqual(48000, rate)
        self.assertEqual(48000, len(y))
        self.assertAlmostEqual(rms(x), rms(y[1000:-1000]), delta=rms(x) * 0.01)

    def test_removes_what_the_new_rate_cannot_hold(self):
        # 30 kHz fits in 96 kHz but would fold back to 18 kHz at 48 kHz.
        x = tone(30000, 96000, 1.0)
        y, _ = loop.decimate(x, 96000, 48000)
        self.assertLess(rms(y[1000:-1000]), rms(x) * 0.001)  # under -60 dB

    def test_a_factor_other_than_two_moves_the_cutoff_with_it(self):
        # 144 kHz to 48 kHz: 30 kHz would fold back, 10 kHz must stay.
        y, rate = loop.decimate(tone(30000, 144000, 1.0), 144000, 48000)
        self.assertEqual((48000, 48000), (rate, len(y)))
        self.assertLess(rms(y[1000:-1000]), 0.5 / np.sqrt(2) * 0.001)
        kept, _ = loop.decimate(tone(10000, 144000, 1.0), 144000, 48000)
        self.assertAlmostEqual(0.5 / np.sqrt(2), rms(kept[1000:-1000]), delta=0.005)

    def test_leaves_a_file_already_at_or_under_the_rate_alone(self):
        x = tone(1000, 44100, 0.1)
        y, rate = loop.decimate(x, 44100, 48000)
        self.assertEqual(44100, rate)
        np.testing.assert_array_equal(x, y)

    def test_refuses_a_rate_that_is_not_a_whole_multiple(self):
        with self.assertRaises(ValueError):
            loop.decimate(tone(1000, 96000, 0.1), 96000, 44100)


class MakeLoopTest(unittest.TestCase):
    def test_the_seam_continues_the_original_signal(self):
        # A ramp makes the seam visible: after the last sample, the loop starts
        # on the sample that followed it in the original.
        x = np.arange(1000, dtype=np.float64)[:, None]
        y = loop.make_loop(x, 100, crossfade_seconds=1.0)  # 100 samples of fade
        self.assertEqual(900, len(y))
        self.assertEqual(y[-1, 0] + 1, y[0, 0])
        # and the crossfade ends on the original, sample by sample
        np.testing.assert_allclose(y[100:, 0], x[100:900, 0])

    def test_equal_power_fade_keeps_the_level_of_noise_through_the_seam(self):
        rng = np.random.default_rng(1)
        x = rng.normal(0, 0.1, (48000 * 4, 2))
        y = loop.make_loop(x, 48000, crossfade_seconds=1.0)
        self.assertAlmostEqual(rms(x), rms(y[:48000]), delta=rms(x) * 0.05)

    def test_refuses_a_crossfade_longer_than_half_the_sound(self):
        with self.assertRaises(ValueError):
            loop.make_loop(np.zeros((100, 1)), 100, crossfade_seconds=0.6)


class TrimTest(unittest.TestCase):
    def test_cuts_by_seconds(self):
        x = np.arange(1000, dtype=np.float64)[:, None]
        np.testing.assert_array_equal(x[200:700], loop.trim(x, 100, 2.0, 7.0))

    def test_end_none_keeps_to_the_end(self):
        x = np.arange(1000, dtype=np.float64)[:, None]
        np.testing.assert_array_equal(x[200:], loop.trim(x, 100, 2.0, None))


if __name__ == "__main__":
    unittest.main()
