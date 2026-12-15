# Tests for the command line (__main__.py): the two commands someone runs by hand,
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

    def test_unknown_kind_fails_with_a_message(self):
        result = run("process", "creature", self.src, os.path.join(self.dir.name, "x.png"))
        self.assertNotEqual(0, result.returncode)
        self.assertIn("creature", result.stderr)


if __name__ == "__main__":
    unittest.main()
