# Tests of the voices made from bank recordings (card #149): on synthetic sounds,
# where pitch, pace and holes can be measured, and on the four files the game
# plays, which only a measure can hear here.
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))

import bank_voice  # noqa: E402
import loop  # noqa: E402
import murmur  # noqa: E402
from test_murmur import levels, vowel  # noqa: E402

RATE = bank_voice.RATE
VOICES = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "voices")


def speech(seconds, seed=1, turns=1.0):
    """Bursts of noise with silences between them, as someone whispering."""
    rng = np.random.default_rng(seed)
    t = np.arange(int(seconds * RATE)) / RATE
    return 0.2 * rng.standard_normal(len(t)) * np.clip(np.sin(2 * np.pi * turns * t), 0, 1)


def through_shut_door(x):
    """What the Door bus leaves with the door shut: 12 dB/octave over 800 Hz."""
    freq = np.fft.rfftfreq(len(x), 1 / RATE)
    out = np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (freq / 800.0) ** 4), len(x))
    return 20 * np.log10(np.sqrt(np.mean(out ** 2) / np.mean(x ** 2)))


class StretchTest(unittest.TestCase):
    # Matheus found every voice too fast (22/12), and only slowing the recording
    # down would turn them all into the same deep one.
    def test_it_lasts_longer_at_the_same_pitch(self):
        sound = np.concatenate([vowel(110.0, 0.5)] * 4)
        slow = bank_voice.stretch(sound, 1.7)
        self.assertAlmostEqual(1.7, len(slow) / len(sound), delta=0.05)
        self.assertAlmostEqual(110.0, murmur.middle_pitch(slow, RATE), delta=4.0)

    # Frames laid down without matching the wave cancel one another now and then.
    def test_a_steady_sound_stays_steady(self):
        t = np.arange(2 * RATE) / RATE
        steady = np.sin(2 * np.pi * 140.0 * t)
        slow = bank_voice.stretch(steady, 1.7)[RATE // 10 : -RATE // 10]
        self.assertAlmostEqual(np.std(steady), np.std(slow), delta=0.05)

    def test_one_changes_nothing(self):
        sound = speech(1.0)
        np.testing.assert_array_equal(sound, bank_voice.stretch(sound, 1.0))


class VoiceTest(unittest.TestCase):
    LAYER = bank_voice.Layer("x.mp3", backwards=0.5)

    def test_it_lasts_what_was_asked_and_repeats_itself(self):
        first = bank_voice.make([(self.LAYER, speech(8.0), RATE)], 1.3, 4.0, seed=1)
        again = bank_voice.make([(self.LAYER, speech(8.0), RATE)], 1.3, 4.0, seed=1)
        self.assertEqual(4 * RATE, len(first))
        np.testing.assert_array_equal(first, again)

    # The line never pauses (Leonardo, card #111), though who whispered did.
    def test_the_silences_of_the_recording_are_gone(self):
        out = bank_voice.make([(self.LAYER, speech(8.0), RATE)], 1.3, 4.0, seed=1)
        self.assertGreater(levels(np.concatenate([out, out])).min(), -12.0)

    # No word survives: one longer than the longest piece would be understood.
    def test_no_piece_is_longer_than_the_layer_allows(self):
        # Two seconds of whisper without a breath, far over the longest piece.
        cut = bank_voice.pieces(speech(12.0, turns=0.25), self.LAYER, 1.5, np.random.default_rng(1))
        self.assertGreater(len(cut), 4)
        self.assertLess(max(map(len, cut)) / RATE, 1.5 * (self.LAYER.longest + self.LAYER.shortest))

    def test_a_rasp_beats_at_the_rate_asked(self):
        steady = 0.1 * np.random.default_rng(1).standard_normal(4 * RATE)
        out = bank_voice.rasp(steady, 0.6, 32.0, np.random.default_rng(1))
        beats = np.abs(np.fft.rfft(out ** 2 - np.mean(out ** 2)))
        freq = np.fft.rfftfreq(len(out), 1 / RATE)
        near = beats[(freq > 24) & (freq < 40)].mean()
        self.assertGreater(near, 2 * beats[(freq > 200) & (freq < 400)].mean())

    def test_a_recording_with_too_little_sound_is_refused(self):
        with self.assertRaises(ValueError):
            bank_voice.make([(self.LAYER, speech(0.4), RATE)], 1.0, 4.0, seed=1)


class GameVoicesTest(unittest.TestCase):
    def voices(self):
        for name in bank_voice.VOICES:
            samples, rate = loop.read_wav(os.path.join(VOICES, name + ".wav"))
            self.assertEqual(RATE, rate)
            yield name, samples[:, 0]

    # A whisper lives over 2 kHz, and the shut door cuts at 800 Hz: untreated,
    # the visitor would be mute exactly while the player decides.
    def test_each_is_heard_through_the_shut_door(self):
        for name, x in self.voices():
            with self.subTest(name):
                self.assertGreater(through_shut_door(x), -6.0)

    def test_none_has_a_hole_even_where_it_repeats(self):
        for name, x in self.voices():
            with self.subTest(name):
                self.assertGreater(levels(np.concatenate([x, x[:RATE]])).min(), -16.0)


if __name__ == "__main__":
    unittest.main()
