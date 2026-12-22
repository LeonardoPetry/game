# Tests for the command line (__main__.py): the commands someone runs by hand,
# end to end on real files.
import os
import subprocess
import sys
import tempfile
import unittest

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))


def run(*args):
    return subprocess.run(
        [sys.executable, HERE, *args], capture_output=True, text=True, encoding="utf-8"
    )


class CliTest(unittest.TestCase):
    def test_surface_writes_the_material_s_texture_with_the_asked_contrast(self):
        rng = np.random.default_rng(1)
        source = os.path.join(self.dir.name, "madeira.png")
        Image.fromarray(rng.integers(40, 160, (300, 300, 3), dtype=np.uint8)).save(source)
        spreads = []
        for contrast in ("0.1", "0.3"):
            out = os.path.join(self.dir.name, f"surface_{contrast}.png")
            r = run("surface", source, out, "--contraste", contrast)
            self.assertEqual(0, r.returncode, r.stderr)
            img = np.asarray(Image.open(out))
            self.assertEqual((128, 128, 3), img.shape)
            spreads.append(img.std())
        self.assertLess(spreads[0] * 2, spreads[1])

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        rgb = np.zeros((640, 1493, 3), dtype=np.uint8)
        rgb[:, :] = (0, 255, 0)
        rgb[400:, :] = (54, 39, 32)  # a ground strip on the guide's #362720
        self.src = os.path.join(self.dir.name, "parada_teste.jpg.jpeg")
        Image.fromarray(rgb).save(self.src, "PNG")

    def test_process_writes_the_molded_png(self):
        out = os.path.join(self.dir.name, "sub", "parada_teste.png")
        result = run("process", "scenery", self.src, out)
        self.assertEqual(0, result.returncode, result.stderr)
        with Image.open(out) as img:
            self.assertEqual(("RGBA", (630, 270)), (img.mode, img.size))

    def test_report_prints_one_line_per_image_with_the_measure(self):
        result = run("report", "scenery", self.src)
        self.assertEqual(0, result.returncode, result.stderr)
        line = [l for l in result.stdout.splitlines() if "parada_teste" in l]
        self.assertEqual(1, len(line), result.stdout)
        self.assertIn("dist 0,0 ", line[0])  # the ground is exactly a guide tone

    def test_transparency_of_the_original_is_kept(self):
        # A PNG exported with a transparent background has no green to key: its own
        # alpha must survive instead of turning into an opaque black square.
        rgba = np.zeros((200, 200, 4), dtype=np.uint8)
        rgba[50:150, 50:150] = (86, 60, 49, 255)
        src = os.path.join(self.dir.name, "item_transparente.png")
        Image.fromarray(rgba, "RGBA").save(src)
        out = os.path.join(self.dir.name, "item_out.png")
        result = run("process", "item", src, out)
        self.assertEqual(0, result.returncode, result.stderr)
        with Image.open(out) as img:
            px = np.array(img)
        # Trimmed to the 100×100 figure, it fills the box up to the corner. With the
        # alpha lost, the transparent border turns black and the corner is black.
        self.assertEqual((86, 60, 49, 255), tuple(px[1, 1]))

    def test_portrait_writes_the_three_images_and_the_eye_box(self):
        rgb = np.zeros((1152, 864, 3), dtype=np.uint8)
        rgb[:, :] = (0, 255, 0)
        rgb[100:1100, 232:632] = (150, 110, 90)
        base = os.path.join(self.dir.name, "homem.jpg")
        Image.fromarray(rgb).save(base, "PNG")
        rgb[260:290, 330:410] = (40, 30, 25)  # the eyelids, in the top of the figure,
        rgb[260:290, 450:530] = (40, 30, 25)  # with the nose between them
        closed = os.path.join(self.dir.name, "homem_olhos_fechados.jpg")
        Image.fromarray(rgb).save(closed, "PNG")
        out = os.path.join(self.dir.name, "sub", "hat_man")
        result = run("portrait", base, closed, out)
        self.assertEqual(0, result.returncode, result.stderr)
        sizes = set()
        for suffix, mode in (("", "RGBA"), ("_eyes_closed", "RGBA"), ("_normal", "RGB")):
            with Image.open(out + suffix + ".png") as img:
                self.assertEqual(mode, img.mode, suffix)
                sizes.add(img.size)
        self.assertEqual(1, len(sizes), "the three images line up")
        self.assertIn("eye_rect = Rect2i(", result.stdout)
        self.assertIn("eye_points = PackedVector2Array(", result.stdout)

    def test_unknown_kind_fails_with_a_message(self):
        result = run("process", "no_such_kind", self.src, os.path.join(self.dir.name, "x.png"))
        self.assertNotEqual(0, result.returncode)
        self.assertIn("no_such_kind", result.stderr)


if __name__ == "__main__":
    unittest.main()
