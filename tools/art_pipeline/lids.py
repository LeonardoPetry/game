# The eyes-closed variant of a portrait, painted instead of generated (cards #193
# and #194): over each eye, the skin of the cheek under it and the
# line of the lashes. The game lays only the eye box of the variant over the
# base when someone blinks (game/door/portrait.gdshader), and there an eye is about
# seven pixels wide: a lid this simple is all that is seen.
#
# Left out on purpose: finding the eyes. Whoever makes the portrait gives their
# boxes, read off the original.
#
# Usage: python tools/art_pipeline/lids.py <portrait> <output.png> x0,y0,x1,y1[,glass] x0,y0,x1,y1[,glass]
import sys

import numpy as np
from PIL import Image

# How much darker than the skin round it: the eye's socket is in shadow.
LID = 0.9
LASHES = np.array([44.0, 30.0, 24.0])
# The lashes' line, down the box, at the corners and in the middle.
CORNER, MIDDLE = 0.5, 0.74
# Light on glass in front of the eye is this much brighter than what is round it.
GLINT = 40


def close(rgb, box, glass=False):
    """`rgb` with the eye inside `box` (x0, y0, x1, y1) shut. With `glass`, the
    bright scratches over the eye stay in front of the lid."""
    x0, y0, x1, y1 = box
    out = rgb.astype(float).copy()
    ys, xs = np.mgrid[y0:y1, x0:x1]
    u = (xs + 0.5 - (x0 + x1) / 2) / ((x1 - x0) / 2)
    v = (ys + 0.5 - y0) / (y1 - y0)
    # The cheek's skin: right round the eye, the socket's shadow made a lid as dark
    # as the open eye, and at the game's size nobody saw the blink.
    high = y1 - y0
    cheek = np.median(out[y1 + high // 2:y1 + high * 3 // 2, x0:x1].reshape(-1, 3), axis=0)
    lid = cheek * (LID * (1 - 0.18 * u ** 2) * (0.82 + 0.18 * np.sin(np.pi * np.clip(v / 0.8, 0, 1))))[..., None]
    line = CORNER + (MIDDLE - CORNER) * (1 - u ** 2)
    thick = 1.5 / (y1 - y0)
    dark = np.clip(1.6 - np.abs(v - line) / thick, 0, 1)[..., None] * 0.9
    lid = lid * (1 - dark) + LASHES * dark
    cover = np.clip((1 - (u ** 2 + ((v - 0.5) * 2) ** 2)) * 4, 0, 1)
    if glass:
        grey = rgb.astype(float).mean(axis=-1)
        around = np.median([grey[y0 + dy:y1 + dy, x0 + dx:x1 + dx] for dy in (-3, 0, 3) for dx in (-3, 0, 3)], axis=0)
        cover = np.where(grey[y0:y1, x0:x1] - around > GLINT, 0, cover)
    region = out[y0:y1, x0:x1]
    out[y0:y1, x0:x1] = region + (lid - region) * cover[..., None]
    return np.clip(np.round(out), 0, 255).astype(np.uint8)


def main(args):
    source, output, *boxes = args
    rgb = np.asarray(Image.open(source).convert("RGB"))
    for box in boxes:
        x0, y0, x1, y1, *glass = box.split(",")
        rgb = close(rgb, (int(x0), int(y0), int(x1), int(y1)), glass == ["glass"])
    Image.fromarray(rgb).save(output)


if __name__ == "__main__":
    main(sys.argv[1:])
