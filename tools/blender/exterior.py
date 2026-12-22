# The carriage seen from outside (card #128, Proposta), built by script around the
# larger cabin of tools/blender/cabin.py. It replaces the model of card #118,
# which only reshaped a mesh generated in Tripo: made here, every part is a piece
# the game can turn, the windows are open, the tones are the palette's, and no
# licence of a generator is in the way. The look follows the carriage Matheus
# sent on 21/12: six wheels, stitched hide between the posts, ribs growing out
# of roots, torn swags, a stove pipe, the driver's chests and shafts that turn
# into claws.
#
# In here x is across, y the height over the cabin's floor and l runs along the
# carriage, from its door wall (0) to the driver's end (L). The cabin's door
# wall is at z -1 with 5 cm of boards behind it, so l = z + 1.05.
#
# Writes exterior.glb with each piece at its own origin: the six wheels on their
# axles, the door and the hatch's lid on their hinges, the lantern's glass
# (the only red, marked by game/carriage/carriage_exterior.gd). "door" and "panes"
# stand for the cabin's own when nothing is inside; the hatch's lid is the roof's
# outer one, over the cabin's.
#
# Left out on purpose: the inside (the cabin's models), the collision, and what
# hangs in front of the right window's post: its view of the stops was measured
# (tests/game/test_window_framing.gd).
#
# Run: see tools/blender/LEIAME.md.
import math
import os
import random
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402

R = random.Random(128)
c.reset_scene()
# Half the body's width, its length, the height of its walls and of the rail under
# the windows, and the stage's ground (game/stage/stage.gd, GROUND_HEIGHT)
W, L, H, SILL, GROUND = 1.30, 4.90, 2.0, 0.72, -0.90
POSTS = (0.05, 0.46, 1.70, 3.30, L - 0.05)
# The openings: the windows (l, then y) and the door, wider than the cabin's,
# which stand 6 to 15 cm farther in and are looked through at a slant. The
# windows open 23 cm farther toward the door, or a find of the fair's carousel is
# hidden from the right one's post, and 30 cm higher, where the lantern is held
# out and shines back in. The door's are 6 cm wider, or the gap shows less of
# who knocks.
WIN = (0.72, 1.50, 0.85, 1.75)
DOOR_W, DOOR_H = 0.41, 1.66
M = c.material
PL = [M("pa", "#2D1914", surface="wood"), M("pb", "#362720", surface="wood"), M("pc", "#46322A", surface="wood")]
FRAME = M("frame", "#563C31", rough=0.7, surface="wood")
BEAM = M("beam", "#362720", rough=0.8, surface="wood")
DARK = M("dark", "#211511", rough=0.85, surface="wood")
IRON = M("iron", "#2D1914", metallic=0.6, rough=0.5, surface="iron")
PANE = M("pane", "#0D0705", rough=1.0, two_sided=True)
IRONP = M("ironp", "#46322A", metallic=0.6, rough=0.5)
BRASS = M("brass", "#8C6954", metallic=0.8, rough=0.4, surface="brass")
HIDE = M("hide", "#8C6954", rough=0.65, surface="leather")
HIDE2 = M("hide2", "#6F5244", rough=0.65, surface="leather")
BONE = M("bone", "#B68F75", rough=0.55)
THREAD = M("thread", "#211511", rough=0.9)
CLOTH = M("cloth", "#211511", rough=0.95, two_sided=True, surface="leather")
ROOT = M("root", "#563C31", rough=0.85, surface="wood")
ROLL = M("roll", "#A98269", rough=0.8, surface="leather")


def P(x, y, l):
    """A point of the carriage, in Blender coordinates."""
    return Vector((x, 1.05 - l, y))


def B(parts, x0, x1, y0, y1, l0, l1, mat, bev=0.008):
    """A box between two corners of the carriage."""
    return c.box(parts, P(x0, y0, l0), P(x1, y1, l1), mat, bev, segments=1)


mesh, curve, tube, lathe, n3 = c.shape, c.curve, c.tube, c.lathe, c.rough


# The tub under the walls: straight down past the cabin's floor, whose own walls
# are straight, and only then curving in, down to KEEL
CURVE, KEEL, TUCK = 0.12, -0.28, 0.32


def belly(y):
    """Half the body's width at a height."""
    if y >= CURVE:
        return W
    return W - TUCK * min((CURVE - y) / (CURVE - KEEL), 1) ** 2


def foot(x):
    """How far down the tub goes at this distance from the middle."""
    x = min(abs(x), W)
    return KEEL if x <= W - TUCK else CURVE - ((W - x) / TUCK) ** 0.5 * (CURVE - KEEL)


EV, RISE = W + 0.17, 0.30  # the eaves, and how far the roof rises from them
objs = []


def ry(x):
    """How high the roof is at this distance from the middle."""
    return H + 0.06 + RISE * (1 - (abs(x) / EV) ** 1.7)


def done(name, parts, origin=None):
    o = c.join(name, parts)
    if origin is not None:
        c.set_pivot(o, origin)
    objs.append(o)
    return o


# --- Body -------------------------------------------------------------------
b = []
B(b, -0.98, 0.98, KEEL, KEEL + 0.04, 0, L, DARK, 0)  # under the cabin's floor
for s in (-1, 1):
    # the tub: overlapping strakes along the curve, and its inner lining
    ys = np.linspace(KEEL, SILL, 9)
    for i in range(8):
        y0, y1 = ys[i], ys[i + 1] + (0.025 if i < 7 else 0)
        x0, x1 = belly(y0) * s, belly(y1) * s
        d = 0.035 * s
        l0 = 0.03
        while l0 < L - 0.05:
            l1 = min(L - 0.03, l0 + R.uniform(1.1, 2.0))
            l1 = L - 0.03 if L - l1 < 0.5 else l1
            q = [
                P(x0 + d * 0.7, y0, l0),
                P(x0 + d * 0.7, y0, l1 - 0.006),
                P(x1 + d * 0.1, y1, l1 - 0.006),
                P(x1 + d * 0.1, y1, l0),
            ]
            q += [v - Vector((0.05 * s, 0, 0)) for v in q]
            o = mesh(
                b,
                q,
                [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)],
                R.choice(PL),
                False,
            )
            l0 = l1
    # posts: turned, with capital and foot
    for l in POSTS:
        o = tube(
            b,
            [P(s * (W + 0.02), y, l) for y in (SILL - 0.1, 1.0, 1.5, H)],
            [0.07, 0.055, 0.055, 0.07],
            BEAM,
            8,
            3,
            0.25,
        )
        for y in (SILL + 0.02, 0.92, H - 0.28, H - 0.1):
            lathe(
                b,
                [(0.05, -0.035), (0.085, -0.02), (0.09, 0), (0.085, 0.02), (0.05, 0.035)],
                IRON if y in (0.92, H - 0.28) else FRAME,
                P(s * (W + 0.02), y, l),
                sides=10,
            )
        tube(
            b,
            [P(s * (belly(y) + 0.035), y, l) for y in (SILL, 0.4, 0.05, -0.12, -0.25)],
            [0.06, 0.055, 0.05, 0.06],
            BEAM,
            8,
            3,
            0.25,
        )
    # sill and head rails, each of two steps
    for y, h in ((SILL, 0.06), (H - 0.02, 0.07)):
        B(b, s * (W - 0.04), s * (W + 0.05), y - h, y + h, 0, L, FRAME, 0.014)
        B(b, s * (W + 0.05), s * (W + 0.085), y - h * 0.4, y + h * 0.4, 0, L, BEAM, 0.01)
    # window: a frame flush with the hide and a thin sill, out of the post's view
    l0, l1, y0, y1 = WIN
    for q in (
        (l0 - 0.07, l0, y0 - 0.05, y1 + 0.07),
        (l1, l1 + 0.07, y0 - 0.05, y1 + 0.07),
        (l0 - 0.07, l1 + 0.07, y1, y1 + 0.07),
        (l0 - 0.1, l1 + 0.1, y0 - 0.06, y0),
    ):
        B(b, s * (W - 0.04), s * (W + 0.055), q[2], q[3], q[0], q[1], FRAME, 0.01)
    # its blind, rolled over it
    tube(
        b,
        [P(s * (W + 0.10), y1 + 0.15 + 0.01 * math.sin(k * 2.1), l0 - 0.1 + k * (l1 - l0 + 0.2) / 6) for k in range(7)],
        [0.045, 0.055, 0.05, 0.056, 0.05, 0.054, 0.045],
        ROLL,
        10,
        3,
        0.12,
    )
    for l in (l0 + 0.06, l1 - 0.06):
        tube(
            b,
            [
                P(s * (W + 0.10 + 0.06 * math.cos(t)), y1 + 0.15 + 0.06 * math.sin(t), l)
                for t in np.linspace(0, 2 * math.pi, 11)
            ],
            [0.01, 0.01],
            THREAD,
            4,
            1,
        )


# Hide stretched over each bay, sagging out between the posts, wrinkled at the edges
def hide(s, l0, l1, y0, y1, mat, hole=None):
    """A bay's hide on one side (s), and the tree that finds points on it."""
    ls = list(np.linspace(l0, l1, 9 + int(9 * (l1 - l0))))
    ys = list(np.linspace(y0, y1, 16))
    if hole:
        for h in hole[:2]:
            ls[int(np.argmin([abs(v - h) for v in ls]))] = h
        for h in hole[2:]:
            ys[int(np.argmin([abs(v - h) for v in ys]))] = h
    V = []
    F = []
    n = len(ys)
    for l in ls:
        for y in ys:
            u, v = (l - l0) / (l1 - l0), (y - y0) / (y1 - y0)
            e = min(u, 1 - u, v, 1 - v)
            q = P(0, y, l)
            bulge = 0.075 * (16 * u * (1 - u) * v * (1 - v)) ** 0.5
            pull = 0.022 * math.sin((u if min(v, 1 - v) < min(u, 1 - u) else v) * 38 + s) * math.exp(-e * 14)
            V.append(
                P(
                    s * (W - 0.03 + bulge * (0.45 if hole else 1) + pull + 0.022 * n3(q, 4, s) + 0.008 * n3(q, 13, s)),
                    y,
                    l,
                )
            )
    for i in range(len(ls) - 1):
        for j in range(n - 1):
            cl, cy = (ls[i] + ls[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2
            if hole and hole[0] < cl < hole[1] and hole[2] < cy < hole[3]:
                continue
            F.append((i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1))
    o = mesh(b, V, F, mat, True, False)
    if s > 0:
        o.data.flip_normals()
    return BVHTree.FromPolygons(V, F)


def on(tree, s, y, l, off=0.006):
    hit = tree.ray_cast(P(s * 3, y, l), Vector((-s, 0, 0)))[0]
    return None if hit is None else hit + Vector((s * off, 0, 0))


def seam(tree, s, pts):
    path = curve([Vector((l, y, 0)) for l, y in pts], 10)
    q = [on(tree, s, v.y, v.x) for v in path]
    q = [v for v in q if v]
    tube(b, q, [0.006, 0.006], THREAD, 4, 1)
    for i in range(1, len(path) - 1, 2):
        t = (path[i + 1] - path[i - 1]).normalized()
        m = Vector((-t.y, t.x, 0)) * 0.035
        a, d = on(tree, s, path[i].y - m.y, path[i].x - m.x, 0.008), on(
            tree, s, path[i].y + m.y, path[i].x + m.x, 0.008
        )
        if a and d:
            tube(b, [a, d], [0.007, 0.007], THREAD, 4, 1)


for s in (-1, 1):
    y0, y1 = SILL + 0.05, H - 0.07
    hide(s, POSTS[0] + 0.05, POSTS[1] - 0.04, y0, y1, HIDE2)
    t = hide(s, POSTS[1] + 0.04, POSTS[2] - 0.04, y0, y1, HIDE2, WIN)
    seam(t, s, [(1.61, 1.85), (1.63, 1.4), (1.60, 0.9)])
    t = hide(s, POSTS[2] + 0.04, POSTS[3] - 0.04, y0, y1, HIDE)
    seam(t, s, [(1.85, 1.75), (2.25, 1.5), (2.6, 1.55), (3.15, 1.2)])
    seam(t, s, [(2.25, 1.5), (2.2, 1.2), (1.95, 0.95)])
    t = hide(s, POSTS[3] + 0.04, POSTS[4] - 0.05, y0, y1, HIDE)
    seam(t, s, [(3.45, 1.35), (3.95, 1.6), (4.6, 1.5)])
    seam(t, s, [(3.95, 1.6), (4.0, 1.25)])
    # ribs: a cradle of tusks out of the roots, in the bays past the window
    for c0, spread, cnt in ((2.5, 0.52, 6), (4.07, 0.52, 6)):
        for i in range(cnt):
            u = i / (cnt - 1) * 2 - 1
            base = c0 + u * spread * 0.55
            tip = c0 + u * spread * 1.1
            h = 0.40 + 0.20 * abs(u) + R.uniform(-0.04, 0.04)
            tube(
                b,
                [
                    P(s * (W + 0.05), SILL + 0.10, base),
                    P(s * (W + 0.20), SILL + 0.22, base + (tip - base) * 0.75),
                    P(s * (W + 0.22), SILL + 0.1 + h * 0.6, tip + u * 0.05),
                    P(s * (W + 0.13), SILL + 0.12 + h, tip - u * 0.06),
                ],
                [0.034, 0.038, 0.026, 0.004],
                BONE,
                7,
                4,
                0.1,
            )


# Swags of rotten cloth under the cornice, with a torn hem
def swag(s, l0, l1, drop, wall=None):
    nu, nv = 10 + int(14 * abs(l1 - l0)), 7
    V = []
    F = []
    for i in range(nu + 1):
        u = i / nu
        sag = drop * (0.45 + 0.55 * math.sin(math.pi * u)) if wall is None else drop
        hem = sag * (1 + 0.35 * n3((u * 9, s, l0), 1.7) + 0.16 * (((i * 7919 + int(l0 * 100)) % 5) / 5 - 0.5))
        for j in range(nv + 1):
            v = j / nv
            f = 0.035 * math.sin(u * 26 + 2 * n3((u * 3, v, l0), 1)) * (0.3 + v) + 0.03 * math.sin(
                v * 9 + 4 * u * (1 - u)
            ) * (1 if wall is None else 0)
            off = W + 0.13 + f
            y = H - 0.05 - hem * v
            l = l0 + u * (l1 - l0)
            V.append(P(s * off, y, l) if wall is None else P(l, y, wall[0] + wall[1] * (0.07 + f)))
    for i in range(nu):
        for j in range(nv):
            if j >= nv - 2 and R.random() < 0.13:
                continue
            a = i * (nv + 1) + j
            F.append((a, a + nv + 1, a + nv + 2, a + 1))
    mesh(b, V, F, CLOTH, True, False)


for s in (-1, 1):
    swag(s, POSTS[2], POSTS[3], 0.30)
    swag(s, POSTS[3], L - 0.02, 0.30)
    swag(s, -0.02, 0.20, 0.6)
    swag(s, L - 0.2, L + 0.02, 0.7)


# End walls: planks round the door opening; the front one is closed
def endwall(l, sg, door):
    x = -W + 0.02
    while x < W - 0.03:
        w = min(R.uniform(0.12, 0.17), W - 0.02 - x)
        w = W - 0.02 - x if W - 0.02 - x - w < 0.06 else w
        inner = door and x + w > -DOOR_W and x < DOOR_W
        spans = ([(x, x + w, -1, 0)] if inner else []) + [(x, x + w, DOOR_H if inner else 0, H + 0.02)]
        if inner and x < -DOOR_W:
            spans.append((x, -DOOR_W, 0, DOOR_H))
        if inner and x + w > DOOR_W:
            spans.append((DOOR_W, x + w, 0, DOOR_H))
        for x0, x1, y0, y1 in spans:
            if y0 <= 0 and not (inner and y0 == 0):
                y0 = foot(min(abs(x0), abs(x1)) * 0.7 + max(abs(x0), abs(x1)) * 0.3)
            if y1 == H + 0.02:
                y1 = ry((x0 + x1) / 2) - 0.05
            B(b, x0 + 0.003, x1 - 0.003, y0, y1, l, l + sg * (0.035 + R.uniform(0, 0.01)), R.choice(PL), 0.004)
        x += w


endwall(0, -1, True)
endwall(L, 1, False)
for l, sg in ((0, -1), (L, 1)):
    for x in (-W + 0.06, W - 0.06):
        B(b, x - 0.06, x + 0.06, SILL - 0.3, H, l - 0.02 * sg, l + sg * 0.07, BEAM, 0.015)
    B(b, -W, W, H - 0.1, H + 0.04, l, l + sg * 0.08, FRAME, 0.015)
    B(b, -1.05, 1.05, -0.1, 0.03, l, l + sg * 0.09, FRAME, 0.015)
    swag(1, -W + 0.05, -0.05, 0.24, (l, sg))
    swag(1, 0.05, W - 0.05, 0.24, (l, sg))
for x in (-1, 1):
    B(b, x * DOOR_W, x * (DOOR_W + 0.10), 0, DOOR_H + 0.02, 0.0, -0.06, FRAME, 0.012)
B(b, -DOOR_W - 0.13, DOOR_W + 0.13, DOOR_H, DOOR_H + 0.10, 0.0, -0.08, FRAME, 0.015)
B(b, -0.62, 0.62, 0.45, 1.7, L + 0.03, L + 0.05, DARK, 0.01)  # closed panel at the driver's back
for x in (-0.55, 0, 0.55):
    B(b, x - 0.05, x + 0.05, 0.4, 1.75, L + 0.04, L + 0.08, FRAME, 0.012)
for x in (-1, 1):  # handrails by the door
    tube(
        b,
        [P(x * 0.62, 0.75, -0.04), P(x * 0.62, 0.79, -0.10), P(x * 0.62, 1.21, -0.10), P(x * 0.62, 1.25, -0.04)],
        [0.017] * 4,
        IRON,
        8,
        4,
    )
# the lantern's bracket, on the door's left as one stands before it, and the lamp unlit
LX, LY, LL = W + 0.42, 1.62, 0.06
tube(
    b,
    [P(W, 1.45, LL), P(W + 0.15, 1.72, LL), P(W + 0.34, 1.88, LL), P(LX, 1.86, LL)],
    [0.022, 0.018, 0.016, 0.014],
    IRON,
    7,
    5,
)
tube(b, [P(W, 1.88, LL), P(LX, 1.87, LL)], [0.012, 0.012], IRON, 6, 1)
tube(b, [P(LX, 1.86, LL), P(LX, LY + 0.17, LL)], [0.008, 0.008], IRON, 5, 1)
lathe(b, [(0.02, 0.19), (0.03, 0.17), (0.085, 0.11), (0.075, 0.10), (0.001, 0.10)], IRON, P(LX, LY, LL), sides=6)
lathe(b, [(0.001, -0.12), (0.075, -0.12), (0.08, -0.10), (0.001, -0.10)], IRON, P(LX, LY, LL), sides=6)
for i in range(6):
    t = math.pi * i / 3
    tube(
        b,
        [
            P(LX + 0.066 * math.cos(t), LY - 0.10, LL + 0.066 * math.sin(t)),
            P(LX + 0.066 * math.cos(t), LY + 0.10, LL + 0.066 * math.sin(t)),
        ],
        [0.006, 0.006],
        IRON,
        4,
        1,
    )
done("body", b)
g = []
lathe(g, [(0.055, -0.10), (0.055, 0.10)], c.accent_material("lantern_glass"), P(LX, LY, LL), sides=6)
done("lantern_glass", g, P(LX, LY, LL))
# what closes the windows while no cabin shows through them
g = []
for s in (-1, 1):
    mesh(
        g,
        [P(s * (W - 0.05), y, l) for y, l in ((WIN[2], WIN[0]), (WIN[2], WIN[1]), (WIN[3], WIN[1]), (WIN[3], WIN[0]))],
        [(0, 1, 2, 3)],
        PANE,
        False,
        False,
    )
done("panes", g)

# --- Roof -------------------------------------------------------------------
r = []
xs = np.linspace(-EV, EV, 11)
l = -0.14
row = 0
while l < L + 0.13:  # sheets of iron, overlapping, with a standing seam
    l1 = min(l + 0.74, L + 0.14)
    V = []
    F = []
    dy = 0.006 * (row % 2)
    for off in (0, -0.035):
        for q in (l, l1 + 0.015):
            for x in xs:
                V.append(P(x, ry(x) + off + dy + 0.006 * n3((x, q, 0), 3), q))
    n = len(xs)
    for i in range(n - 1):
        F += [
            (i, i + 1, n + i + 1, n + i),
            (2 * n + i, 3 * n + i, 3 * n + i + 1, 2 * n + i + 1),
            (i, 2 * n + i, 2 * n + i + 1, i + 1),
            (n + i, n + i + 1, 3 * n + i + 1, 3 * n + i),
        ]
    F += [(0, n, 3 * n, 2 * n), (n - 1, 3 * n - 1, 4 * n - 1, 2 * n - 1)]
    mesh(r, V, F, IRON, True)
    if row:
        tube(r, [P(x, ry(x) + 0.012, l) for x in xs], [0.016, 0.016], IRON, 6, 1)
    l = l1
    row += 1
tube(r, [P(0, ry(0) + 0.02, -0.14), P(0, ry(0) + 0.02, L + 0.14)], [0.035, 0.035], IRON, 8, 1)
for s in (-1, 1):
    B(r, s * (EV - 0.09), s * (EV + 0.02), H + 0.0, H + 0.10, -0.16, L + 0.16, FRAME, 0.02)
    B(r, s * (EV - 0.02), s * (EV + 0.05), H + 0.085, H + 0.125, -0.18, L + 0.18, BEAM, 0.012)
    tube(r, [P(s * (EV + 0.01), H + 0.25, -0.1), P(s * (EV + 0.01), H + 0.25, L + 0.1)], [0.011, 0.011], IRON, 6, 1)
    for i in range(13):
        l = -0.02 + i * (L + 0.04) / 12
        big = i in (0, 12)
        k = 2.1 if big else (1.25 if i % 3 == 0 else 0.85)
        lathe(
            r,
            [
                (0.022 * k, 0),
                (0.03 * k, 0.02 * k),
                (0.014 * k, 0.05 * k),
                (0.026 * k, 0.10 * k),
                (0.012 * k, 0.14 * k),
                (0.001, 0.26 * k),
            ],
            IRON,
            P(s * (EV + 0.01), H + 0.115, l),
            sides=8,
        )
# Pediments: a carved board following the roof, scrolled underneath
for l, sg in ((-0.16, -1), (L + 0.16, 1)):
    n = 40
    V = []
    F = []
    for dl in (0, 0.06):
        for i in range(n + 1):
            x = -EV + 2 * EV * i / n
            u = abs(x) / EV
            top = ry(x) + 0.07 + 0.09 * math.exp(-((x / 0.16) ** 2)) + 0.05 * math.exp(-(((abs(x) - EV) / 0.12) ** 2))
            bot = ry(x) - 0.17 - 0.06 * abs(math.sin(u * math.pi * 2.5)) - 0.07 * math.exp(-((x / 0.2) ** 2))
            V += [P(x, bot, l + sg * dl), P(x, top, l + sg * dl)]
    m = 2 * (n + 1)
    for i in range(n):
        a = 2 * i
        F += [
            (a, a + 2, a + 3, a + 1),
            (m + a, m + a + 1, m + a + 3, m + a + 2),
            (a + 1, a + 3, m + a + 3, m + a + 1),
            (a, m + a, m + a + 2, a + 2),
        ]
    F += [(0, 1, m + 1, m), (m - 2, 2 * m - 2, 2 * m - 1, m - 1)]
    mesh(r, V, F, FRAME, False)
    f = l + sg * 0.07
    tube(r, [P(x, ry(x) + 0.02, f) for x in np.linspace(-EV + 0.05, EV - 0.05, 15)], [0.022, 0.022], BEAM, 6, 1)
    for s in (-1, 1):  # scrolls
        tube(
            r,
            [
                P(s * (0.22 + 0.13 * a / 9 * math.cos(a)), ry(0.3) - 0.05 + 0.13 * a / 9 * math.sin(a), f)
                for a in np.linspace(9, 1.5, 16)
            ],
            [0.02, 0.012],
            BEAM,
            6,
            1,
        )
    lathe(
        r,
        [(0.001, -0.03), (0.06, -0.02), (0.075, 0), (0.06, 0.02), (0.001, 0.03)],
        BRASS,
        P(0, ry(0) - 0.01, f),
        sides=10,
    )
# Stove pipe
px, pl = 0.94, 2.42
y0 = ry(px)  # over the cabin's stove (furniture.py)
lathe(r, [(0.17, -0.05), (0.16, 0.02), (0.10, 0.05), (0.085, 0.10)], IRON, P(px, y0, pl), sides=16)
tube(
    r,
    [
        P(px, y0, pl),
        P(px, y0 + 0.35, pl),
        P(px, y0 + 0.60, pl),
        P(px, y0 + 0.72, pl - 0.1),
        P(px, y0 + 0.74, pl - 0.28),
    ],
    [0.075] * 5,
    BRASS,
    14,
    5,
)
for y in (0.16, 0.42):
    lathe(r, [(0.075, -0.02), (0.092, -0.012), (0.092, 0.012), (0.075, 0.02)], IRON, P(px, y0 + y, pl), sides=14)
# The periscope's head, over the one in the cabin
qx, ql = -0.45, 0.80
lathe(
    r,
    [
        (0.10, -0.03),
        (0.10, 0.03),
        (0.06, 0.05),
        (0.045, 0.06),
        (0.045, 0.30),
        (0.06, 0.31),
        (0.06, 0.42),
        (0.03, 0.46),
        (0.001, 0.47),
    ],
    BRASS,
    P(qx, ry(qx), ql),
    sides=12,
)
B(r, qx - 0.04, qx + 0.04, ry(qx) + 0.32, ry(qx) + 0.41, ql - 0.10, ql - 0.04, IRON, 0.01)
done("roof", r)
# Hatch lid, hinged toward the door
h = []
hx, hl = 0.55, 1.25  # over the hatch of the cabin
lathe(
    h,
    [
        (0.27, -0.06),
        (0.27, 0.05),
        (0.31, 0.06),
        (0.32, 0.09),
        (0.29, 0.12),
        (0.15, 0.15),
        (0.04, 0.165),
        (0.001, 0.165),
    ],
    IRON,
    P(hx, ry(hx) - 0.02, hl),
    sides=24,
)
for i in range(12):
    a = i * math.pi / 6
    c.stud(h, P(hx + 0.25 * math.cos(a), ry(hx) + 0.105, hl + 0.25 * math.sin(a)), 0.016, IRONP, segments=6, rings=4)
tube(
    h,
    [
        P(hx - 0.1, ry(hx) + 0.15, hl),
        P(hx - 0.09, ry(hx) + 0.23, hl),
        P(hx + 0.09, ry(hx) + 0.23, hl),
        P(hx + 0.1, ry(hx) + 0.15, hl),
    ],
    [0.016] * 4,
    IRON,
    6,
    4,
)
done("hatch", h, P(hx, ry(hx) + 0.03, hl - 0.29))

# --- Door -------------------------------------------------------------------
d = []
x = -DOOR_W + 0.012
for i in range(6):
    w = (2 * DOOR_W - 0.024) / 6
    x0, x1 = x + i * w + 0.003, x + (i + 1) * w - 0.003
    slit = i in (2, 3)
    for y0, y1 in ([(0.02, 1.14), (1.32, DOOR_H - 0.015)] if slit else [(0.02, DOOR_H - 0.015)]):
        B(d, x0, x1, y0, y1, 0.0, -0.05, PL[i % 3], 0.005)
for a in ((-0.15, 0.15, 1.11, 1.15), (-0.15, 0.15, 1.31, 1.35), (-0.15, -0.115, 1.11, 1.35), (0.115, 0.15, 1.11, 1.35)):
    B(d, a[0], a[1], a[2], a[3], 0.01, -0.075, IRON, 0.006)
for y in (0.22, 0.80, 1.46):
    B(d, -DOOR_W + 0.01, 0.16, y - 0.03, y + 0.035, -0.05, -0.066, IRON, 0.005)
    tube(
        d,
        [P(0.15, y, -0.058), P(0.21, y + 0.04, -0.058), P(0.24, y + 0.015, -0.058)],
        [0.022, 0.014, 0.004],
        IRON,
        6,
        4,
    )
    tube(
        d,
        [P(0.15, y, -0.058), P(0.21, y - 0.04, -0.058), P(0.24, y - 0.015, -0.058)],
        [0.022, 0.014, 0.004],
        IRON,
        6,
        4,
    )
    lathe(d, [(0.032, -0.06), (0.032, 0.06)], IRON, P(-DOOR_W + 0.01, y, -0.06), sides=10)
    for k in range(4):
        c.stud(d, P(-0.27 + k * 0.12, y, -0.068), 0.013, IRONP, flat_axis=1, segments=6, rings=4)
B(d, 0.24, 0.32, 0.90, 1.08, -0.05, -0.07, IRON, 0.008)
tube(
    d,
    [P(0.28 + 0.05 * math.sin(a), 0.95 + 0.05 * math.cos(a), -0.10) for a in np.linspace(0, 2 * math.pi * 0.97, 14)],
    [0.011, 0.011],
    BRASS,
    6,
    1,
)
c.stud(d, P(0.28, 1.0, -0.08), 0.024, BRASS)
done("door", d, P(-DOOR_W, 0, -0.02))

# --- Chassis, driver's platform, steps ----------------------------------------
k = []
for s in (-1, 1):
    tube(
        k,
        [
            P(s * 0.62, -0.34, -0.05),
            P(s * 0.62, -0.35, 2),
            P(s * 0.62, -0.35, 4.9),
            P(s * 0.55, -0.20, 6.0),
            P(s * 0.5, -0.08, 7.1),
        ],
        [0.065, 0.07, 0.075, 0.065, 0.055],
        BEAM,
        8,
        5,
        0.2,
    )
WHEELS = ((0.62, 0.72), (2.62, 0.56), (5.40, 0.56))
for l, rad in WHEELS:
    y = GROUND + rad
    tube(k, [P(-1.62, y, l), P(1.62, y, l)], [0.05, 0.05], IRON, 10, 1)
    B(k, -1.2, 1.2, y - 0.075, y + 0.075, l - 0.07, l + 0.07, BEAM, 0.02)
    for s in (-1, 1):  # leaf springs carrying the frame
        for t in range(4):
            e = 0.52 - t * 0.1
            yb = min(y + 0.09, -0.46) + t * 0.015
            tube(
                k,
                [P(s * 0.8, yb + 0.16 * (q / 0.52) ** 2, l + q) for q in np.linspace(-e, e, 9)],
                [0.016, 0.016],
                IRON,
                4,
                1,
            )
        tube(k, [P(s * 0.8, y + 0.05, l), P(s * 0.72, -0.34, l)], [0.03, 0.035], IRON, 6, 1)
for i in range(7):
    B(
        k,
        -1.12,
        1.12,
        -0.10,
        -0.03 + R.uniform(-0.006, 0.006),
        L + 0.04 + i * 0.19,
        L + 0.22 + i * 0.19,
        R.choice(PL),
        0.008,
    )
for s in (-1, 1):  # chests that hold the seats, with an iron rail on top
    x0, x1 = s * 0.50, s * 1.02
    B(k, s * 0.45, s * 1.07, -0.03, 0.10, L + 0.18, L + 0.78, FRAME, 0.02)
    B(k, x0, x1, 0.10, 0.82, L + 0.23, L + 0.73, PL[1], 0.02)
    for q in (x0, x1):
        B(k, q - 0.035, q + 0.035, 0.10, 0.82, L + 0.20, L + 0.27, BEAM, 0.01)
        B(k, q - 0.035, q + 0.035, 0.10, 0.82, L + 0.69, L + 0.76, BEAM, 0.01)
    B(k, s * 0.47, s * 1.05, 0.80, 0.88, L + 0.20, L + 0.76, FRAME, 0.02)
    B(k, s * 0.45, s * 1.07, 0.88, 0.97, L + 0.18, L + 0.78, HIDE2, 0.035)
    z = [P(x0, 0.95, L + 0.3), P(x0, 1.13, L + 0.3), P(x1, 1.13, L + 0.3), P(x1, 0.95, L + 0.3)]
    tube(k, z, [0.017] * 4, IRON, 6, 1)
    z = [P(q.x, q.z, 1.05 - q.y + 0.36) for q in z]
    tube(k, z, [0.017] * 4, IRON, 6, 1)
    for q in (x0, x1):
        tube(k, [P(q, 1.13, L + 0.3), P(q, 1.13, L + 0.66)], [0.015] * 2, IRON, 6, 1)
    B(k, x0 + s * 0.1, x1 - s * 0.1, 0.3, 0.62, L + 0.73, L + 0.75, DARK, 0.006)
    c.stud(k, P(s * 0.76, 0.48, L + 0.765), 0.022, BRASS)
# dashboard: curved planks sweeping up at the front
prof = curve(
    [P(0, -0.04, L + 1.25), P(0, 0.02, L + 1.5), P(0, 0.22, L + 1.78), P(0, 0.62, L + 2.0), P(0, 0.72, L + 2.02)], 4
)
for i in range(9):
    w = 2.3 / 9
    x0 = -1.15 + i * w + 0.004
    x1 = x0 + w - 0.008
    V = []
    F = []
    m = len(prof) - R.randrange(0, 3)
    for j, q in enumerate(prof[:m]):
        t = (prof[min(j + 1, len(prof) - 1)] - prof[max(j - 1, 0)]).normalized()
        nn = Vector((0, -t.z, t.y)) * 0.035
        V += [q + Vector((x0, 0, 0)), q + Vector((x1, 0, 0)), q + Vector((x1, 0, 0)) + nn, q + Vector((x0, 0, 0)) + nn]
    for j in range(m - 1):
        for e in range(4):
            a = 4 * j
            F.append((a + e, a + (e + 1) % 4, a + 4 + (e + 1) % 4, a + 4 + e))
    F += [(0, 1, 2, 3), tuple(4 * (m - 1) + e for e in (3, 2, 1, 0))]
    mesh(k, V, F, R.choice(PL), False)
for s in (-1, 1):
    tube(k, [q + Vector((s * 1.15, 0, 0)) for q in prof], [0.04, 0.035], FRAME, 8, 1, 0.3)
B(k, -0.8, 0.8, -0.13, -0.04, -0.42, 0.0, FRAME, 0.015)  # back step and the hanging one
for x in (-0.55, 0.55):
    tube(k, [P(x, -0.08, -0.25), P(x, -0.28, -0.30), P(x, -0.46, -0.42)], [0.02] * 3, IRON, 6, 4)
B(k, -0.62, 0.62, -0.50, -0.45, -0.62, -0.32, PL[2], 0.012)
done("chassis", k)


# --- Wheels -----------------------------------------------------------------
def wheel(name, rad, spokes, at, s):
    w = []
    o = Vector((0, 0, 0))
    th = 0.05

    def ring(r0, r1, h, mat):
        lathe(w, [(r0, -h), (r1, -h), (r1, h), (r0, h), (r0, -h)], mat, o, "x", 24, False)

    ring(rad - 0.115, rad - 0.018, th, FRAME)
    ring(rad - 0.018, rad, th + 0.008, IRON)
    for i in range(spokes):
        a = 2 * math.pi * (i + 0.5) / spokes
        v = Vector((0, math.cos(a), math.sin(a)))
        tube(
            w,
            [v * 0.10 + Vector((s * 0.02, 0, 0)), v * (rad * 0.4), v * (rad - 0.10)],
            [0.040, 0.026, 0.032],
            PL[2] if i % 5 else PL[1],
            6,
            2,
            0.15,
        )
    for i in range(spokes // 2):  # bolted joints of the felloe
        a = 2 * math.pi * i / (spokes // 2)
        v = Vector((0, math.cos(a), math.sin(a))) * (rad - 0.065)
        c.stud(w, v + Vector((s * th, 0, 0)), 0.018, IRONP, flat_axis=0, segments=6, rings=4)
    hp = [(0.09, -0.13), (0.125, -0.10), (0.14, -0.03), (0.14, 0.05), (0.115, 0.10), (0.095, 0.14)]
    lathe(w, [(q, h * s) for q, h in hp], BEAM, o, "x", 14)
    for h in (-0.085, 0.085):
        lathe(w, [(0.11, h - 0.018), (0.142, h - 0.018), (0.142, h + 0.018), (0.11, h + 0.018)], IRON, o, "x", 14)
    lathe(w, [(0.085, 0.13 * s), (0.08, 0.19 * s), (0.05, 0.215 * s), (0.001, 0.22 * s)], BRASS, o, "x", 12)
    x = c.join(name, w)
    x.location = at
    objs.append(x)


for (l, rad), nm, sp in zip(WHEELS, ("rear", "middle", "front"), (12, 10, 10)):
    for s, sd in ((-1, "left"), (1, "right")):
        wheel(f"wheel_{nm}_{sd}", rad, sp, P(s * 1.50, GROUND + rad, l), s)

# --- Roots: grown over the sides, then fused into one gnarled mass --------------
g = []


def side(y, l, off):
    return belly(y) + 0.05 + off


def grow(s, l, y, ang, length, rad, depth):
    pts = []
    n = max(4, int(length / 0.10))
    a = ang
    for i in range(n + 1):
        off = 0.02 + 0.05 * abs(n3((l, y, s), 3)) + rad * 0.5
        pts.append(P(s * side(y, l, off), y, l))
        a += R.uniform(-0.55, 0.55) + 0.12 * math.sin(i)
        l += math.cos(a) * length / n
        y += math.sin(a) * length / n
        l = min(max(l, -0.03), L + 0.03)
        y = min(max(y, -0.10), H - 0.15)
        if WIN[0] - 0.20 < l < WIN[1] + 0.14 and WIN[2] - 0.12 < y < WIN[3] + 0.2:
            break
        if depth and R.random() < 0.42 and i > 0:
            grow(
                s,
                l,
                y,
                a + R.choice((-1, 1)) * R.uniform(0.5, 1.2),
                length * R.uniform(0.35, 0.6),
                max(rad * 0.62, 0.015),
                depth - 1,
            )
    if len(pts) > 2:
        tube(g, pts, [rad, max(rad * 0.75, 0.015), 0.012], ROOT, 8, 3, 0.4)


for s in (-1, 1):
    for l0, l1 in ((POSTS[2], POSTS[3]), (POSTS[3], L)):  # thick nest at the sill, under the ribs
        for i in range(4):
            y = SILL + R.uniform(-0.02, 0.10)
            q = [
                (l0 + (l1 - l0) * t, y + R.uniform(-0.09, 0.07) - 0.10 * math.sin(math.pi * t))
                for t in np.linspace(0, 1, 9)
            ]
            tube(
                g,
                [P(s * side(b_, a_, 0.05 + R.uniform(0, 0.07)), b_, a_) for a_, b_ in q],
                [0.022, 0.042, 0.04, 0.022],
                ROOT,
                8,
                4,
                0.5,
            )
        for i in range(6):
            grow(
                s,
                R.uniform(l0 + 0.1, l1 - 0.1),
                SILL,
                R.choice((1, -1)) * R.uniform(0.6, 2.5),
                R.uniform(0.5, 0.95),
                0.03,
                2,
            )
    for l in POSTS:
        for i in range(3):
            grow(
                s,
                l + R.uniform(-0.05, 0.05),
                R.uniform(-0.05, 0.3),
                math.pi / 2 + R.uniform(-0.25, 0.25),
                R.uniform(1.0, 2.0),
                0.034,
                2,
            )
    # over the eave and at the driver's feet
    for l in (0.30, 1.72, 3.3):
        tube(
            g,
            [
                P(s * (W + 0.10), H - 0.5, l),
                P(s * (EV + 0.10), H - 0.05, l + 0.1),
                P(s * (EV + 0.03), H + 0.15, l + 0.18),
                P(s * (EV - 0.25), ry(EV - 0.25) + 0.02, l + 0.3),
                P(s * (EV - 0.55), ry(EV - 0.55) + 0.01, l + 0.22),
            ],
            [0.035, 0.04, 0.034, 0.024, 0.006],
            ROOT,
            7,
            5,
            0.5,
        )
    for i in range(4):
        tube(
            g,
            [
                P(s * (1.2 - i * 0.06), 0.55 - i * 0.12, L - 0.1),
                P(s * 1.14, 0.32 - i * 0.06, L + 0.2 + i * 0.05),
                P(s * (1.16 - 0.05 * i), 0.08, L + 0.6),
                P(s * 1.05, -0.05, L + 1.0 + 0.12 * i),
            ],
            [0.04, 0.045, 0.035, 0.012],
            ROOT,
            7,
            5,
            0.5,
        )
    # the door's wall: up both sides
    for i in range(4):
        x = s * R.uniform(0.76, 1.2)
        tube(
            g,
            [
                P(x + s * 0.05 * math.sin(t * 1.7 + i), 0.0 + t * 0.27, -0.075 - 0.03 * abs(math.sin(t + i)))
                for t in range(4 + i)
            ],
            [0.034, 0.03, 0.006],
            ROOT,
            7,
            5,
            0.5,
        )
    # the shafts: wood that turns into a living limb and claws the ground
    e = 1 if s > 0 else 0.0
    q = [
        P(s * 0.5, -0.08, 6.5),
        P(s * 0.52, -0.10, 7.1),
        P(s * (0.62 + 0.1 * e), -0.28, 7.45),
        P(s * (0.62 + 0.25 * e), -0.42, 7.8),
        P(s * (0.75 + 0.3 * e), -0.40, 8.2),
        P(s * (0.86 + 0.35 * e), -0.62, 8.45),
        P(s * (0.86 + 0.4 * e), GROUND + 0.20, 8.55),
    ]
    tube(g, q, [0.06, 0.085, 0.10, 0.075, 0.08, 0.06, 0.045], ROOT, 9, 6, 0.55)
    tip = q[-1]
    for a in (-0.9, 0, 0.9):
        tube(
            g,
            [
                tip + Vector((0, 0, 0.06)),
                tip + Vector((0.12 * math.sin(a), -0.08 * math.cos(a), -0.05)),
                tip + Vector((0.17 * math.sin(a), -0.14 * math.cos(a), -0.24)),
            ],
            [0.04, 0.028, 0.006],
            ROOT,
            6,
            4,
            0.4,
        )
    for t in (2, 3, 4):
        tube(
            g,
            [q[t], q[t] + Vector((0.02, 0.02, -0.14)), q[t] + Vector((0.05 * s, -0.03, -0.30))],
            [0.035, 0.02, 0.004],
            ROOT,
            6,
            4,
            0.4,
        )
rt = c.join("roots", g)
m = rt.modifiers.new("v", "REMESH")
m.mode = "VOXEL"
m.voxel_size = 0.015
bpy.ops.object.modifier_apply(modifier="v")
bm = bmesh.new()
bm.from_mesh(rt.data)
seen = set()
crumbs = []
for v in bm.verts:  # islands too small to be a root
    if v in seen:
        continue
    isle, todo = [], [v]
    seen.add(v)
    while todo:
        q = todo.pop()
        isle.append(q)
        for e in q.link_edges:
            k_ = e.other_vert(q)
            if k_ not in seen:
                seen.add(k_)
                todo.append(k_)
    if len(isle) < 900:
        crumbs += isle
bmesh.ops.delete(bm, geom=crumbs, context="VERTS")
for _ in range(2):
    bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.4, use_axis_x=True, use_axis_y=True, use_axis_z=True)
bm.normal_update()
for v in bm.verts:
    v.co += v.normal * (0.010 * n3(v.co, 11) + 0.006 * n3(v.co, 27))
inside = [v for v in bm.verts if KEEL < v.co.z < H and 0.0 < 1.05 - v.co.y < L and abs(v.co.x) < belly(v.co.z) - 0.055]
bmesh.ops.delete(bm, geom=inside, context="VERTS")  # none may come through the cabin's walls
bm.to_mesh(rt.data)
bm.free()
c.reduce(rt, 15000)
for p in rt.data.polygons:
    p.use_smooth = True
c.lay_surface(rt, (0, 0))
objs.append(rt)

c.export_pieces(objs, c.output_path("exterior.glb", "carriage"))
