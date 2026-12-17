# Tests for the gap board (prancha.py, card #71): everything after the capture,
# on fake captures, since the capture itself needs Godot with a window.
import json
import os
import subprocess
import sys
import re
import tempfile
import unittest
from unittest import mock

import numpy as np
from PIL import Image

import prancha

HERE = os.path.dirname(os.path.abspath(__file__))
SIZE = (40, 30)
STATES = ["base", "brilho", "relampago", "relampago_sem_sombra"]


def fake_capture(folder, angles=(0, 10, 26), current=26):
    """A capture of one visitor: the door is a dark field, and each angle opens
    a bright strip whose width grows with the angle, at x 20 to 20 + angle // 5."""
    metrics = {}
    for angle in angles:
        tag = f"test_knocker_{angle:02d}"
        rgb = np.zeros((SIZE[1], SIZE[0], 3), dtype=np.uint8)
        rgb[5:25, 20 : 20 + angle // 5] = (200, 180, 150)
        for state in STATES + ["tela"]:
            Image.fromarray(rgb).save(os.path.join(folder, f"{tag}_{state}.png"))
        # The raised lantern and the lightning light the whole cabin, not only
        # the gap.
        lit = np.clip(rgb.astype(int) + 40, 0, 255).astype(np.uint8)
        for state in ["brilho", "relampago", "relampago_sem_sombra"]:
            Image.fromarray(lit).save(os.path.join(folder, f"{tag}_{state}.png"))
        for i in range(prancha.ANIM_FRAMES):
            frame = rgb.copy()
            frame[5, 20] = (i * 10, 0, 0)
            Image.fromarray(frame).save(os.path.join(folder, f"{tag}_anim_{i:02d}.png"))
        metrics[str(angle)] = {name: angle for name, _label, _why in prancha.METRICS}
    manifest = {
        "origem": "fix/71 abc1234",
        "escala": 3,
        "angulo_atual": current,
        "angulos": list(angles),
        "tela": list(SIZE),
        "visitantes": [{"chave": "test_knocker", "id": "visitor.test_knocker", "nome": "Visitante de teste", "medidas": metrics}],
    }
    with open(os.path.join(folder, prancha.MANIFEST), "w", encoding="utf-8") as f:
        json.dump(manifest, f)
    return manifest


def page_json(html):
    start = html.index(prancha.DATA_MARK) + len(prancha.DATA_MARK)
    return json.loads(html[start : html.index(prancha.DATA_END, start)])


class ParseAnglesTest(unittest.TestCase):
    def test_sorted_without_repeats(self):
        self.assertEqual(prancha.parse_angles("26, 10,14,10"), [10, 14, 26])

    def test_rejects_what_is_not_an_open_gap(self):
        for text in ["", "abc", "0", "90", "10,,14", "-5"]:
            with self.subTest(text=text), self.assertRaises(ValueError):
                prancha.parse_angles(text)


class ChangedBoxTest(unittest.TestCase):
    def test_pads_the_pixels_that_changed_and_stays_on_screen(self):
        reference = np.zeros((10, 20, 3), dtype=np.uint8)
        image = reference.copy()
        image[3, 5] = 1
        image[6, 8] = 1
        self.assertEqual(prancha.changed_box(reference, [image], margin=2), (3, 1, 11, 9))
        self.assertEqual(prancha.changed_box(reference, [image], margin=50), (0, 0, 20, 10))

    def test_box_of_several_images_covers_them_all(self):
        reference = np.zeros((10, 20, 3), dtype=np.uint8)
        left, right = reference.copy(), reference.copy()
        left[2, 1] = 9
        right[7, 18] = 9
        self.assertEqual(prancha.changed_box(reference, [left, right], margin=0), (1, 2, 19, 8))

    def test_nothing_changed_is_none(self):
        reference = np.zeros((10, 20, 3), dtype=np.uint8)
        self.assertIsNone(prancha.changed_box(reference, [reference.copy()], margin=2))


class AnimTest(unittest.TestCase):
    def test_the_blink_frames_are_quick_and_the_breath_keeps_its_period(self):
        durations = prancha.anim_durations()
        self.assertEqual(len(durations), prancha.ANIM_FRAMES)
        for i in prancha.BLINK_FRAMES:
            self.assertEqual(durations[i], prancha.BLINK_MS)
        others = [d for i, d in enumerate(durations) if i not in prancha.BLINK_FRAMES]
        self.assertEqual(len(set(others)), 1)
        self.assertAlmostEqual(sum(durations), prancha.BREATH_MS, delta=len(durations))


class RenderPageTest(unittest.TestCase):
    TEMPLATE = f"<p>antes</p><script>const D={prancha.DATA_MARK}null{prancha.DATA_END};</script>"

    def test_data_cannot_close_the_script(self):
        data = {"nome": "</script><b>x</b>", "n": [1, 2]}
        html = prancha.render_page(self.TEMPLATE, data)
        self.assertEqual(html.count("</script>"), 1)
        self.assertEqual(page_json(html), data)

    def test_a_template_without_the_mark_is_refused(self):
        with self.assertRaises(ValueError):
            prancha.render_page("<p>sem dados</p>", {})


class BuildTest(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.capture = os.path.join(self.dir.name, "captura")
        self.out = os.path.join(self.dir.name, "pagina")
        os.makedirs(self.capture)
        fake_capture(self.capture)

    def test_crops_every_image_to_what_the_gap_changes(self):
        # Not to what the lantern or the lightning light: they reach the whole
        # cabin, and the crop would be the whole screen.
        page = prancha.build(self.capture, self.out)
        self.assertTrue(os.path.isfile(page))
        # The widest strip (26°: x 20 to 25, y 5 to 25) plus the margin.
        m = prancha.CROP_MARGIN
        box = (max(20 - m, 0), max(5 - m, 0), min(25 + m, SIZE[0]), min(25 + m, SIZE[1]))
        with Image.open(os.path.join(self.out, "img", "test_knocker_26_base.png")) as img:
            self.assertEqual(img.size, (box[2] - box[0], box[3] - box[1]))
        with Image.open(os.path.join(self.out, "img", "test_knocker_26_tela.png")) as img:
            self.assertEqual(img.size, SIZE)
        with Image.open(os.path.join(self.out, "img", "test_knocker_10_anim.gif")) as gif:
            self.assertEqual(gif.n_frames, prancha.ANIM_FRAMES)

    def test_the_page_carries_the_open_angles_and_the_current_one(self):
        with open(prancha.build(self.capture, self.out), encoding="utf-8") as f:
            data = page_json(f.read())
        self.assertEqual(data["angulos"], [10, 26])
        self.assertEqual(data["angulo_atual"], 26)
        # The checkout the capture ran on, kept in the manifest, not the one
        # checked out when the page is rebuilt (--so-pagina).
        self.assertEqual(data["origem"], "fix/71 abc1234")
        # The shader dithers at the window's scale: numbers taken at 2× do not
        # compare with 3×, so the page says which one it shows.
        self.assertEqual(data["escala"], 3)
        self.assertEqual(data["visitantes"][0]["medidas"]["10"]["figura_px"], 10)
        self.assertEqual([s[0] for s in data["estados"]], [s for s, _label in prancha.STATES])

    def test_a_capture_without_the_closed_door_is_refused(self):
        os.remove(os.path.join(self.capture, "test_knocker_00_base.png"))
        with self.assertRaises(FileNotFoundError):
            prancha.build(self.capture, self.out)

    def test_stamping_the_origin_keeps_the_rest_of_the_manifest(self):
        prancha.stamp_origin(self.capture, "main def5678")
        with open(os.path.join(self.capture, prancha.MANIFEST), encoding="utf-8") as f:
            manifest = json.load(f)
        self.assertEqual(manifest["origem"], "main def5678")
        self.assertEqual(manifest["angulo_atual"], 26)


class CaptureTest(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.capture = os.path.join(self.dir.name, "captura")
        os.makedirs(self.capture)
        self.stale = os.path.join(self.capture, "velho_10_base.png")
        open(self.stale, "w").close()

    def test_starts_from_an_empty_folder_and_gives_godot_its_full_path(self):
        done = subprocess.CompletedProcess([], 0, "ok", "")
        with mock.patch.object(prancha.subprocess, "run", return_value=done) as run:
            code, _log = prancha.capture("godot.exe", "repo", self.capture, [10, 26], [])
        self.assertEqual(code, 0)
        self.assertFalse(os.path.exists(self.stale), "a file of the last capture stayed")
        self.assertIn(os.path.abspath(self.capture), run.call_args.args[0])

    def test_a_capture_that_hangs_returns_what_godot_said(self):
        hung = subprocess.TimeoutExpired(["godot"], prancha.CAPTURE_TIMEOUT_S, output="ERROR: Node not found")
        with mock.patch.object(prancha.subprocess, "run", side_effect=hung):
            code, log = prancha.capture("godot.exe", "repo", self.capture, [10], [])
        self.assertNotEqual(code, 0)
        self.assertIn("Node not found", log)

    def test_a_godot_that_does_not_exist_is_an_error_not_a_traceback(self):
        code, log = prancha.capture(os.path.join(self.dir.name, "nao-existe.exe"), "repo", self.capture, [10], [])
        self.assertNotEqual(code, 0)
        self.assertIn("nao-existe.exe", log)


class ParityTest(unittest.TestCase):
    def test_the_capture_and_the_page_agree_on_the_breathing_gif(self):
        with open(prancha.CAPTURE_SCRIPT, encoding="utf-8") as f:
            script = f.read()
        frames = int(re.search(r"const ANIM_FRAMES := (\d+)", script).group(1))
        blink = re.search(r"const BLINK_FRAMES: Array\[int\] = \[([^\]]*)\]", script).group(1)
        self.assertEqual(frames, prancha.ANIM_FRAMES)
        self.assertEqual(tuple(int(n) for n in blink.split(",")), prancha.BLINK_FRAMES)


class CliTest(unittest.TestCase):
    def run_cli(self, *args, env=None):
        return subprocess.run(
            [sys.executable, HERE, "prancha", *args],
            capture_output=True, text=True, encoding="utf-8", env=env,
        )

    def test_only_the_page_from_an_existing_capture(self):
        with tempfile.TemporaryDirectory() as folder:
            capture = os.path.join(folder, prancha.CAPTURE_DIR)
            os.makedirs(capture)
            fake_capture(capture)
            done = self.run_cli("--so-pagina", "--saida", folder)
            self.assertEqual(done.returncode, 0, done.stderr)
            self.assertTrue(os.path.isfile(os.path.join(folder, "index.html")))

    def test_capturing_without_godot_says_how_to_point_to_it(self):
        env = {k: v for k, v in os.environ.items() if k != "GODOT"}
        with tempfile.TemporaryDirectory() as folder:
            done = self.run_cli("--saida", folder, env=env)
        self.assertEqual(done.returncode, 2)
        self.assertIn("GODOT", done.stderr)

    def test_a_relative_output_is_the_same_folder_for_python_and_godot(self):
        # Godot runs with --path <repo>, from another folder than Python.
        with tempfile.TemporaryDirectory() as folder:
            done = subprocess.run(
                [sys.executable, HERE, "prancha", "--godot", "nao-existe.exe", "--saida", "rel"],
                capture_output=True, text=True, encoding="utf-8", cwd=folder,
            )
        self.assertEqual(done.returncode, 1)
        self.assertIn(os.path.join(folder, "rel", prancha.CAPTURE_DIR), done.stderr)

    def test_bad_angles_stop_before_godot(self):
        with tempfile.TemporaryDirectory() as folder:
            done = self.run_cli("--godot", "nao-existe.exe", "--angulos", "10,95", "--saida", folder)
        self.assertEqual(done.returncode, 2)
        self.assertIn("95", done.stderr)


if __name__ == "__main__":
    unittest.main()
