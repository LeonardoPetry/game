# PROTOTYPE (card #184), not for main: the six finds of the Feira in 3D, after
# their pictures (assets/graphics/finds/), for the stops in 3D. Each is as large
# as its picture is drawn (FindDef.height), its origin is the picture's middle and
# it faces -Y (the game's +Z, toward the carriage), so the hook aims at the same
# spot and carries it by the same point.
# Left out on purpose: any glow or mark: a find is a small thing in the view.
#
# Run: blender --background --factory-startup --python tools/blender/finds.py -- <name>...
import math
import os
import sys

import bpy  # noqa: F401
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(__file__))
import camp  # noqa: E402
import common as c  # noqa: E402
import stops  # noqa: E402
from camp import Kit  # noqa: E402

camp.FOLDER = os.path.join(c.ROOT, "assets", "graphics", "finds")
T, R = Matrix.Translation, Matrix.Rotation
STAND = R(math.pi / 2, 4, "X")


def finish(k):
    k.write(reach=0.25, ground=False, floor=0.35)


def lathe(k, at, profile, mat, sides=14):
    """Turned about the upright through `at`: (radius, height) from the foot up."""
    x, y, z = at
    return k.tube([(x, y, z + h) for _, h in profile], [r for r, _ in profile], mat, sides=sides)


def mask():
    """The grinning one: longer and wider awake than the theatre's own."""
    k = Kit("mask")
    lean = R(-0.12, 4, "X")
    stops.face_mask(k, lean @ STAND, 1.95)
    front = lean @ STAND @ Matrix.Scale(1.95, 4)
    k.tube([front @ Vector(p) for p in ((0, 0.05, 0.07), (0, 0.0, 0.092), (0, -0.022, 0.098), (0, -0.03, 0.074))], [0.012, 0.022, 0.028, 0.012], k.mask, sides=7)
    for s in (-1, 1):
        brow = [front @ Vector(p) for p in ((s * 0.012, 0.062, 0.079), (s * 0.045, 0.082, 0.072), (s * 0.08, 0.062, 0.05))]
        k.tube(brow, [0.013, 0.018, 0.008], k.mask, sides=6)
        k.tube([front @ Vector(p) for p in ((s * 0.03, -0.02, 0.078), (s * 0.062, -0.03, 0.062), (s * 0.066, -0.055, 0.052))], [0.01, 0.02, 0.008], k.mask, sides=6)
        ribbon = lambda u, v, s=s: Vector((s * (0.19 + 0.05 * v + 0.02 * math.sin(v * 5)) + (u - 0.5) * 0.03, 0.03, 0.05 - v * 0.3))  # noqa: E731
        k.sheet(ribbon, 1, 8, k.cloth_dark)
    # A crack from the brow down.
    crack = [front @ Vector(p) for p in ((0.03, 0.135, 0.036), (0.022, 0.11, 0.054), (0.04, 0.09, 0.064), (0.032, 0.066, 0.076))]
    k.tube(crack, [0.004, 0.006, 0.006, 0.003], k.black, sides=4)
    finish(k)


def page():
    """A torn leaf, crumpled once and opened again, some lines still on it."""
    k = Kit("page")
    paper = c.material("paper", "#B68F75", rough=1.0, two_sided=True)
    s = k.seed()

    def leaf(u, v):
        x, z = (u - 0.5) * 0.3, (0.5 - v) * 0.38
        fold = 0.05 * noise.noise(s + Vector((u * 3.1, v * 3.1, 0))) + 0.025 * noise.noise(s + Vector((u * 9, v * 9, 4)))
        ragged = 0.03 * noise.noise(s + Vector((u * 6, v * 6, 9)))
        return R(0.3, 4, "Y") @ Vector((x + ragged, 0.35 * x * x * 4 + fold - 0.22 * z, z + ragged))
    k.sheet(leaf, 14, 18, paper, torn=0.04, ragged=0.06)
    for i in range(7):
        v = 0.2 + i * 0.09
        ends = 0.2, (0.8 if i % 3 else 0.6)
        line = [leaf(ends[0] + (ends[1] - ends[0]) * t / 6, v) - Vector((0, 0.006, 0)) for t in range(7)]
        k.tube(line, [0.0045] * 7, k.char, sides=4)
    finish(k)


def medicine():
    k = Kit("medicine")
    glass = c.material("glass", "#46322A", rough=0.12)
    label = c.material("label", "#A98269", rough=1.0)
    low = -0.207
    w, d, h = 0.105, 0.06, 0.27
    # A flat-sided bottle: rounded corners, then shoulders to the neck.
    rows = [(0.94, 0.0), (1.0, 0.012), (1.0, h - 0.03), (0.86, h), (0.45, h + 0.03), (0.34, h + 0.045), (0.34, h + 0.08), (0.42, h + 0.085), (0.42, h + 0.1)]
    sides, verts, faces = 16, [], []
    for i, (r, z) in enumerate(rows):
        square = max(0.0, 1 - i / 4)
        for j in range(sides):
            a = 2 * math.pi * (j + 0.5) / sides
            x, y = math.cos(a), math.sin(a)
            n = (abs(x) ** (2 + 5 * square) + abs(y) ** (2 + 5 * square)) ** (-1 / (2 + 5 * square))
            verts.append((x * n * w * r, y * n * (d if i < 4 else w) * r * (1 if i != 4 else 0.8), low + z))
    for i in range(len(rows) - 1):
        for j in range(sides):
            q = (j + 1) % sides
            faces.append((i * sides + j, i * sides + q, (i + 1) * sides + q, (i + 1) * sides + j))
    faces += [tuple(reversed(range(sides))), tuple(range((len(rows) - 1) * sides, len(rows) * sides))]
    k.mesh(verts, faces, glass, smooth=False)
    k.tube([(0, 0, low + h + 0.09), (0.004, 0, low + 0.414)], [0.03, 0.036], k.cut, sides=9)
    k.sheet(lambda u, v: Vector(((u - 0.5) * 0.15, -d - 0.004 - 0.002 * math.sin(u * 9), low + 0.215 - v * 0.15)), 6, 6, label, ragged=0.08)
    k.tube([(0, -d - 0.009, low + 0.12), (0, -d - 0.009, low + 0.19)], [0.007, 0.007], k.char, sides=4)
    k.tube([(-0.035, -d - 0.009, low + 0.155), (0.035, -d - 0.009, low + 0.155)], [0.007, 0.007], k.char, sides=4)
    finish(k)


def candles():
    """A cut-down box with stubs of candles standing in it."""
    k = Kit("candles")
    low = -0.233
    for y in (-0.12, 0.12):
        for i in range(2):
            k.plank((-0.19, y, low + 0.055 + i * 0.105), (0.19, y, low + 0.055 + i * 0.105), 0.1, 0.02, (k.wood, k.pale)[i], face=(0, y, 0), chip=0.012)
    for x in (-0.18, 0.18):
        k.plank((x, -0.12, low + 0.1), (x, 0.12, low + 0.1), 0.2, 0.02, k.dark, face=(x, 0, 0), chip=0.01)
    k.plank((-0.18, 0, low + 0.015), (0.18, 0, low + 0.015), 0.22, 0.02, k.dark, face=(0, 0, 1), chip=0)
    for i, (x, y, top) in enumerate(((-0.12, -0.05, 0.33), (-0.05, 0.03, 0.44), (0.01, -0.06, 0.4), (0.06, 0.05, 0.36), (0.12, -0.03, 0.3), (-0.13, 0.06, 0.28))):
        lean = k.r(-0.03, 0.03)
        k.tube([(x, y, low + 0.03), (x + lean * 0.5, y, low + top * 0.6), (x + lean, y, low + top)], [0.029, 0.028, 0.024], k.mask, sides=8, rough=0.15)
        k.tube([(x + lean, y, low + top - 0.004), (x + lean + 0.006, y, low + top + 0.026)], [0.004, 0.003], k.char, sides=4)
    finish(k)


def lamp_oil():
    """A dented can with a long spout and a bowed handle."""
    k = Kit("lamp_oil")
    low = -0.25
    tin = c.material("tin", "#563C31", metallic=0.6, rough=0.4, surface="iron")
    lathe(k, (0.03, 0, low), [(0.155, 0.0), (0.17, 0.012), (0.165, 0.03), (0.17, 0.15), (0.165, 0.22), (0.15, 0.24), (0.075, 0.33), (0.06, 0.345), (0.06, 0.385), (0.072, 0.39), (0.07, 0.41), (0.02, 0.425)], tin)
    lathe(k, (0.03, 0, low), [(0.172, 0.2), (0.176, 0.21), (0.172, 0.222)], k.iron)
    k.tube([(-0.09, 0, low + 0.17), (-0.17, -0.01, low + 0.3), (-0.21, -0.02, low + 0.43), (-0.26, -0.03, low + 0.49)], [0.036, 0.024, 0.016, 0.018], tin, sides=8)
    k.tube([(0.06, 0, low + 0.4), (0.15, 0, low + 0.41), (0.23, 0, low + 0.35), (0.235, 0, low + 0.22), (0.19, 0, low + 0.13)], [0.012] * 5, k.iron, sides=6)
    finish(k)


def food():
    """A torn loaf and a tin beside it."""
    k = Kit("food")
    crust = c.material("crust", "#6F5244", rough=0.95, surface="bark")
    crumb = c.material("crumb", "#A98269", rough=1.0)
    low = -0.15
    k.tube([(-0.31, 0.02, low + 0.08), (-0.27, 0.015, low + 0.095), (-0.18, 0.01, low + 0.115), (-0.08, 0, low + 0.115), (0.0, -0.01, low + 0.1), (0.03, -0.012, low + 0.098)], [0.03, 0.085, 0.118, 0.12, 0.1, 0.085], crust, sides=12, rough=0.12)
    k.tube([(0.02, -0.012, low + 0.098), (0.045, -0.014, low + 0.097)], [0.082, 0.06], crumb, sides=10, rough=0.35)
    for i in range(3):
        x = -0.22 + i * 0.075
        k.tube([(x - 0.02, -0.06, low + 0.2), (x + 0.01, 0.0, low + 0.234), (x + 0.03, 0.06, low + 0.205)], [0.008, 0.012, 0.008], crumb, sides=5)
    k.rock((0.09, -0.09, low + 0.02), 0.03, crumb, detail=1)
    tin = c.material("tin", "#563C31", metallic=0.6, rough=0.4, surface="iron")
    lathe(k, (0.215, 0.03, low), [(0.082, 0.0), (0.09, 0.006), (0.084, 0.02), (0.084, 0.23), (0.09, 0.244), (0.08, 0.25)], tin, sides=14)
    lathe(k, (0.215, 0.03, low), [(0.0865, 0.06), (0.0865, 0.185)], c.material("label", "#8C6954", rough=1.0), sides=14)
    finish(k)


FINDS = {"mask": mask, "page": page, "medicine": medicine, "candles": candles, "lamp_oil": lamp_oil, "food": food}

if __name__ == "__main__":
    named = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for find in named or FINDS:
        FINDS[find]()
