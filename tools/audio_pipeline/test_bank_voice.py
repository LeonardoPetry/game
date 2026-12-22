# Tests of the voices made from a bank recording (card #149): on synthetic sounds,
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


def highs(x):
    """The share of the energy over 3 kHz."""
    power = np.abs(np.fft.rfft(x)) ** 2
    return power[np.fft.rfftfreq(len(x), 1 / RATE) > 3000].sum() / power.sum()


def through_shut_door(x):
    """What the Door bus (game/carriage/carriage.gd) leaves with the door shut: 12
    dB/octave over 800 Hz."""
    freq = np.fft.rfftfreq(len(x), 1 / RATE)
    return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (freq / 800.0) ** 4), len(x))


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
    VOICE = bank_voice.Voice("x.mp3", seed=1, speed=1.0, longest=0.45, edge_db=-20.0, low_cut=180.0, slow=1.3)

    def test_it_lasts_what_was_asked_and_repeats_itself(self):
        first = bank_voice.make(speech(8.0), RATE, self.VOICE, 4.0)
        again = bank_voice.make(speech(8.0), RATE, self.VOICE, 4.0)
        self.assertEqual(4 * RATE, len(first))
        np.testing.assert_array_equal(first, again)

    # The line never pauses (Leonardo, card #111), though who whispered did.
    def test_the_silences_of_the_recording_are_gone(self):
        out = bank_voice.make(speech(8.0), RATE, self.VOICE, 4.0)
        self.assertGreater(levels(np.concatenate([out, out])).min(), -12.0)

    # A word longer than the longest piece could be understood.
    def test_no_piece_is_longer_than_the_voice_allows(self):
        # Two seconds of whisper without a breath, far over the longest piece.
        cut = bank_voice.pieces(speech(12.0, turns=0.25), self.VOICE, np.random.default_rng(1))
        self.assertGreater(len(cut), 4)
        self.assertLess(max(map(len, cut)) / RATE, 1.3 * (self.VOICE.longest + bank_voice.SHORTEST))

    # REGRESSÃO — card #149: the "s" and the clicks burst out of the voice.
    def test_highs_and_peaks_are_held_down(self):
        t = np.arange(4 * RATE) / RATE
        voice = 0.1 * np.sin(2 * np.pi * 300 * t)
        voice[RATE : RATE + 1200] += 0.5 * np.sin(2 * np.pi * 5000 * t[:1200])
        voice[2 * RATE : 2 * RATE + 400] *= 9.0
        out = bank_voice.tame(voice)
        self.assertLessEqual(np.max(np.abs(out)), bank_voice.PEAK + 1e-9)
        self.assertLess(highs(out), highs(voice) / 1000)

    # Four visitors out of two people: the size of the throat tells them apart.
    def test_a_slower_reading_is_a_deeper_voice(self):
        sound = np.concatenate([vowel(220.0, 0.5)] * 4)
        deep = bank_voice.tune(sound, RATE, self.VOICE._replace(speed=0.74, low_cut=60.0))
        self.assertAlmostEqual(220.0 * 0.74, murmur.middle_pitch(deep, RATE), delta=5.0)

    def test_a_piece_with_a_click_is_left_out(self):
        sound = speech(8.0)
        whole = len(bank_voice.pieces(sound, self.VOICE, np.random.default_rng(1)))
        sound[RATE // 4] = 9.0
        self.assertLess(len(bank_voice.pieces(sound, self.VOICE, np.random.default_rng(1))), whole)

    def test_a_recording_with_too_little_sound_is_refused(self):
        with self.assertRaises(ValueError):
            bank_voice.make(speech(0.4), RATE, self.VOICE, 4.0)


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
                self.assertGreater(20 * np.log10(np.std(through_shut_door(x)) / np.std(x)), -6.0)

    def test_none_bursts(self):
        for name, x in self.voices():
            with self.subTest(name):
                self.assertLess(np.max(np.abs(x)), bank_voice.PEAK + 0.001)
                self.assertLess(highs(x), 0.001)

    # The line never pauses, the shut door included: there a piece that is mostly
    # highs is a hole. -9 dB is the measure of the murmurs (test_murmur.py).
    def test_none_has_a_hole_even_where_it_repeats(self):
        for name, x in self.voices():
            for door, heard in (("open", x), ("shut", through_shut_door(x))):
                with self.subTest(name, door=door):
                    self.assertGreater(levels(np.concatenate([heard, heard[:RATE]])).min(), -9.0)


if __name__ == "__main__":
    unittest.main()
