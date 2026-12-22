# PROTOTYPE (card #184), not for main: the Feira's stops in 3D, after their
# paintings (assets/graphics/stop/feira/), built with the camp's kit (camp.py)
# so they wear the same wood, cloth and iron as the road around them.
#
# Every stop faces -Y (the game's +Z, toward the carriage) with its origin on the
# ground. What the game marks red is a "red_" object, as in camp.py.
# Left out on purpose: lights and flames (game/stop/stop_model.gd), and anything
# that turns: whether the carousel moves is card #153's.
#
# Run: blender --background --factory-startup --python tools/blender/stops.py -- <name>...
import math
import os
import sys

import bpy  # noqa: F401
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(__file__))
import camp  # noqa: E402
import common as c  # noqa: E402
from camp import UP, Kit  # noqa: E402

camp.FOLDER = os.path.join(c.ROOT, "assets", "graphics", "stop", "models")
T, R = Matrix.Translation, Matrix.Rotation


def face_mask(k, at, size, sad=False):
    """A theatre mask, 0.28 m tall at size 1, facing at's +Z."""
    rings, sides = 6, 12
    m = at @ Matrix.Scale(size, 4)
    verts = [(0, 0, 0.075)]
    for i in range(1, rings + 1):
        t = i / rings
        for j in range(sides):
            a = 2 * math.pi * j / sides
            low = 0.8 if math.sin(a) < 0 else 1.0
            verts.append((math.cos(a) * 0.1 * t * (low if t > 0.6 else 1), math.sin(a) * 0.14 * t, 0.075 * (1 - t ** 2.4)))
    faces = [(0, 1 + j, 1 + (j + 1) % sides) for j in range(sides)]
    faces += [(1 + i * sides + j, 1 + (i + 1) * sides + j, 1 + (i + 1) * sides + (j + 1) % sides, 1 + i * sides + (j + 1) % sides) for i in range(rings - 1) for j in range(sides)]
    k.mesh(verts, faces, k.mask, m, smooth=True)
    tilt = -0.012 if sad else 0.008
    for x in (-1, 1):
        eye = [(x * 0.014, 0.02, 0.082), (x * 0.066, 0.02 + tilt, 0.066), (x * 0.056, 0.056 + tilt, 0.062), (x * 0.022, 0.05, 0.078)]
        k.mesh(eye, [(0, 1, 2, 3) if x > 0 else (3, 2, 1, 0)], k.black, m)
    s = -1 if sad else 1
    mid = -0.062
    mouth = [(-0.055, mid + 0.02 * s, 0.069), (0, mid - 0.012 * s, 0.078), (0.055, mid + 0.02 * s, 0.069), (0.032, mid - 0.018 * s, 0.069), (0, mid - 0.036 * s, 0.069), (-0.032, mid - 0.018 * s, 0.069)]
    flat = [(1, 0, 5, 4), (2, 1, 4, 3)]
    k.mesh(mouth, [f if s > 0 else f[::-1] for f in flat], k.black, m)


def wall(k, a, b, z0, z1, mats, face, wide=0.24, gaps=(), chip=0.05):
    """Upright planks side by side from a to b (x, y), each a little its own way."""
    a, b = Vector((*a, 0)), Vector((*b, 0))
    n = max(1, round((b - a).length / wide))
    step = (b - a) / n
    for i in range(n):
        if i in gaps:
            continue
        p = a + step * (i + 0.5)
        k.plank(p + UP * (z0 + k.r(-0.02, 0.01)), p + UP * (z1 + k.r(-0.05, 0.05)) + step * k.r(-0.05, 0.05), step.length * 0.97, 0.035, k.rng.choice(mats), face=face, chip=chip)


def lantern(k, at):
    """A hanging lamp, its hook at `at`; the glass is red, 0.32 m under it."""
    x, y, top = at
    k.tube([(x, y, top), (x, y, top - 0.16)], [0.008, 0.008], k.iron, sides=4)

    def lathe(profile, mat, into=None):
        k.tube([(x, y, top + z) for _, z in profile], [r for r, _ in profile], mat, sides=9, smooth=False, into=into)
    lathe([(0.02, -0.15), (0.05, -0.18), (0.12, -0.23), (0.125, -0.245)], k.iron)
    lathe([(0.1, -0.47), (0.11, -0.49), (0.11, -0.52), (0.08, -0.54)], k.iron)
    lathe([(0.07, -0.47), (0.09, -0.4), (0.09, -0.31), (0.065, -0.245)], k.cloth, into=k.reds)
    for i in range(4):
        a = math.pi / 4 + math.pi / 2 * i
        dx, dy = math.cos(a) * 0.105, math.sin(a) * 0.105
        k.tube([(x + dx, y + dy, top - 0.48), (x + dx, y + dy, top - 0.24)], [0.008, 0.008], k.iron, sides=4)


def mask_theater():
    """Built by theater.py, which hangs Tripo's mask where face_mask() is called."""
    k = Kit("mask_theater")
    theater_booth(k)
    theater_dressing(k)
    k.write(reach=1.1, floor=0.25)


def theater_booth(k):
    w, front, back = 2.75, -0.9, 1.3
    mats = (k.wood, k.wood, k.dark, k.pale)
    # The frame.
    for x in (-w, w):
        for y, h in ((front, 4.55), (back, 4.1)):
            k.plank((x, y, -0.2), (x + k.r(-0.05, 0.05), y, h), 0.24, 0.2, k.dark, face=(0, -1, 0))
    k.plank((-w - 0.35, front - 0.06, 4.3), (w + 0.4, front - 0.06, 4.24), 0.26, 0.16, k.dark, face=(0, -1, 0))
    for s in (-1, 1):
        k.plank((s * w, front - 0.1, 3.55), (s * (w - 0.75), front - 0.1, 4.2), 0.13, 0.07, k.pale, face=(0, -1, 0))
        k.plank((s * (w + 0.75), front - 0.3, -0.05), (s * (w + 0.02), front, 2.1), 0.14, 0.08, k.dark, face=(0, -1, 0))
        k.plank((s * (w + 0.9), 0.5, -0.05), (s * (w + 0.05), 0.5, 2.6), 0.14, 0.08, k.wood, face=(0, -1, 0))
    # The front: under the counter, both sides of the mouth and over it.
    wall(k, (-w, front), (w, front), 0, 1.62, mats, (0, -1, 0), gaps=(5,), chip=0.08)
    wall(k, (-w, front), (-1.4, front), 1.62, 4.2, mats, (0, -1, 0))
    wall(k, (1.4, front), (w, front), 1.62, 4.2, mats, (0, -1, 0))
    wall(k, (-1.4, front), (1.4, front), 3.3, 4.2, mats, (0, -1, 0))
    for z, l, r in ((3.02, -1.36, 1.0), (2.2, -1.5, 1.0), (2.62, 1.0, 1.0)):
        s = -1 if l < 0 else 1
        k.plank((s * (w + 0.22), front - 0.05, z), (s * 1.42, front - 0.05, z + k.r(-0.12, 0.12)), 0.17, 0.035, k.rng.choice(mats), face=(0, -1, 0), chip=0.1)
    k.plank((-0.75, front - 0.06, 3.82), (0.8, front - 0.06, 3.86), 0.36, 0.05, k.pale, face=(0, -1, 0), chip=0.05)
    k.plank((-1.5, front - 0.1, 3.36), (1.52, front - 0.1, 3.34), 0.17, 0.12, k.dark, face=(0, -1, 0))
    for s in (-1, 1):
        k.plank((s * 1.42, front - 0.08, 1.62), (s * 1.42, front - 0.08, 3.4), 0.16, 0.1, k.dark, face=(0, -1, 0))
    for i in range(3):
        k.plank((-1.7, front - 0.24 + i * 0.2, 1.66), (1.72, front - 0.24 + i * 0.2, 1.65), 0.19, 0.06, k.rng.choice((k.pale, k.wood)), face=(0, 0, 1), chip=0.05)
    # The room behind the mouth: a floor, a dark back and the walls.
    k.mesh([(-w, front + 0.05, 1.6), (w, front + 0.05, 1.6), (w, back, 1.6), (-w, back, 1.6)], [(0, 1, 2, 3)], k.dark)
    k.mesh([(-w, back - 0.06, 0), (w, back - 0.06, 0), (w, back - 0.06, 4.1), (-w, back - 0.06, 4.1)], [(0, 1, 2, 3)], k.black)
    for s in (-1, 1):
        wall(k, (s * w, front), (s * w, back), 0, 4.15, mats, (s, 0, 0), gaps=(4,) if s > 0 else (), chip=0.07)
        inner = [(s * 1.75, front + 0.06, 1.6), (s * 1.75, back, 1.6), (s * 1.75, back, 4.0), (s * 1.75, front + 0.06, 4.0)]
        k.mesh(inner, [(0, 1, 2, 3) if s < 0 else (3, 2, 1, 0)], k.black)
    wall(k, (-w, back), (w, back), 0, 4.0, mats, (0, 1, 0))
    for i in range(8):
        y = front - 0.25 + i * 0.36
        k.plank((-w - 0.3 + k.r(-0.1, 0.1), y, 4.45 - i * 0.05), (w + 0.3 + k.r(-0.4, 0.15), y, 4.42 - i * 0.05 + k.r(-0.05, 0.06)), 0.34, 0.04, k.rng.choice(mats), face=(0, 0, 1), chip=0.12)


def theater_dressing(k):
    """The curtain, the candle, the masks and the bench, before a wall at y -0.9."""
    front = -0.9
    # The curtain, tied back to both sides, and its valance.
    for s in (-1, 1):
        def side(u, v, s=s):
            # Gathered by a cord two thirds down, falling loose under it.
            tied = 1 - 0.68 * math.exp(-((v - 0.66) / 0.3) ** 2)
            x = s * (1.38 - u * (1.02 - 0.3 * v) * tied)
            return Vector((x, front + 0.16 + 0.055 * math.sin(u * 26 + v * 2) + 0.03 * noise.noise(Vector((u * 5, v * 5, s))), 3.36 - v * 1.7))
        k.sheet(side, 34, 16, k.cloth, torn=0.12, ragged=0.1, into=k.reds)
    k.sheet(lambda u, v: Vector((-1.4 + 2.8 * u, front + 0.1 + 0.04 * math.sin(u * 60), 3.42 - v * (0.22 + 0.24 * abs(math.sin(u * math.pi * 3)))) ), 60, 6, k.cloth, ragged=0.15, into=k.reds)
    # The candle on the counter.
    k.tube([(0.55, front - 0.1, 1.69), (0.55, front - 0.1, 1.72)], [0.09, 0.08], k.iron, sides=9)
    k.tube([(0.55, front - 0.1, 1.71), (0.56, front - 0.1, 1.86), (0.55, front - 0.1, 1.97)], [0.045, 0.04, 0.036], k.mask, sides=8, rough=0.2)
    # The masks, each hung a little crooked.
    stand = R(math.pi / 2, 4, "X")
    spots = [(-2.4, 2.75), (-1.86, 2.68), (-2.42, 2.02), (-1.88, 2.05), (1.86, 2.75), (2.4, 2.72), (1.92, 2.06), (2.42, 1.98), (-1.85, 1.2), (-1.28, 1.08), (-0.75, 1.14), (0.5, 1.2), (1.0, 1.1), (1.8, 1.25), (-2.45, 1.3), (2.38, 3.35), (-2.1, 3.4)]
    for i, (x, z) in enumerate(spots):
        k.tube([(x, front - 0.03, z + 0.27), (x, front - 0.09, z + 0.27)], [0.012, 0.012], k.iron, sides=4)
        face_mask(k, T((x, front - 0.07, z)) @ R(k.r(-0.22, 0.22), 4, "Y") @ R(k.r(-0.12, 0.05), 4, "X") @ stand, k.r(1.65, 1.95), sad=i % 3 == 1)
    # The bench on its side before it.
    lay = T((1.25, front - 1.35, 0.28)) @ R(0.35, 4, "Z") @ R(1.2, 4, "X")
    before = len(k.parts)
    for i in range(2):
        k.plank((-1.0, -0.13 + i * 0.25, 0.2), (1.0, -0.13 + i * 0.25, 0.2), 0.23, 0.05, k.pale, face=(0, 0, 1))
    for x in (-0.8, 0.8):
        for y in (-0.18, 0.18):
            k.plank((x, y, 0.18), (x, y * 1.4, -0.28), 0.09, 0.07, k.dark, face=(1, 0, 0))
    for obj in k.parts[before:]:
        obj.matrix_world = lay @ obj.matrix_world


def horse(k, at, mat, trim, gallop=0.0):
    """A carved horse 1.6 m long, galloping toward +X, its belly at z 0.9."""
    before = len(k.parts)
    k.tube([(-0.62, 0, 1.03), (-0.5, 0, 1.03), (-0.25, 0, 0.99), (0.1, 0, 0.98), (0.4, 0, 1.04), (0.58, 0, 1.1)], [0.1, 0.22, 0.215, 0.2, 0.225, 0.13], mat, sides=11)
    k.tube([(0.42, 0, 1.08), (0.6, 0, 1.32), (0.76, 0, 1.55), (0.84, 0, 1.68)], [0.2, 0.15, 0.11, 0.09], mat, sides=9)
    k.tube([(0.76, 0, 1.68), (0.88, 0, 1.64), (1.04, 0, 1.5), (1.15, 0, 1.4)], [0.075, 0.105, 0.07, 0.05], mat, sides=8)
    for s in (-1, 1):
        k.tube([(0.79, s * 0.045, 1.72), (0.8, s * 0.055, 1.85)], [0.028, 0.006], mat, sides=5)
        k.mesh([(0.9, s * 0.098, 1.62), (0.95, s * 0.092, 1.6), (0.93, s * 0.09, 1.645)], [(0, 1, 2) if s < 0 else (2, 1, 0)], k.black)
        g = gallop * s
        k.tube([(0.44, s * 0.12, 1.0), (0.72 + g, s * 0.13, 0.84), (0.62 + g, s * 0.13, 0.58), (0.52 + g, s * 0.13, 0.5)], [0.1, 0.062, 0.042, 0.055], mat, sides=7)
        k.tube([(-0.5, s * 0.12, 1.0), (-0.62 - g, s * 0.13, 0.76), (-0.86 - g, s * 0.13, 0.6), (-1.0 - g, s * 0.13, 0.44)], [0.13, 0.07, 0.045, 0.055], mat, sides=7)
    k.sheet(lambda u, v: Vector((0.36 + 0.46 * u - 0.12 * v, 0.03 * math.sin(u * 22), 1.26 + 0.56 * u - v * 0.02 + 0.1 * (1 - v))), 9, 3, trim, ragged=0.1)
    k.tube([(-0.6, 0, 1.12), (-0.8, 0, 1.14), (-0.98, 0, 0.98), (-1.04, 0, 0.74)], [0.035, 0.06, 0.055, 0.01], trim, sides=6, rough=0.3)
    k.tube([(-0.24, 0, 1.0), (-0.1, 0, 1.0), (0.1, 0, 1.0), (0.2, 0, 1.03)], [0.225, 0.232, 0.222, 0.225], trim, sides=11)
    for obj in k.parts[before:]:
        obj.matrix_world = at @ obj.matrix_world


def carousel():
    """Built by carousel.py, which stands Tripo's horse where horse() is called."""
    k = Kit("carousel")
    far, n = 3.9, 18

    def ring(profile, mat, sides=n * 2):
        k.tube([(0, 0, z) for _, z in profile], [r for r, _ in profile], mat, sides=sides, smooth=False)
    ring([(far + 0.5, -0.1), (far + 0.5, 0.2)], k.dark)
    ring([(far + 0.12, 0.2), (far + 0.12, 0.46)], k.wood)
    for i in range(44):
        a = 2 * math.pi * i / 44
        d = Vector((math.cos(a), math.sin(a), 0))
        k.plank(d * 1.0 + UP * 0.47, d * (far + 0.2) + UP * (0.47 + k.r(-0.01, 0.015)), 0.5, 0.03, k.rng.choice((k.wood, k.pale, k.dark)), face=(0, 0, 1), cells=2)
    # The column, and the trunk it opens into under the roof.
    ring([(0.95, 0.4), (1.0, 0.6), (0.8, 0.75), (0.8, 2.3), (1.15, 2.9), (1.7, 3.5)], k.dark, sides=12)
    for i in range(12):
        a = 2 * math.pi * (i + 0.5) / 12
        d = Vector((math.cos(a), math.sin(a), 0))
        k.plank(d * 0.8 + UP * 0.7, d * 0.8 + UP * 2.35, 0.3, 0.05, k.rng.choice((k.wood, k.pale)), face=d)
        k.plank(d * 0.82 + UP * 2.3, d * 1.6 + UP * 3.45, 0.42, 0.05, k.rng.choice((k.wood, k.dark)), face=d)
    ring([(far, 3.42), (far, 3.5)], k.black)
    # The rim: painted boards with a crest on each, one hanging loose.
    for i in range(n):
        a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        p, q = (Vector((math.cos(a) * (far + 0.12), math.sin(a) * (far + 0.12), 0)) for a in (a0, a1))
        d = (p + q).normalized()
        drop = 0.3 if i == 12 else 0.0
        k.plank(p + UP * 3.72, q + UP * (3.72 - drop), 0.62, 0.05, k.pale if i % 2 else k.cut, face=d, chip=0.02)
        for z in (3.42, 4.03):
            k.plank(p * 1.015 + UP * z, q * 1.015 + UP * (z - drop), 0.1, 0.09, k.dark, face=d, chip=0.0)
        k.tube([(p + q) * 0.515 + UP * 3.72 - d * 0.03, (p + q) * 0.515 + UP * 3.72 + d * 0.05], [0.2, 0.13], k.wood, sides=8, smooth=False)
        k.tube([p * 1.02 + UP * 3.35, p * 1.02 + UP * 4.12, p * 1.02 + UP * 4.3], [0.07, 0.075, 0.02], k.dark, sides=6)

        def lace(u, v, p=p, q=q, i=i):
            at = p.lerp(q, u) * 0.99
            return at + UP * (3.42 - v * (0.18 + 0.22 * abs(math.sin(u * math.pi)) + 0.2 * noise.noise(Vector((i * 3.1, u * 3, 0)))))
        k.sheet(lace, 10, 6, k.cloth_dark, torn=0.2, ragged=0.35)

        # The roof's cloth, in stripes, sagging between its ribs, with holes.
        def gore(u, v, a0=a0, a1=a1):
            a = a0 + (a1 - a0) * u
            r = (far + 0.15) * v
            z = 4.05 + 2.25 * (1 - v) ** 1.18 - 0.1 * math.sin(math.pi * u) * v
            return Vector((math.cos(a) * r, math.sin(a) * r, z))
        k.sheet(gore, 5, 12, k.cloth if i % 2 else k.cloth_dark, torn=0.6 if i in (3, 9, 13) else 0.2)
        k.tube([p * 0.98 + UP * 4.05, p * 0.5 + UP * 5.0, UP * 6.28], [0.035, 0.03, 0.03], k.dark, sides=5)
    k.tube([(0, 0, 6.2), (0, 0, 6.35), (0, 0, 6.5), (0, 0, 6.85)], [0.12, 0.2, 0.08, 0.01], k.iron, sides=8)
    # The horses, two by two at different heights, on their poles.
    coats = (k.cut, k.wood, k.mask, k.pale)
    for i in range(10):
        a = 2 * math.pi * (i + 0.27) / 10
        reach = 3.15
        at = Vector((math.cos(a) * reach, math.sin(a) * reach, 0))
        k.tube([at + UP * 0.46, at + UP * 3.5], [0.032, 0.032], k.cut, sides=6)
        if i == 7:
            continue
        horse(k, T(at + UP * (0.22 + 0.4 * abs(math.sin(i * 1.9)))) @ R(a + math.pi / 2, 4, "Z") @ R(k.r(-0.06, 0.06), 4, "Y"), coats[i % 4], (k.dark, k.cloth_dark)[i % 2], gallop=0.07)
        inner = at * 0.58
        k.tube([inner + UP * 0.46, inner + UP * 3.3], [0.028, 0.028], k.dark, sides=6)
    for a in (-2.2, -0.95):
        lantern(k, (math.cos(a) * 3.55, math.sin(a) * 3.55, 3.4))
    # The one that fell off.
    horse(k, T((1.7, -5.0, 0.18)) @ R(0.25, 4, "Z") @ R(1.35, 4, "X") @ T((0, 0, -1.0)), k.mask, k.dark, gallop=0.1)
    k.write(reach=1.4, floor=0.28)


def ferris_wheel():
    """The wheel, 11 m tall, its face to -Y."""
    k = Kit("ferris_wheel")
    hub, far, n, deep = Vector((0, 0, 5.75)), 4.9, 16, 0.75
    for y in (-deep, deep):
        o = Vector((0, y, 0))
        spot = lambda j, m, r: hub + o + Vector((math.cos(2 * math.pi * j / m) * r, 0, math.sin(2 * math.pi * j / m) * r))  # noqa: E731
        for r, thick in ((far, 0.055), (far * 0.9, 0.035), (far * 0.5, 0.035)):
            for j in range(n):
                if r == far * 0.9 and j in (3, 11):
                    continue
                k.tube([spot(j, n, r), spot(j + 1, n, r)], [thick, thick], k.wood if r == far else k.iron, sides=5)
        for j in range(n):
            if y > 0 and j == 6:
                continue
            k.tube([hub + o * 0.9, spot(j, n, far)], [0.045, 0.035], k.wood, sides=5, rough=0.1)
            k.tube([spot(j, n, far * 0.9), spot(j + 0.5, n, far)], [0.02, 0.02], k.iron, sides=4)
            k.tube([spot(j, n, far), spot(j + 1, n, far * 0.9)], [0.02, 0.02], k.iron, sides=4)
        # The legs, braced.
        s = 1 if y > 0 else -1
        for x in (-1, 1):
            k.plank(hub + o * 1.5, (x * 2.5, y + s * 0.9, -0.2), 0.24, 0.2, k.dark, face=(0, s, 0))
        for t in (0.35, 0.68):
            p, q = (hub + o * 1.5).lerp(Vector((-2.5, y + s * 0.9, 0)), t), (hub + o * 1.5).lerp(Vector((2.5, y + s * 0.9, 0)), t)
            k.plank(p, q, 0.15, 0.08, k.wood, face=(0, s, 0))
    k.tube([hub + Vector((0, -1.35, 0)), hub + Vector((0, 1.35, 0))], [0.13, 0.13], k.iron, sides=10)
    k.tube([hub + Vector((0, -0.95, 0)), hub + Vector((0, -0.7, 0)), hub + Vector((0, 0.7, 0)), hub + Vector((0, 0.95, 0))], [0.2, 0.42, 0.42, 0.2], k.dark, sides=12)

    def cabin(at, lean):
        before = len(k.parts)
        k.plank((-0.5, 0, -1.05), (0.5, 0, -1.05), 0.9, 0.05, k.dark, face=(0, 0, 1), chip=0.02)
        for y in (-0.44, 0.44):
            for z in (-0.92, -0.72):
                k.plank((-0.55, y, z), (0.55, y, z + k.r(-0.03, 0.03)), 0.18, 0.035, k.rng.choice((k.wood, k.pale)), face=(0, 1, 0), chip=0.05)
        for x in (-0.55, 0.55):
            for z in (-0.92, -0.62):
                k.plank((x, -0.44, z), (x, 0.44, z), 0.2, 0.035, k.wood, face=(1, 0, 0), chip=0.04)
            for y in (-0.42, 0.42):
                k.tube([(x * 0.95, y, -1.05), (x * 0.9, y, -0.2)], [0.022, 0.02], k.iron, sides=5)
        k.plank((-0.6, 0, -0.18), (0.6, 0, -0.18), 0.98, 0.04, k.cloth_dark, face=(0, 0, 1), chip=0.03)
        k.tube([(0, -0.8, 0), (0, 0.8, 0)], [0.03, 0.03], k.iron, sides=5)
        k.tube([(0, 0, 0), (0, 0, -0.2)], [0.04, 0.04], k.iron, sides=5)
        for obj in k.parts[before:]:
            obj.matrix_world = T(at) @ R(lean, 4, "Y") @ obj.matrix_world
    for j in range(n):
        if j in (1, 9, 14):
            continue
        a = 2 * math.pi * j / n
        cabin(hub + Vector((math.cos(a) * far, 0, math.sin(a) * far)), k.r(-0.12, 0.12) if j != 6 else 0.5)
    # The cabin that came down, on its side.
    cabin(Vector((3.6, -2.2, 0.65)), 1.75)
    k.write(reach=1.0, floor=0.4)


def booth():
    """The ticket booth, a lamp burning in its window."""
    k = Kit("booth")
    w, d, h = 1.05, 0.9, 2.35
    mats = (k.wood, k.pale, k.dark)
    for x in (-w, w):
        for y in (-d, d):
            k.plank((x, y, -0.15), (x, y, h), 0.14, 0.14, k.dark, face=(0, 1, 0))
    wall(k, (-w, -d), (w, -d), 0, 0.98, mats, (0, -1, 0), wide=0.2)
    wall(k, (-w, -d), (-0.62, -d), 0.98, h, mats, (0, -1, 0), wide=0.2)
    wall(k, (0.62, -d), (w, -d), 0.98, h, mats, (0, -1, 0), wide=0.2)
    wall(k, (-0.62, -d), (0.62, -d), 2.0, h, mats, (0, -1, 0), wide=0.2)
    wall(k, (-w, d), (w, d), 0, h, mats, (0, 1, 0), wide=0.2)
    wall(k, (-w, -d), (-w, d), 0, h, mats, (-1, 0, 0), wide=0.2, gaps=(4,))
    wall(k, (w, -d), (w, -0.25), 0, h, mats, (1, 0, 0), wide=0.2)
    wall(k, (w, 0.6), (w, d), 0, h, mats, (1, 0, 0), wide=0.2)
    wall(k, (w, 0.6), (w + 0.6, 0.95), 0.05, 1.95, mats, (0.5, -0.85, 0), wide=0.2)
    k.plank((-0.8, -d - 0.12, 1.0), (0.8, -d - 0.12, 0.98), 0.34, 0.05, k.pale, face=(0, 0, 1))
    # A pitched roof of short boards, some gone.
    for s in (-1, 1):
        for row in range(4):
            for i in range(9):
                if (s, row, i) in ((-1, 1, 6), (-1, 2, 7), (1, 0, 2)):
                    continue
                x = -w - 0.3 + (i + 0.5) * (2 * w + 0.6) / 9
                t0, t1 = row / 4, (row + 1.25) / 4
                top, low = Vector((x, 0, h + 0.85)), Vector((x, s * (d + 0.38), h - 0.1))
                k.plank(top.lerp(low, t0) + UP * 0.03 * (4 - row) * 0.3, top.lerp(low, t1) + UP * k.r(0.0, 0.03), 0.29, 0.025, k.rng.choice(mats), face=(0, s * 0.6, 0.8), chip=0.06, cells=2)
    k.mesh([(-w, -d, h), (-w, d, h), (-w, 0, h + 0.8)], [(0, 1, 2)], k.dark)
    k.mesh([(w, -d, h), (w, d, h), (w, 0, h + 0.8)], [(2, 1, 0)], k.dark)
    lantern(k, (0.1, -d + 0.25, 1.98))
    k.write(reach=0.9, floor=0.25)


def wagon(lit):
    """A showman's wagon 3.4 m long along X, its door and steps to -Y; the lit one
    has a red window."""
    k = Kit("wagon_lit" if lit else "wagon")
    w, d, low, high = 1.7, 0.95, 0.95, 2.85
    mats = (k.wood, k.wood, k.pale, k.dark)
    lean = lambda s: 0.12 * s  # noqa: E731
    # The long sides lie in level boards, round the door and the window.
    for row in range(8):
        z = low + 0.12 + row * 0.24
        y = -d - 0.015 * row
        door, pane = z < 2.75, 1.65 < z < 2.35
        cuts = [(-w, -1.15 if pane else -0.75), (-0.4, 0.25)] if pane else [(-w, 0.25)]
        for a, b in (cuts if door else [(-w, w)]) + ([(1.05, w)] if door else []):
            if pane and a == -0.4:
                a = -0.42
            k.plank((a, y, z), (b, y, z + k.r(-0.015, 0.015)), 0.25, 0.035, k.rng.choice(mats), face=(0, -1, 0), chip=0.02)
        k.plank((-w, d + 0.015 * row, z), (w, d + 0.015 * row, z), 0.25, 0.035, k.rng.choice(mats), face=(0, 1, 0), chip=0.02)
    for x in (-1, 1):
        wall(k, (x * w, -d), (x * w, d), low, high + 0.35, mats, (x, 0, 0))
        for y in (-d - 0.06, d + 0.06):
            k.plank((x * (w + 0.02), y, low - 0.1), (x * (w + 0.02), y * 1.1, high + 0.05), 0.13, 0.1, k.dark, face=(0, 1, 0))
    k.plank((-w - 0.1, 0, low), (w + 0.1, 0, low), 2 * d + 0.1, 0.08, k.dark, face=(0, 0, 1))
    for y in (-0.6, 0.6):
        k.plank((-w - 0.2, y, low - 0.13), (w + 0.2, y, low - 0.13), 0.12, 0.16, k.dark, face=(0, 1, 0))
    # The window with its cross and shutters, the frame of the door, the leaf open.
    wx, wz = -0.95, 2.0
    glass = [(wx - 0.24, -d + 0.03, wz - 0.32), (wx + 0.52, -d + 0.03, wz - 0.32), (wx + 0.52, -d + 0.03, wz + 0.34), (wx - 0.24, -d + 0.03, wz + 0.34)]
    k.mesh(glass, [(0, 1, 2, 3)], k.cloth if lit else k.black, into=k.reds if lit else None)
    mid = wx + 0.14
    k.plank((mid, -d - 0.05, wz - 0.35), (mid, -d - 0.05, wz + 0.37), 0.04, 0.03, k.dark, face=(0, -1, 0), chip=0)
    k.plank((wx - 0.26, -d - 0.05, wz), (wx + 0.54, -d - 0.05, wz), 0.04, 0.03, k.dark, face=(0, -1, 0), chip=0)
    for z in (wz - 0.36, wz + 0.38):
        k.plank((wx - 0.32, -d - 0.07, z), (wx + 0.6, -d - 0.07, z), 0.08, 0.06, k.pale, face=(0, -1, 0), chip=0)
    for x in (wx - 0.45, wx + 0.72):
        k.plank((x, -d - 0.09, wz - 0.36), (x + k.r(-0.03, 0.03), -d - 0.1, wz + 0.36), 0.3, 0.03, k.pale, face=(0, -1, 0), chip=0.03)
    k.mesh([(0.25, -d + 0.12, low), (1.05, -d + 0.12, low), (1.05, -d + 0.12, 2.8), (0.25, -d + 0.12, 2.8)], [(0, 1, 2, 3)], k.black)
    for x in (0.22, 1.08):
        k.plank((x, -d - 0.05, low), (x, -d - 0.05, 2.82), 0.1, 0.08, k.dark, face=(0, -1, 0), chip=0)
    wall(k, (1.1, -d - 0.05), (1.45, -d - 0.72), low + 0.05, 2.7, (k.pale, k.wood), (0.88, 0.46, 0), wide=0.24)
    for i in range(4):
        z = low - 0.02 - i * 0.24
        y = -d - 0.2 - i * 0.25
        k.plank((0.2, y, z), (1.1, y, z), 0.26, 0.04, k.rng.choice((k.pale, k.wood)), face=(0, 0, 1), chip=0.03)
    for x in (0.22, 1.08):
        k.plank((x, -d - 0.05, low), (x, -d - 1.2, -0.05), 0.14, 0.05, k.dark, face=(1, 0, 0), chip=0)
    # The round roof, its boards bowed over both sides, and a tin chimney.
    m = 11
    for i in range(m):
        a = math.pi * (0.06 + 0.88 * (i + 0.5) / m)
        y, z = math.cos(a) * (d + 0.32), high - 0.1 + math.sin(a) * 0.72
        k.plank((-w - 0.32 + k.r(-0.06, 0.04), y, z), (w + 0.32 + k.r(-0.04, 0.06), y, z), 0.35, 0.035, k.rng.choice((k.cloth_dark, k.dark, k.wood)), face=(0, math.cos(a) * 0.7, math.sin(a)), chip=0.03)
    for x in (-w - 0.02, w + 0.02):
        arc = [(x, math.cos(math.pi * t / 8) * (d + 0.05), high + math.sin(math.pi * t / 8) * 0.58) for t in range(9)]
        k.mesh(arc, [tuple(range(9)) if x > 0 else tuple(reversed(range(9)))], k.dark)
    k.tube([(-0.6, 0.4, high + 0.3), (-0.6, 0.4, high + 1.05)], [0.075, 0.075], k.iron, sides=8)
    k.tube([(-0.6, 0.4, high + 1.05), (-0.6, 0.4, high + 1.2)], [0.14, 0.02], k.iron, sides=8)
    for x in (-1.15, 1.35):
        for y in (-d - 0.1, d + 0.1):
            k.wheel(T((x, y, 0.55)) @ R(k.r(0, 1), 4, "Y"), 0.56, spokes=10)
        k.tube([(x, -d - 0.1, 0.55), (x, d + 0.1, 0.55)], [0.05, 0.05], k.iron, sides=6)
    if lit:
        lantern(k, (1.25, -d - 0.28, 2.75))
    k.write(reach=0.9, floor=0.28)


def lost_mask():
    """A theatre mask someone dropped, a cheek broken off. Its face to -Y, its
    origin at its middle: the road lays it down or nails it up."""
    k = Kit("lost_mask")
    face_mask(k, R(math.pi / 2, 4, "X"), 1.25, sad=True)
    k.tube([(-0.05, -0.07, 0.16), (-0.02, -0.085, 0.1), (-0.045, -0.095, 0.05), (-0.02, -0.1, 0.0)], [0.004, 0.007, 0.006, 0.003], k.black, sides=4)
    for s in (-1, 1):
        k.sheet(lambda u, v, s=s: Vector((s * (0.12 + 0.08 * v), 0.02 + 0.05 * math.sin(v * 4), 0.03 - v * 0.22 + (u - 0.5) * 0.025)), 1, 6, k.cloth_dark)
    k.write(reach=0.3, ground=False, floor=0.4)


def banner_pole():
    """A crooked pole with an arm at 3.3 m, for a banner the road blows about."""
    k = Kit("banner_pole")
    k.tube([(0, 0, -0.3), (0.03, 0, 1.2), (-0.02, 0.02, 2.4), (0.03, 0, 3.55)], [0.065, 0.055, 0.048, 0.035], k.wood, sides=8, rough=0.13, caps=k.cut)
    k.plank((-0.1, 0, 3.27), (1.0, 0, 3.33), 0.07, 0.05, k.dark, face=(0, -1, 0))
    k.plank((0.03, 0, 2.85), (0.45, 0, 3.27), 0.05, 0.04, k.dark, face=(0, -1, 0))
    for i in range(3):
        k.tube([(0.2 + i * 0.32, 0, 3.34), (0.2 + i * 0.32, 0, 3.2)], [0.03, 0.03], k.rope, sides=6)
    k.write(reach=0.7)


PROPS = {"lost_mask": lost_mask, "banner_pole": banner_pole, "ferris_wheel": ferris_wheel, "booth": booth,
         "wagon": lambda: wagon(False), "wagon_lit": lambda: wagon(True)}

if __name__ == "__main__":
    named = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for prop in named or PROPS:
        PROPS[prop]()
