# Tests of the syllable cutter (card #46) on synthetic recordings: bursts of a
# tone stand for the spoken syllables, digital silence for the pauses between
# them, as in the raw takes of som/silabas (their silence is zeroed by the
# recording chain, see its LEIAME).
import os
import sys
import tempfile
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))

import syllables  # noqa: E402

RATE = 48000


def burst(seconds, freq=220.0, level=0.3):
    t = np.arange(int(RATE * seconds)) / RATE
    return level * np.sin(2 * np.pi * freq * t)


def silence(seconds):
    return np.zeros(int(RATE * seconds))


def take(count, burst_s=0.2, gap_s=1.0, lead_s=0.5):
    """A raw take: lead silence, then count bursts with gaps between them."""
    parts = [silence(lead_s)]
    for _ in range(count):
        parts += [burst(burst_s), silence(gap_s)]
    return np.concatenate(parts)


class FindSegmentsTest(unittest.TestCase):
    def test_each_burst_is_one_segment_at_its_place(self):
        found = syllables.find_segments(take(3), RATE)
        self.assertEqual(len(found), 3)
        for i, (start, end) in enumerate(found):
            self.assertAlmostEqual(start, 0.5 + i * 1.2, delta=0.015)
            self.assertAlmostEqual(end - start, 0.2, delta=0.025)

    # REGRESSÃO — review of #46: at a rate whose 10 ms is not a whole number
    # of samples (22050 Hz: 220.5), the windows were counted as 10 ms each and
    # the cuts drifted off their syllables, 0.45 s by 200 s into a take.
    def test_the_place_holds_at_a_rate_without_whole_windows(self):
        rate = 22050
        t = np.arange(int(rate * 0.2)) / rate
        tone = 0.3 * np.sin(2 * np.pi * 220 * t)
        x = np.concatenate([np.zeros(rate * 200), tone, np.zeros(rate)])
        (start, end), = syllables.find_segments(x, rate)
        self.assertAlmostEqual(start, 200.0, delta=0.015)
        self.assertAlmostEqual(end - start, 0.2, delta=0.025)

    # A plosive or a breath can dip inside a syllable: a short dip is bridged,
    # or "ta" would come out as two pieces and shift every name after it.
    def test_a_short_dip_inside_a_syllable_does_not_split_it(self):
        x = np.concatenate([silence(0.3), burst(0.1), silence(0.05), burst(0.1), silence(0.5)])
        self.assertEqual(len(syllables.find_segments(x, RATE)), 1)

    def test_a_click_too_short_to_be_a_syllable_is_dropped(self):
        x = np.concatenate([silence(0.3), burst(0.01), silence(0.5), burst(0.2), silence(0.5)])
        self.assertEqual(len(syllables.find_segments(x, RATE)), 1)


class CutTest(unittest.TestCase):
    def test_the_cut_keeps_a_margin_and_fades_both_ends(self):
        x = take(1)
        piece = syllables.cut(x, RATE, 0.5, 0.7)
        self.assertGreater(len(piece), int(RATE * 0.2))
        self.assertLess(abs(piece[0]), 1e-3)
        self.assertLess(abs(piece[-1]), 1e-3)

    def test_normalize_brings_every_syllable_to_the_same_level(self):
        quiet = syllables.normalize(burst(0.2, level=0.02))
        loud = syllables.normalize(burst(0.2, level=0.5))
        rms = lambda s: 20 * np.log10(np.sqrt(np.mean(s ** 2)))
        self.assertAlmostEqual(rms(quiet), syllables.TARGET_RMS_DB, delta=0.1)
        self.assertAlmostEqual(rms(loud), syllables.TARGET_RMS_DB, delta=0.1)

    # A spiky syllable reaching the RMS target would clip: the peak wins.
    def test_normalize_never_lifts_a_peak_past_its_ceiling(self):
        spike = np.zeros(RATE // 5)
        spike[100] = 0.5
        out = syllables.normalize(spike)
        self.assertLessEqual(np.max(np.abs(out)), 10 ** (syllables.PEAK_DB / 20) + 1e-9)


class NameTest(unittest.TestCase):
    def test_names_follow_the_script_three_times_each(self):
        names = syllables.names(syllables.SCRIPT_COUNT, first_take=1)
        self.assertEqual(names[:4], ["ma_1", "ma_2", "ma_3", "mo_1"])
        self.assertEqual(names[-1], "fu_3")
        self.assertEqual(len(set(names)), 90)

    # Matheus recorded the script twice: the second take goes on from 4, so
    # both land in one folder without overwriting the first.
    def test_a_second_take_goes_on_from_its_first_number(self):
        self.assertEqual(syllables.names(90, first_take=4)[:3], ["ma_4", "ma_5", "ma_6"])

    # The whispers follow no count: some are too faint to part by level, and a
    # voice draws them at random, so whatever the cut finds is numbered.
    def test_whispers_are_numbered_whatever_their_count(self):
        self.assertEqual(["whisper_5", "whisper_6"], syllables.whisper_names(2, 5))
        with self.assertRaises(ValueError):
            syllables.whisper_names(0, 1)

    def test_a_count_that_is_not_the_script_is_refused(self):
        with self.assertRaisesRegex(ValueError, "89"):
            syllables.names(89, first_take=1)


class ReadAudioTest(unittest.TestCase):
    # The takes of Matheus are AAC in m4a, from the Windows recorder.
    def test_an_m4a_is_read_as_mono_at_its_rate(self):
        import av

        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "take.m4a")
            container = av.open(path, "w")
            stream = container.add_stream("aac", rate=RATE)
            stream.codec_context.layout = "stereo"
            tone = (burst(0.5) * 32767).astype(np.int16)
            frame = av.AudioFrame.from_ndarray(np.vstack([tone, tone]).reshape(1, -1), format="s16", layout="stereo")
            frame.rate = RATE
            for packet in stream.encode(frame):
                container.mux(packet)
            for packet in stream.encode(None):
                container.mux(packet)
            container.close()
            samples, rate = syllables.read_audio(path)
        self.assertEqual(rate, RATE)
        self.assertEqual(samples.ndim, 1)
        self.assertAlmostEqual(len(samples) / rate, 0.5, delta=0.05)


class BankTest(unittest.TestCase):
    def test_the_bank_lists_every_syllable_by_its_game_path(self):
        text = syllables.bank_tres(
            "syllables.leonardo",
            ["res://assets/audio/voices/leonardo/ma_1.wav", "res://assets/audio/voices/leonardo/ma_2.wav"],
        )
        self.assertIn('script_class="SyllableBankDef"', text)
        self.assertIn('id = &"syllables.leonardo"', text)
        self.assertIn('path="res://assets/audio/voices/leonardo/ma_2.wav" id="3"', text)
        self.assertIn('syllables = Array[AudioStream]([ExtResource("2"), ExtResource("3")])', text)
        self.assertIn("load_steps=4", text)
        self.assertNotIn("whispers", text)

    def test_the_whispers_go_in_a_list_of_their_own(self):
        text = syllables.bank_tres(
            "syllables.leonardo",
            ["res://v/ma_1.wav"],
            ["res://v/whisper_1.wav", "res://v/whisper_2.wav"],
        )
        self.assertIn('path="res://v/whisper_2.wav" id="4"', text)
        self.assertIn('syllables = Array[AudioStream]([ExtResource("2")])', text)
        self.assertIn('whispers = Array[AudioStream]([ExtResource("3"), ExtResource("4")])', text)
        self.assertIn("load_steps=5", text)


if __name__ == "__main__":
    unittest.main()
