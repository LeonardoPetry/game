# Tests for the one-shot cuts (clip.py, card #138) and their command.
import os
import tempfile
import unittest

import numpy as np

import clip
import loop
from test_cli import run

RATE = 48000


def tone(seconds, level=0.1):
    t = np.arange(int(seconds * RATE)) / RATE
    return np.sin(2 * np.pi * 440 * t)[:, None] * level


class ClipTest(unittest.TestCase):
    def test_the_cut_has_the_length_asked_and_one_channel(self):
        stereo = np.repeat(tone(2.0), 2, axis=1)
        y = clip.make(stereo, RATE, 0.5, 1.25)
        self.assertEqual((int(0.75 * RATE), 1), y.shape)

    def test_faint_and_loud_originals_come_out_at_one_level(self):
        for level in (0.001, 0.9):
            y = clip.make(tone(1.0, level), RATE, 0.0, 1.0)
            self.assertAlmostEqual(clip.TARGET_DB, clip.loudness(y[:, 0], RATE), delta=0.3)

    def test_a_sharp_peak_holds_the_gain_back(self):
        x = np.zeros((RATE, 1))
        x[1000] = 0.5
        y = clip.make(x, RATE, 0.0, 1.0)
        self.assertLessEqual(np.abs(y).max(), 10 ** (clip.PEAK_DB / 20) + 1e-9)

    def test_the_ends_are_silent_so_nothing_clicks(self):
        y = clip.make(np.ones((RATE, 1)) * 0.2, RATE, 0.2, 0.8)
        self.assertEqual(0.0, y[0, 0])
        self.assertEqual(0.0, y[-1, 0])

    def test_a_cut_past_the_end_or_silent_is_refused(self):
        with self.assertRaises(ValueError):
            clip.make(tone(1.0), RATE, 0.5, 1.5)
        with self.assertRaises(ValueError):
            clip.make(np.zeros((RATE, 1)), RATE, 0.0, 1.0)
        with self.assertRaises(ValueError):
            clip.make(tone(1.0), RATE, 0.8, 0.8)


class AttackTest(unittest.TestCase):
    def test_takes_start_just_before_their_hit(self):
        x = np.zeros((RATE * 2, 1))
        for hit in (0.34, 1.21):
            first = int(hit * RATE)
            x[first : first + 4800, 0] = tone(0.1, 0.5)[:, 0]
        for near, hit in ((0.3, 0.34), (1.1, 1.21)):
            self.assertAlmostEqual(hit - clip.LEAD_S, clip.attack(x, RATE, near, 0.4), delta=0.006)


# REGRESSÃO — card #138: the camp's steps sounded out of step with the walk. The
# foot hit from 20 to 60 ms into each take, and some takes held a second step.
class StepTakesTest(unittest.TestCase):
    def test_every_step_hits_at_once_and_only_once(self):
        folder = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/audio/steps")
        takes = sorted(n for n in os.listdir(folder) if n.endswith(".wav"))
        self.assertGreater(len(takes), 8)
        for name in takes:
            samples, rate = loop.read_wav(os.path.join(folder, name))
            window = int(rate * 0.01)
            count = len(samples) // window
            power = np.mean(samples[: count * window, 0].reshape(count, window) ** 2, axis=1)
            level = 10 * np.log10(np.convolve(power, np.ones(3) / 3, "same") + 1e-10)
            hit = int(np.argmax(level > level.max() - 10))
            self.assertLessEqual(hit, 2, "%s: the foot hits late" % name)
            self.assertLess(level[15:].max(), level.max() - 8, "%s: a second step" % name)


class ClipCommandTest(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.src = os.path.join(self.dir.name, "original.wav")
        loop.write_wav(self.src, tone(4.0), RATE)

    def test_one_cut_writes_the_file_named(self):
        out = os.path.join(self.dir.name, "sub", "knock.wav")
        result = run("clip", self.src, out, "--start", "1", "--end", "2")
        self.assertEqual(0, result.returncode, result.stderr)
        y, rate = loop.read_wav(out)
        self.assertEqual((RATE, (RATE, 1)), (rate, y.shape))

    def test_several_starts_write_numbered_takes(self):
        out = os.path.join(self.dir.name, "step.wav")
        result = run("clip", self.src, out, "--at", "0.5,1.5,3", "--length", "0.4")
        self.assertEqual(0, result.returncode, result.stderr)
        names = sorted(n for n in os.listdir(self.dir.name) if n.startswith("step"))
        self.assertEqual(["step_1.wav", "step_2.wav", "step_3.wav"], names)

    def test_a_bad_take_writes_none(self):
        out = os.path.join(self.dir.name, "step.wav")
        result = run("clip", self.src, out, "--at", "0.5,3.9", "--length", "0.4")
        self.assertNotEqual(0, result.returncode)
        self.assertIn("erro:", result.stderr)
        self.assertEqual(["original.wav"], os.listdir(self.dir.name))


class ReadAudioTest(unittest.TestCase):
    def test_an_mp3_keeps_its_channels_and_its_level(self):
        import av

        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "banco.mp3")
            left = tone(1.0, 0.5)[:, 0].astype(np.float32)
            planes = np.stack([left, left * 0.5])
            with av.open(path, "w") as out:
                stream = out.add_stream("mp3", rate=RATE)
                stream.codec_context.layout = "stereo"
                for i in range(0, planes.shape[1], 1152):
                    frame = av.AudioFrame.from_ndarray(
                        np.ascontiguousarray(planes[:, i : i + 1152]), format="fltp", layout="stereo"
                    )
                    frame.sample_rate, frame.pts = RATE, i
                    out.mux(stream.encode(frame))
                out.mux(stream.encode(None))
            y, rate = loop.read_audio(path)
        self.assertEqual((RATE, 2), (rate, y.shape[1]))
        middle = y[RATE // 4 : RATE // 2]
        self.assertAlmostEqual(0.5, np.abs(middle[:, 0]).max(), delta=0.03)
        self.assertAlmostEqual(0.25, np.abs(middle[:, 1]).max(), delta=0.03)


if __name__ == "__main__":
    unittest.main()
