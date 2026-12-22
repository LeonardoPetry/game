# What the larger cabin holds past its windows (card #128, Proposta): a bunk with
# a shelf over it, a stove with its pipe, a workbench, a chest, a barrel, crates,
# a rug, and what hangs from the walls and the roof. The working end of the
# cabin (door, windows, periscope, hatch) stays clear, as it was laid out.
#
# Laid out in the cabin's own coordinates (tools/blender/cabin.py): the walls'
# relief comes in to x = ±1.155, the roof is at 1.9 and the bench stands against
# the back wall, z 3.25 to 3.75. An aisle of 1.1 m is left in the middle, and
# 1.6 m across before the bench: whoever gets up from its ends stands there.
# Everything is one piece but what hangs (the "sway_" pieces): each has its
# origin on its hook, and game/carriage/hanging_things.gd swings it there.
#
# Left out on purpose: any fire or glow. The stove is cold and the candles are
# out: the lantern's flame is the only light and the only place the oil is read
# (card #57). Also the collision, which the scene keeps (Cabin/Furniture), and a
# use for any of it: it is decoration until a card gives it one.
#
# Run: see tools/blender/LEIAME.md.
import math
import os
import random
import sys

from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402
from common import G  # noqa: E402

RNG = random.Random(128)
c.reset_scene()
DARK = c.material("dark", "#211511", rough=0.85, surface="wood")
WOOD = [c.material("wood_a", "#2D1914", surface="wood"), c.material("wood_b", "#362720", surface="wood"),
        c.material("wood_c", "#46322A", surface="wood")]
LIGHT = c.material("light", "#563C31", rough=0.75, surface="wood")
IRON = c.material("iron", "#211511", metallic=0.6, rough=0.55, surface="iron")
STEEL = c.material("steel", "#46322A", metallic=0.6, rough=0.45)
BRASS = c.material("brass", "#8C6954", metallic=0.8, rough=0.45)
BLANKET = c.material("blanket", "#46322A", rough=0.95, two_sided=True, surface="leather")
PATCH = c.material("patch", "#6F5244", rough=0.95, two_sided=True, surface="leather")
LINEN = c.material("linen", "#A98269", rough=0.95, two_sided=True, surface="leather")
PAPER = c.material("paper", "#B68F75", rough=0.95, two_sided=True)
BONE = c.material("bone", "#A98269", rough=0.6)
WAX = c.material("wax", "#8C6954", rough=0.8)
GLASS = c.material("glass", "#362720", rough=0.2)
CLAY = c.material("clay", "#6F5244", rough=0.8)
ROPE = c.material("rope", "#6F5244", rough=0.95)
HERB = c.material("herb", "#362720", rough=0.95)
SPINES = [c.material("spine_a", "#46322A", rough=0.7), c.material("spine_b", "#6F5244", rough=0.7),
          c.material("spine_c", "#2D1914", rough=0.7)]
room, hanging = [], []


def b(x0, x1, y0, y1, z0, z1, mat, bevel=0.006, into=None):
    return c.gbox(room if into is None else into, x0, x1, y0, y1, z0, z1, mat, bevel, segments=1)


def turned(profile, mat, x, y, z, sides=12, into=None):
    return c.lathe(room if into is None else into, profile, mat, G(x, y, z), sides=sides)


def sheet(mat, nu, nv, at, into=None):
    """A cloth: at(u, v) gives its point in the game's coordinates."""
    verts = [G(*at(i / nu, j / nv)) for i in range(nu + 1) for j in range(nv + 1)]
    faces = [(i * (nv + 1) + j, (i + 1) * (nv + 1) + j, (i + 1) * (nv + 1) + j + 1, i * (nv + 1) + j + 1)
             for i in range(nu) for j in range(nv)]
    return c.shape(room if into is None else into, verts, faces, mat, outward=False)


# --- Bunk, along the left wall ------------------------------------------------
X0, X1, Z0, Z1 = -1.15, -0.55, 1.0, 2.74
for x in (X0 + 0.03, X1 - 0.03):
    for z, top in ((Z0 + 0.03, 0.86), (Z1 - 0.03, 0.70)):
        b(x - 0.03, x + 0.03, 0, top, z - 0.03, z + 0.03, DARK, 0.008)
        turned([(0.018, 0), (0.034, 0.02), (0.034, 0.045), (0.001, 0.07)], DARK, x, top, z, 8)
b(X0, X1, 0.62, 0.82, Z0 + 0.012, Z0 + 0.048, WOOD[2])
b(X0, X1, 0.44, 0.64, Z1 - 0.048, Z1 - 0.012, WOOD[2])
b(X0, X1, 0.10, 0.36, Z0 + 0.03, Z1 - 0.03, WOOD[0])
for i in range(3):   # drawers under it
    z0 = Z0 + 0.08 + i * 0.54
    b(X1 - 0.01, X1 + 0.012, 0.13, 0.33, z0, z0 + 0.49, WOOD[1], 0.008)
    c.tube(room, [G(X1 + 0.01, 0.24, z0 + 0.19), G(X1 + 0.035, 0.225, z0 + 0.21), G(X1 + 0.035, 0.225, z0 + 0.30),
                  G(X1 + 0.01, 0.24, z0 + 0.32)], [0.007] * 4, STEEL, 5, 3)
b(X0 + 0.02, X1 - 0.02, 0.36, 0.48, Z0 + 0.06, Z1 - 0.06, LINEN, 0.04)


def blanket(u, v):
    z = 1.50 + u * 1.17
    over = v * 1.02                     # from the wall, over the edge, and down
    top = 0.505 + 0.018 * c.rough((v * 3, u * 4, 0), 1.3) + 0.012 * math.sin(u * 17 + v * 5)
    if over < 0.56:
        return X0 + 0.03 + over, top, z
    down = over - 0.56
    fold = 0.018 * math.sin(u * 21) * min(down * 6, 1)
    return X1 + 0.022 + fold, top - down * (0.62 + 0.12 * math.sin(u * 7)), z


sheet(BLANKET, 26, 16, blanket)
for u0, v0, w, h in ((0.12, 0.12, 0.20, 0.22), (0.55, 0.28, 0.24, 0.18), (0.36, 0.62, 0.17, 0.16)):   # patches
    sheet(PATCH, 6, 6, lambda u, v: tuple(Vector(blanket(u0 + u * w, v0 + v * h)) + Vector((0.004, 0.005, 0))))
sheet(LINEN, 14, 6, lambda u, v: (X0 + 0.03 + u * 0.56, 0.522 + 0.012 * math.sin(u * 19), 1.42 + v * 0.14 + 0.012 * math.sin(u * 9)))
pillow = b(X0 + 0.07, X1 - 0.07, 0.47, 0.585, Z0 + 0.09, Z0 + 0.38, LINEN, 0.05)
pillow.modifiers["bevel"].segments = 3
for poly in pillow.data.polygons:
    poly.use_smooth = True

# Shelf over the bunk, on iron brackets, with a lip so nothing falls on the road
SX0, SX1, SY = -1.155, -0.98, 1.30
b(SX0, SX1, SY - 0.025, SY, 1.22, 2.52, LIGHT)
b(SX1 - 0.012, SX1, SY, SY + 0.035, 1.22, 2.52, WOOD[2], 0.004)
for z in (1.35, 2.38):
    c.tube(room, [G(SX0, SY - 0.17, z), G(SX0 + 0.05, SY - 0.13, z), G(SX1 - 0.03, SY - 0.03, z)], [0.009] * 3, IRON, 6, 4)
z = 1.27
for i in range(9):   # books, one leaning
    w, h = RNG.uniform(0.022, 0.042), RNG.uniform(0.13, 0.19)
    book = b(SX0 + 0.02, SX0 + 0.02 + RNG.uniform(0.10, 0.125), SY, SY + h, z, z + w, RNG.choice(SPINES), 0.003)
    z += w + 0.003
turned([(0.045, 0), (0.05, 0.02), (0.05, 0.10), (0.03, 0.125), (0.03, 0.14)], GLASS, -1.07, SY, 1.70)
turned([(0.032, 0.14), (0.032, 0.155), (0.001, 0.158)], LINEN, -1.07, SY, 1.70)
turned([(0.036, 0), (0.042, 0.03), (0.036, 0.09), (0.018, 0.11), (0.022, 0.13)], CLAY, -1.075, SY, 1.82)
turned([(0.05, 0), (0.055, 0.015), (0.055, 0.075), (0.046, 0.085), (0.001, 0.09)], STEEL, -1.07, SY, 1.95)
# A small animal's skull, looking into the cabin
turned([(0.001, -0.045), (0.03, -0.03), (0.042, 0), (0.032, 0.035), (0.001, 0.05)], BONE, -1.075, SY + 0.05, 2.12, 10)
b(-1.045, -0.985, SY + 0.012, SY + 0.052, 2.097, 2.143, BONE, 0.012)
for dz in (-0.017, 0.017):
    c.stud(room, G(-1.036, SY + 0.062, 2.12 + dz), 0.011, DARK)
b(SX0 + 0.03, SX1 - 0.02, SY, SY + 0.075, 2.24, 2.42, WOOD[2], 0.008)
b(SX0 + 0.03, SX1 - 0.018, SY + 0.05, SY + 0.056, 2.238, 2.422, STEEL, 0.002)

# --- Stove, on the right, cold -----------------------------------------------
OX, OZ = 0.86, 1.37
b(0.60, 1.14, 0, 0.022, 1.08, 1.68, IRON, 0.005)   # iron plate on the floor
for dx in (-0.14, 0.14):
    for dz in (-0.14, 0.14):
        c.tube(room, [G(OX + dx, 0.24, OZ + dz), G(OX + dx * 1.2, 0.12, OZ + dz * 1.2), G(OX + dx * 1.3, 0.022, OZ + dz * 1.3)],
               [0.024, 0.014, 0.02], IRON, 6, 3)
turned([(0.17, 0.21), (0.20, 0.225), (0.20, 0.25), (0.185, 0.27), (0.20, 0.42), (0.20, 0.52), (0.185, 0.66), (0.21, 0.675),
        (0.21, 0.70), (0.19, 0.71), (0.001, 0.71)], IRON, OX, 0, OZ, 18)
b(OX - 0.215, OX - 0.18, 0.36, 0.56, OZ - 0.10, OZ + 0.10, STEEL, 0.008)   # its door
for y in (0.40, 0.44, 0.48, 0.52):
    b(OX - 0.222, OX - 0.212, y - 0.008, y + 0.008, OZ - 0.07, OZ + 0.07, DARK, 0)
c.tube(room, [G(OX - 0.21, 0.50, OZ + 0.085), G(OX - 0.25, 0.49, OZ + 0.085), G(OX - 0.25, 0.42, OZ + 0.085)], [0.008] * 3, BRASS, 6, 3)
c.tube(room, [G(OX + 0.08, 0.70, OZ), G(OX + 0.08, 1.88, OZ)], [0.055, 0.055], IRON, 12, 1)
for y in (0.73, 1.22, 1.83):
    turned([(0.055, -0.015), (0.068, -0.01), (0.068, 0.01), (0.055, 0.015)], STEEL, OX + 0.08, y, OZ, 12)
# A kettle on top
KX, KZ = OX - 0.085, OZ - 0.03
turned([(0.05, 0.71), (0.075, 0.725), (0.07, 0.79), (0.035, 0.825), (0.012, 0.832), (0.014, 0.85), (0.001, 0.856)], BRASS, KX, 0, KZ, 14)
c.tube(room, [G(KX, 0.76, KZ - 0.065), G(KX, 0.79, KZ - 0.105), G(KX, 0.83, KZ - 0.12)], [0.016, 0.011, 0.008], BRASS, 6, 3)
c.tube(room, [G(KX, 0.80, KZ - 0.06), G(KX, 0.90, KZ - 0.04), G(KX, 0.90, KZ + 0.04), G(KX, 0.80, KZ + 0.06)], [0.006] * 4, STEEL, 5, 4)

# --- Workbench, along the right wall ------------------------------------------
TX0, TX1, TZ0, TZ1, TY = 0.68, 1.155, 1.74, 2.74, 0.74
for i in range(4):
    w = (TX1 - TX0) / 4
    b(TX0 + i * w + 0.002, TX0 + (i + 1) * w - 0.002, TY - 0.04, TY, TZ0, TZ1, WOOD[1 + i % 2])
for x in (TX0 + 0.04, TX1 - 0.04):
    for z in (TZ0 + 0.05, TZ1 - 0.05):
        b(x - 0.03, x + 0.03, 0, TY - 0.04, z - 0.03, z + 0.03, DARK, 0.008)
b(TX0 + 0.03, TX1 - 0.02, 0.13, 0.155, TZ0 + 0.04, TZ1 - 0.04, WOOD[0])
b(TX0 + 0.015, TX1 - 0.02, 0.56, 0.70, TZ0 + 0.05, TZ1 - 0.05, WOOD[0])
for z0 in (TZ0 + 0.08, TZ0 + 0.52):   # two drawers
    b(TX0 + 0.002, TX0 + 0.02, 0.575, 0.685, z0, z0 + 0.40, LIGHT, 0.006)
    c.stud(room, G(TX0 - 0.008, 0.63, z0 + 0.20), 0.016, BRASS)
# firewood and a sack below
for i in range(7):
    y, z = 0.195 + 0.072 * (i // 3), 1.86 + 0.076 * (i % 3) + 0.03 * (i // 3 % 2)
    c.tube(room, [G(0.74, y, z), G(1.10, y + 0.004, z)], [0.036, 0.033], WOOD[i % 3], 7, 1, 0.3)
turned([(0.09, 0.155), (0.14, 0.19), (0.13, 0.33), (0.06, 0.42), (0.04, 0.44), (0.065, 0.48)], PATCH, 0.92, 0, 2.42, 12)
# An open book, bottles, a candle that is out, a mug, a knife, a rolled map
for s in (-1, 1):
    sheet(PAPER, 6, 2, lambda u, v: (0.76 + v * 0.17, TY + 0.008 + 0.022 * math.sin(min(u * 2.2, 1.57)) * (1 - u * 0.5), 2.22 + s * u * 0.125))
b(0.752, 0.938, TY, TY + 0.007, 2.09, 2.35, SPINES[0], 0.002)
for x, z, h, mat in ((1.08, 1.86, 1.0, GLASS), (1.03, 1.96, 0.8, CLAY), (1.10, 2.02, 1.15, GLASS)):
    turned([(0.03, 0), (0.034, 0.012), (0.034, 0.10 * h), (0.013, 0.135 * h), (0.012, 0.175 * h), (0.016, 0.18 * h)], mat, x, TY, z, 10)
turned([(0.05, 0), (0.055, 0.008), (0.04, 0.014), (0.02, 0.016), (0.019, 0.075), (0.012, 0.08)], WAX, 0.98, TY, 2.48, 10)
c.tube(room, [G(0.98, TY + 0.078, 2.48), G(0.983, TY + 0.093, 2.48)], [0.003, 0.002], DARK, 4, 1)
turned([(0.034, 0), (0.036, 0.075), (0.03, 0.075), (0.028, 0.012), (0.001, 0.012)], CLAY, 0.80, TY, 1.90, 10)
c.tube(room, [G(0.80, TY + 0.06, 1.865), G(0.80, TY + 0.05, 1.838), G(0.80, TY + 0.02, 1.865)], [0.006] * 3, CLAY, 5, 3)
b(0.77, 0.785, TY, TY + 0.012, 2.46, 2.56, WOOD[2], 0.004)
b(0.772, 0.783, TY + 0.003, TY + 0.007, 2.56, 2.69, STEEL, 0.001)
for x, z in ((1.07, 2.30), (1.10, 2.36)):
    c.tube(room, [G(x, TY + 0.024, z), G(x - 0.05, TY + 0.024, z + 0.36)], [0.022, 0.022], PAPER, 9, 1)
# Tool rail on the wall over it
b(1.135, 1.158, 1.38, 1.42, 1.77, 2.72, LIGHT)

# --- The corners before the bench and beside it: a chest, a barrel, crates ------
b(0.82, 1.15, 0.02, 0.28, 2.84, 3.24, WOOD[1], 0.01)
CX, CH = 0.985, 0.165
ARC = [math.pi * i / 8 for i in range(9)]
c.shape(room, [G(CX + CH * math.cos(a), 0.28 + 0.11 * math.sin(a), z) for z in (2.84, 3.24) for a in ARC],
        [(i, i + 1, i + 10, i + 9) for i in range(8)] + [tuple(range(9)), tuple(range(9, 18))], WOOD[2], smooth=False)
for z in (2.90, 3.04, 3.18):
    c.tube(room, [G(0.815, 0.03, z), G(0.813, 0.28, z)] + [G(CX - (CH + 0.005) * math.cos(a), 0.28 + 0.115 * math.sin(a), z) for a in ARC[1:]],
           [0.011, 0.011], IRON, 5, 1)
b(0.80, 0.82, 0.20, 0.31, 3.005, 3.075, BRASS, 0.006)
BX, BZ = -0.985, 3.02
turned([(0.13, 0), (0.158, 0.16), (0.163, 0.29), (0.158, 0.42), (0.13, 0.58), (0.12, 0.58), (0.12, 0.555), (0.001, 0.555)], WOOD[1], BX, 0, BZ, 14)
for y, r in ((0.08, 0.148), (0.21, 0.164), (0.37, 0.164), (0.50, 0.148)):
    turned([(r, -0.016), (r + 0.006, -0.012), (r + 0.006, 0.012), (r, 0.016)], IRON, BX, y, BZ, 14)
for x0, x1, y0, y1, z0, z1 in ((0.84, 1.145, 0, 0.30, 3.36, 3.70), (0.87, 1.13, 0.30, 0.54, 3.40, 3.67),
                                (-1.145, -0.84, 0, 0.32, 3.36, 3.70)):   # crates
    b(x0 + 0.012, x1 - 0.012, y0 + 0.01, y1 - 0.01, z0 + 0.012, z1 - 0.012, DARK, 0)
    n = 3
    for i in range(n):
        h = (y1 - y0) / n
        b(x0, x1, y0 + i * h + 0.006, y0 + (i + 1) * h - 0.006, z0, z1, RNG.choice(WOOD), 0.004)
    for x in (x0, x1):
        for z in (z0, z1):
            b(x - 0.012, x + 0.012, y0 + 0.002, y1 - 0.002, z - 0.012, z + 0.012, LIGHT, 0.004)

# --- Rug, worn at the ends ----------------------------------------------------
sheet(BLANKET, 24, 10, lambda u, v: (-0.36 + v * 0.80 + 0.012 * math.sin(u * 13), 0.010 + 0.005 * math.sin(u * 24 + v * 6), 1.05 + u * 1.85))
for u0 in (0.10, 0.80):
    sheet(PATCH, 3, 10, lambda u, v: (-0.35 + v * 0.78 + 0.012 * math.sin((u0 + u * 0.1) * 13), 0.018 + 0.004 * math.sin(v * 9), 1.05 + (u0 + u * 0.1) * 1.85))
for i in range(22):
    x = -0.35 + i * 0.037
    for z, d in ((1.05, -1), (2.90, 1)):
        c.tube(room, [G(x, 0.012, z), G(x + RNG.uniform(-0.01, 0.01), 0.008, z + d * RNG.uniform(0.04, 0.07))], [0.006, 0.003], PATCH, 3, 1)
furniture = c.join("furniture", room)
hanging.append(furniture)


# --- What hangs ---------------------------------------------------------------
def hang(name, x, y, z, build):
    parts = []
    build(parts, x, y, z)
    obj = c.join("sway_" + name, parts)
    c.set_pivot(obj, G(x, y, z))
    hanging.append(obj)


def hook(parts, x, y, z, drop):
    c.tube(parts, [G(x, y + 0.012, z), G(x, y - drop, z)], [0.005, 0.005], ROPE, 5, 1)


def herbs(parts, x, y, z):
    hook(parts, x, y, z, 0.10)
    turned([(0.014, -0.012), (0.018, 0), (0.014, 0.012)], ROPE, x, y - 0.10, z, 8, parts)
    for i in range(11):
        a = i * 2.4
        r = 0.05 * math.sqrt((i + 1) / 11)
        c.tube(parts, [G(x, y - 0.08, z), G(x + r * 0.5 * math.cos(a), y - 0.19, z + r * 0.5 * math.sin(a)),
                       G(x + r * math.cos(a), y - 0.27 - 0.05 * RNG.random(), z + r * math.sin(a))], [0.004, 0.012, 0.002], HERB, 4, 3, 0.6)


def bones(parts, x, y, z):
    hook(parts, x, y, z, 0.09)
    c.tube(parts, [G(x, y - 0.09, z - 0.09), G(x, y - 0.075, z), G(x, y - 0.09, z + 0.09)], [0.007] * 3, LIGHT, 5, 3)
    for i, dz in enumerate((-0.08, -0.04, 0.0, 0.04, 0.08)):
        low = y - 0.15 - 0.03 * (i % 2)
        c.tube(parts, [G(x, y - 0.085, z + dz), G(x, low, z + dz)], [0.002, 0.002], ROPE, 3, 1)
        c.tube(parts, [G(x, low, z + dz), G(x, low - 0.05, z + dz + 0.004), G(x, low - 0.11, z + dz)], [0.011, 0.005, 0.010], BONE, 6, 3)


def pan(parts, x, y, z):
    c.tube(parts, [G(x, y, z), G(x - 0.004, y - 0.15, z)], [0.008, 0.010], STEEL, 5, 1)
    disc = c.lathe(parts, [(0.001, 0.0), (0.075, 0.0), (0.09, -0.03), (0.082, -0.03), (0.07, -0.007), (0.001, -0.007)], STEEL,
                   G(x + 0.012, y - 0.235, z), axis="x", sides=14)
    return disc


def ladle(parts, x, y, z):
    c.tube(parts, [G(x, y, z), G(x - 0.006, y - 0.24, z), G(x - 0.02, y - 0.27, z)], [0.006, 0.006, 0.008], BRASS, 5, 3)
    turned([(0.001, -0.028), (0.026, -0.018), (0.034, 0.004), (0.028, 0.004), (0.001, -0.02)], BRASS, x - 0.035, y - 0.275, z, 10, parts)


def coil(parts, x, y, z):
    for i in range(3):
        c.tube(parts, [G(x - 0.012 + i * 0.012, y - 0.13 + 0.13 * math.cos(a), z + (0.07 + 0.006 * i) * math.sin(a))
                       for a in [2 * math.pi * k / 14 for k in range(15)]], [0.011, 0.011], ROPE, 5, 1)


# From the roof only over the bunk and the workbench: nobody walks there
hang("herbs_a", -0.92, 1.84, 1.85, herbs)
hang("herbs_b", -0.88, 1.88, 2.12, herbs)
hang("bones", -0.86, 1.88, 2.50, bones)
hang("herbs_c", 0.92, 1.88, 2.52, herbs)
hang("pan", 1.118, 1.395, 1.94, pan)
hang("ladle", 1.115, 1.395, 2.14, ladle)
hang("coil", 1.115, 1.395, 2.50, coil)

c.export_pieces(hanging, c.output_path("furniture.glb"))
