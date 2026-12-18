# Tests for the command line (__main__.py), end to end on a real WAV file.
import os
import subprocess
import sys
import tempfile
import unittest

import numpy as np

import loop

HERE = os.path.dirname(os.path.abspath(__file__))


def run(*args):
    return subprocess.run(
        [sys.executable, HERE, *args], capture_output=True, text=True, encoding="utf-8"
    )


class CliTest(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        rng = np.random.default_rng(2)
        self.src = os.path.join(self.dir.name, "vento_original.wav")
        loop.write_wav(self.src, rng.normal(0, 0.1, (96000 * 6, 2)), 96000)

    def test_loop_writes_the_trimmed_loop_at_the_game_rate(self):
        out = os.path.join(self.dir.name, "sub", "wind.wav")
        result = run("loop", self.src, out, "--start", "1", "--end", "5", "--crossfade", "1")
        self.assertEqual(0, result.returncode, result.stderr)
        y, rate = loop.read_wav(out)
        self.assertEqual(48000, rate)
        self.assertEqual((48000 * 3, 2), y.shape)  # 4 s cut, minus 1 s of crossfade
        self.assertIn("3.00 s", result.stdout)

    def test_a_bad_crossfade_exits_with_an_error_and_writes_nothing(self):
        out = os.path.join(self.dir.name, "wind.wav")
        result = run("loop", self.src, out, "--crossfade", "4")
        self.assertNotEqual(0, result.returncode)
        self.assertFalse(os.path.exists(out))

    def test_an_unsupported_wav_exits_with_a_message_not_a_traceback(self):
        import wave

        src = os.path.join(self.dir.name, "oito_bits.wav")
        with wave.open(src, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(1)
            w.setframerate(48000)
            w.writeframes(bytes(480))
        result = run("loop", src, os.path.join(self.dir.name, "out.wav"))
        self.assertNotEqual(0, result.returncode)
        self.assertIn("erro:", result.stderr)
        self.assertNotIn("Traceback", result.stderr)


if __name__ == "__main__":
    unittest.main()
