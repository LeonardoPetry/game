# Tests for the command line (__main__.py), end to end on a real WAV file.
import os
import subprocess
import sys
import tempfile
import unittest

import numpy as np

import bank_voice
import loop
import murmur
from test_murmur import vowel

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

    def test_phrase_writes_the_cut_in_stereo_and_refuses_one_outside_the_sound(self):
        out = os.path.join(self.dir.name, "sub", "phrase.wav")
        result = run("phrase", self.src, out, "--start", "1", "--end", "5", "--fade", "1")
        self.assertEqual(0, result.returncode, result.stderr)
        y, rate = loop.read_wav(out)
        self.assertEqual((rate * 4, 2), y.shape)
        missing = os.path.join(self.dir.name, "missing.wav")
        self.assertNotEqual(0, run("phrase", self.src, missing, "--start", "1", "--end", "9").returncode)
        self.assertFalse(os.path.exists(missing))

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


class SyllablesCliTest(unittest.TestCase):
    """The voices' cut (card #46): a take with the script's 90 syllables, as
    tone bursts between digital silences."""

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)

    def _take(self, count):
        rate = 48000
        t = np.arange(int(rate * 0.2)) / rate
        tone = 0.3 * np.sin(2 * np.pi * 220 * t)
        parts = [np.zeros(rate)]
        for _ in range(count):
            parts += [tone, np.zeros(rate)]
        path = os.path.join(self.dir.name, "bruto.wav")
        loop.write_wav(path, np.concatenate(parts)[:, None], rate)
        return path

    def test_syllables_writes_one_file_per_syllable_at_the_voice_rate(self):
        out = os.path.join(self.dir.name, "voz")
        result = run("syllables", self._take(90), out, "--first-take", "4")
        self.assertEqual(0, result.returncode, result.stderr)
        files = sorted(os.listdir(out))
        self.assertEqual(90, len(files))
        self.assertIn("ma_4.wav", files)
        self.assertIn("fu_6.wav", files)
        y, rate = loop.read_wav(os.path.join(out, "ma_4.wav"))
        self.assertEqual(24000, rate)
        self.assertEqual(1, y.shape[1])
        self.assertIn("90 sílabas", result.stdout)

    def test_a_take_off_the_script_writes_nothing(self):
        out = os.path.join(self.dir.name, "voz")
        result = run("syllables", self._take(89), out)
        self.assertNotEqual(0, result.returncode)
        self.assertIn("89", result.stderr)
        self.assertNotIn("Traceback", result.stderr)
        self.assertFalse(os.path.exists(out))

    def test_whispers_are_cut_whatever_their_count(self):
        out = os.path.join(self.dir.name, "voz")
        result = run("syllables", self._take(27), out, "--whisper", "--first-take", "31")
        self.assertEqual(0, result.returncode, result.stderr)
        files = sorted(os.listdir(out))
        self.assertEqual(27, len(files))
        self.assertIn("whisper_31.wav", files)
        self.assertIn("whisper_57.wav", files)
        self.assertIn("27 sussurros", result.stdout)

    # REGRESSÃO — review of #46: a take cut over files already there wrote on
    # top of them, with no word: a second take with the wrong --first-take
    # replaced the first one's, and a whisper re-cut that found fewer left the
    # old tail for the bank to list.
    def test_a_cut_over_files_already_there_writes_nothing(self):
        out = os.path.join(self.dir.name, "voz")
        self.assertEqual(0, run("syllables", self._take(27), out, "--whisper").returncode)
        before = sorted(os.listdir(out))
        result = run("syllables", self._take(5), out, "--whisper", "--first-take", "26")
        self.assertNotEqual(0, result.returncode)
        self.assertIn("whisper_26.wav", result.stderr)
        self.assertNotIn("Traceback", result.stderr)
        self.assertEqual(before, sorted(os.listdir(out)))

    # Synthetic syllables: no test reads som/, which CI does not download.
    def test_murmur_writes_a_voice_and_never_over_another(self):
        cut = os.path.join(self.dir.name, "corte")
        os.makedirs(cut)
        noise = np.random.default_rng(3).normal(0, 0.05, (6000, 1))
        for n, freq in enumerate((104.0, 111.0, 118.0), start=1):
            loop.write_wav(os.path.join(cut, "ma_%d.wav" % n), vowel(freq, 0.26)[:, None], 24000)
            loop.write_wav(os.path.join(cut, "whisper_%d.wav" % n), noise, 24000)
        out = os.path.join(self.dir.name, "voz.wav")
        args = ("murmur", cut, out, "--pitch", "205", "--formant", "1.17", "--melody", "2",
                "--drift", "0.7", "--breath", "0.3", "--seconds", "3")
        result = run(*args)
        self.assertEqual(0, result.returncode, result.stderr)
        samples, rate = loop.read_wav(out)
        self.assertEqual((72000, 1), samples.shape)
        self.assertAlmostEqual(205, murmur.middle_pitch(samples[:, 0], rate), delta=30)
        again = run(*args)
        self.assertNotEqual(0, again.returncode)
        self.assertIn("já existe", again.stderr)

    def test_murmur_without_soft_syllables_exits_with_a_message(self):
        empty = os.path.join(self.dir.name, "vazia")
        os.makedirs(empty)
        result = run("murmur", empty, os.path.join(self.dir.name, "voz.wav"), "--pitch", "205", "--formant", "1",
                     "--melody", "2", "--drift", "1", "--breath", "0")
        self.assertNotEqual(0, result.returncode)
        self.assertIn("erro:", result.stderr)
        self.assertNotIn("Traceback", result.stderr)

    # The original is synthetic, under the name in the recipe: no test reads som/.
    def test_voice_writes_the_character_and_never_over_another(self):
        bank = os.path.join(self.dir.name, "vozes")
        os.makedirs(bank)
        rng = np.random.default_rng(4)
        original = os.path.join(bank, bank_voice.VOICES["bride"].original)
        loop.write_wav(original, rng.normal(0, 0.1, (24000 * 6, 1)), 24000)
        out = os.path.join(self.dir.name, "voz.wav")
        args = ("voice", "bride", out, "--originais", bank, "--seconds", "3")
        result = run(*args)
        self.assertEqual(0, result.returncode, result.stderr)
        self.assertEqual((72000, 1), loop.read_wav(out)[0].shape)
        slower = os.path.join(self.dir.name, "lenta.wav")
        self.assertEqual(0, run("voice", "bride", slower, *args[3:], "--slow", "2.5").returncode)
        self.assertFalse(np.array_equal(loop.read_wav(out)[0], loop.read_wav(slower)[0]))
        again = run(*args)
        self.assertNotEqual(0, again.returncode)
        self.assertIn("já existe", again.stderr)

    def test_voice_without_its_original_exits_with_a_message(self):
        result = run("voice", "bride", os.path.join(self.dir.name, "voz.wav"), "--originais", self.dir.name)
        self.assertNotEqual(0, result.returncode)
        self.assertIn("erro:", result.stderr)
        self.assertNotIn("Traceback", result.stderr)


if __name__ == "__main__":
    unittest.main()
