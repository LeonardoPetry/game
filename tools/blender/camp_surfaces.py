# The surfaces the refuge's camp adds to the cabin's (card #97): bark, stone,
# cloth and straw, as colourless multipliers (tools/art_pipeline/surface.py).
#
# Drawn by noise and not from a generated picture like the cabin's four: these
# are plain grain with no motif, and a script has no license to keep.
# Each is periodic, so it repeats without a seam.
#
# Run with the pipelines' Python, not Blender's (it needs Pillow), from the root:
#   python tools/blender/camp_surfaces.py
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from art_pipeline import surface  # noqa: E402

OUT = os.path.join(ROOT, "assets", "graphics", "refuge")
N = surface.SIDE


def noise(rng, fx, fy):
    """Periodic noise: random values passed through a band of fx × fy waves."""
    white = np.fft.fft2(rng.standard_normal((N, N)))
    y, x = np.fft.fftfreq(N)[:, None] * N, np.fft.fftfreq(N)[None] * N
    a = np.fft.ifft2(white * np.exp(-((x / fx) ** 2 + (y / fy) ** 2))).real
    return (a - a.mean()) / a.std()


def bark(rng):
    # Long plates split by deep cracks along the trunk (the vertical).
    ridges = 1 - np.abs(noise(rng, 15, 3)) * 1.1
    return 0.5 - 0.3 * np.clip(ridges, 0, 1) ** 2 + 0.07 * noise(rng, 45, 12)


def stone(rng):
    pits = np.clip(noise(rng, 30, 30) - 1.0, 0, 1)
    return 0.5 + 0.1 * noise(rng, 8, 8) + 0.06 * noise(rng, 50, 50) - 0.2 * pits


def cloth(rng):
    y, x = np.mgrid[0:N, 0:N]
    weave = np.where((x + y) % 2 == 0, 1.0, -1.0) * 0.5 + np.where(y % 4 == 0, -0.6, 0.0)
    return 0.5 + 0.045 * weave + 0.09 * noise(rng, 9, 9) + 0.04 * noise(rng, 40, 10)


def straw(rng):
    return 0.5 + 0.14 * noise(rng, 50, 4) + 0.08 * noise(rng, 20, 9)


def main():
    os.makedirs(OUT, exist_ok=True)
    for index, make in enumerate((bark, stone, cloth, straw)):
        grey = np.clip(make(np.random.default_rng(970 + index)), 0.03, 1)
        # surface.multiplier crossfades BLEND of the picture away: it gets a
        # wrapped margin to spend, and the period stays whole.
        margin = round(N * surface.BLEND / (1 - surface.BLEND))
        grey = np.pad(grey, ((margin, 0), (margin, 0)), mode="wrap")
        rgb = np.repeat(np.rint(grey * 255)[..., None], 3, axis=2)
        path = os.path.join(OUT, f"surface_{make.__name__}.png")
        Image.fromarray(surface.multiplier(rgb), "L").save(path)
        print("SURFACE", os.path.relpath(path, ROOT))


if __name__ == "__main__":
    main()
