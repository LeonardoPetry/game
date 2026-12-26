# The lamplighter, seated on the cabin's bench (card #126): whoever is let
# in travels inside, and the door's flat portrait would show as a cut-out from close
# and from the side. No generator of models: the shape comes from the outlines of
# three pictures of him at the same height (arte/visitantes/originais/), and their
# paint is laid over it.
#
# How it is built:
#   1. every part (head, coat, skirt of the coat, sleeves, legs) is a skin given by a
#      function: at each height, the front's picture says how wide it is and the
#      profile's how deep; what is between them is a rounded section, which no
#      picture shows;
#   2. the features (nose, sockets, brows, lips, cheekbones, and what hangs from the
#      strap) are pushed out of or into it, at the places measured on the pictures;
#   3. each texel knows its point and its normal, so it takes the paint of the
#      picture that faces it most, blended where two do;
#   4. a skeleton carries the skins, and the seated pose goes with it as the
#      animation "sit".
#
# Everything is measured in units of the pictures at 1659 px wide: x from the
# middle of the face, y down from the top, depth as the profile's x (the face
# looks to smaller depths). In the game he looks at -Z, his left is -X, and the
# origin is on the floor, under his hips.
#
# Left out on purpose: the pole (a model of its own, not made yet), the breath and
# the turn of the head (game/carriage/seated_rider.gd moves the bones), and the
# hair as strands.
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/lamplighter.py [-- <output folder>]
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402
from art_pipeline import retexture  # noqa: E402

SOURCES = os.path.join(c.ROOT, "arte", "visitantes", "originais")
PICTURE_WIDTH = 1659.0
MIDDLE = 830.0
# Metres per unit. The figure of the pictures has a big head for its body: at this
# size the head is between a real one's and the portrait's at the door, and seated
# he does not tower over the player, whose eyes are low (CabinWalker).
SCALE = 0.0007
# The bench's seat (tools/blender/bench.py), in metres.
SEAT = 0.45
# The pictures are lit already, and the lantern lights them again: at their own
# brightness the skin went whole to the palette's lightest tone beside it.
SKIN_EXPOSURE = 0.58
CLOTH_EXPOSURE = 0.9
PIVOT = (0.0, 440.0, 832.0)
# The head beside the body's size, drawn in towards the top of the neck: the
# pictures' own looked too big on the bench (Leonardo, 22/12). The hands grow a
# little, for the sleeves they come out of.
HEAD_SIZE = 0.86
HEAD_BASE = np.array([0.0, 478.0, 842.0])
HAND_SIZE = 1.16
COLUMNS, RINGS = 88, 72
TEXTURE = 1024
# Where each part is in the texture: x, y, width, height, in texels, y down.
HEAD_RECT = (0, 0, 512, 288)
EAR_RECT = (0, 288, 128, 96)
NECK_RECT = (128, 288, 256, 96)
GLOVE_RECT = (384, 288, 128, 96)
TORSO_RECT = (512, 0, 512, 352)
SKIRT_RECT = (512, 352, 512, 288)
COLLAR_RECT = (512, 640, 512, 64)
SLEEVE_RECTS = {"L": (0, 384, 192, 256), "R": (192, 384, 192, 256)}
LEG_RECTS = {"L": (0, 640, 192, 256), "R": (192, 640, 192, 256)}
SHOE_RECT = (384, 640, 128, 64)

TOP = 186.0
# Height: value, down the head.
FACE = {186: 800, 189: 778, 194: 758, 203: 740, 217: 726, 235: 713, 265: 699, 300: 690, 318: 686, 332: 691, 343: 698,
        375: 701, 408: 700, 428: 702, 445: 703, 456: 707, 476: 701, 487: 705, 496: 716}
NAPE = {186: 800, 189: 828, 195: 850, 205: 873, 220: 895, 240: 912, 265: 924, 295: 930, 330: 930, 360: 926, 390: 916,
        415: 902, 440: 888, 496: 870}
WIDTH = {186: 0, 189: 24, 195: 40, 205: 56, 220: 70, 240: 81, 260: 87, 290: 91, 320: 92, 345: 91, 375: 88, 400: 85,
         430: 80, 450: 73, 465: 66, 480: 58, 496: 46}
WIDEST = {186: 800, 220: 818, 260: 830, 400: 836, 450: 826, 496: 800}
SQUARE = {186: 2.0, 260: 2.3, 343: 2.35, 400: 2.15, 440: 2.0, 470: 2.1, 496: 2.2}
# Where the hair and the whiskers begin in the profile's picture (depth), and how
# far they stand out from the skin.
HAIRLINE = {205: 780, 225: 806, 285: 803, 310: 797, 345: 806, 370: 797, 388: 782, 407: 763, 440: 758, 496: 760}
HAIR = {186: 0, 200: 6, 220: 12, 290: 15, 330: 12, 400: 11, 425: 15, 455: 13, 480: 5, 496: 0}
# The jaw's edge climbs from the chin to the nape: degrees from the front.
JAW = {0: 496, 25: 494, 50: 484, 80: 470, 110: 448, 140: 432, 180: 428}
# The same features stand at slightly different heights in the two pictures.
PROFILE_HEIGHT = {186: 187, 318: 322, 343: 346, 399: 404, 408: 413, 436: 441, 455: 459, 496: 495, 560: 560}


def along(table, at, root=False):
    """The table's smooth line (monotone cubic) at these places. root: over the
    square root of the height from the top, as a round crown goes."""
    xs = np.array(sorted(table), dtype=float)
    ys = np.array([table[k] for k in sorted(table)], dtype=float)
    at = np.clip(np.asarray(at, dtype=float), xs[0], xs[-1])
    if root:
        xs, at = np.sqrt(xs - TOP), np.sqrt(at - TOP)
    h = np.diff(xs)
    d = np.diff(ys) / h
    m = np.concatenate([[d[0]], np.zeros(len(d) - 1), [d[-1]]])
    same = d[:-1] * d[1:] > 0
    w1, w2 = 2 * h[1:] + h[:-1], h[1:] + 2 * h[:-1]
    with np.errstate(divide="ignore", invalid="ignore"):
        m[1:-1] = np.where(same, (w1 + w2) / (w1 / d[:-1] + w2 / d[1:]), 0.0)
    i = np.clip(np.searchsorted(xs, at, side="right") - 1, 0, len(h) - 1)
    t = (at - xs[i]) / h[i]
    return ((2 * t ** 3 - 3 * t ** 2 + 1) * ys[i] + (t ** 3 - 2 * t ** 2 + t) * h[i] * m[i]
            + (3 * t ** 2 - 2 * t ** 3) * ys[i + 1] + (t ** 3 - t ** 2) * h[i] * m[i + 1])


def bump(x, y, at, size, power=2.0):
    return np.exp(-(np.abs((x - at[0]) / size[0]) ** power + np.abs((y - at[1]) / size[1]) ** power))


NOSE = {330: 0, 343: 5, 357: 12, 372: 19, 386: 25, 397: 29, 403: 27, 408: 18, 412: 5, 416: 0}
NOSE_WIDTH = {330: 9, 343: 9, 372: 11, 390: 14, 416: 15}


def features(x, y):
    """How far the face comes forward here, over the plain section."""
    a = np.abs(x)
    out = along(NOSE, y) * np.exp(-(a / along(NOSE_WIDTH, y)) ** 2.4)
    out += 13 * bump(a, y, (18, 400), (8, 8), 2.6)
    out -= 15 * bump(a, y, (40, 341), (24, 15), 2.6)
    out -= 6 * bump(a, y, (22, 337), (9, 13))
    out += 7 * bump(a, y, (42, 344), (17, 9))
    out += 5 * bump(a, y, (36, 319), (34, 8))
    out += 6 * bump(a, y, (68, 378), (22, 16))
    out -= 7 * bump(a, y, (62, 418), (16, 24))
    out += 4 * bump(a, y, (0, 429), (27, 6))
    out += 5 * bump(a, y, (0, 445), (25, 6))
    out -= 4 * bump(a, y, (0, 437), (38, 2.5))
    out -= 3 * bump(a, y, (0, 457), (24, 5))
    out += 4 * bump(a, y, (0, 478), (24, 13))
    # From the nostril to the corner of the mouth.
    fold = np.clip((y - 402) / 38, 0, 1)
    out -= 3 * np.exp(-((a - (27 + 15 * fold)) / 4) ** 2) * bump(0, y, (0, 420), (1, 20))
    return out


def skin(u, v, tufts=1.0):
    """The head's point for u round it (0 and 1 at the nape, 0.5 at the nose)
    and v down it: x, y, depth. Without tufts, the paint does not follow each of
    them from one picture to another."""
    t = np.abs(2 * u - 1)
    side = np.where(u < 0.5, -1.0, 1.0)
    angle = np.pi * t ** 1.25
    low = along(JAW, np.degrees(angle))
    y = TOP + (low - TOP) * (0.45 * v + 0.55 * v ** 2)
    wide = along(WIDTH, y, True)
    widest = along(WIDEST, y)
    front = np.cos(angle) > 0
    n = np.where(front, along(SQUARE, y), 2.1)
    x = wide * np.abs(np.sin(angle)) ** (2 / n) * side
    reach = np.where(front, widest - along(FACE, y, True), along(NAPE, y, True) - widest)
    depth = widest - np.sign(np.cos(angle)) * reach * np.abs(np.cos(angle)) ** (2 / n)
    # The nape draws in under the hair, to the neck.
    x = x * (1 - 0.36 * smooth(375, 430, y) * smooth(1.7, 2.6, angle))
    # Tufts, so the hair's outline is not a helmet's. Low: deeper, they striped
    # the head with their own shadows under a lantern held close.
    tuft = 1 + tufts * (0.07 * np.sin(y * 0.16 + depth * 0.05) + 0.05 * np.sin(y * 0.29 - depth * 0.04 + side))
    x = x + side * along(HAIR, y) * tuft * smooth(-12, 20, depth - along(HAIRLINE, y)) * np.abs(np.sin(angle)) ** 0.7
    facing = np.clip(np.cos(angle) * 2.5, 0, 1)
    return np.stack([x, y, depth - features(x, y) * facing], axis=-1)


def normals(p, middle=np.array([0.0, 340.0, 830.0])):
    du = np.gradient(p, axis=1)
    dv = np.gradient(p, axis=0)
    n = np.cross(du, dv)
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)
    # Outward: away from the middle, which is his head's when none is given.
    out = p - middle
    return n * np.where(np.sum(n * out, axis=(0, 1, 2)) < 0, -1.0, 1.0)


class Picture:
    """One of the pictures, its green cut away: a point asked for past the
    figure's edge gives the paint just inside it, clear of the black outline."""
    INSET = 7

    def __init__(self, name, mend=None):
        """mend: changes the picture's pixels (rows from the top) before they are read."""
        image = bpy.data.images.load(os.path.join(SOURCES, name))
        self.rgb = c.pixels(image)[::-1].astype(np.float64)
        if mend is not None:
            self.rgb = mend(self.rgb)
        self.k = self.rgb.shape[1] / PICTURE_WIDTH
        r, g, b = self.rgb[..., 0], self.rgb[..., 1], self.rgb[..., 2]
        figure = ~((g > r + 40) & (g > b + 40))
        # Loose strands of hair are thinner than this and go.
        figure = ~retexture.grow(~figure, 5)
        figure = retexture.grow(figure, 5)
        h, w = figure.shape
        some = figure.any(axis=1)
        self.left = np.where(some, figure.argmax(axis=1), w)
        self.right = np.where(some, w - 1 - figure[:, ::-1].argmax(axis=1), 0)
        self.top = int(some.argmax())
        # Between the legs, or past the coat's slit, there is green inside the
        # outline: each pixel of it takes the figure's nearest one on its row.
        # The black outline goes with it.
        solid = ~retexture.grow(~figure, self.INSET)
        cols = np.arange(w)[None].repeat(h, 0)
        before = np.maximum.accumulate(np.where(solid, cols, -w), axis=1)
        after = np.minimum.accumulate(np.where(solid, cols, 2 * w)[:, ::-1], axis=1)[:, ::-1]
        near = np.where(cols - before <= after - cols, before, after)
        near = np.where(solid.any(axis=1, keepdims=True), np.clip(near, 0, w - 1), cols)
        self.rgb = np.take_along_axis(self.rgb, near[..., None], axis=1)
        # Averaged to about a texel, so each one takes no stray line.
        r = 1
        self.soft = retexture._box_sum(self.rgb, r) / retexture._box_sum(np.ones(figure.shape), r)[..., None]

    def paint(self, x, y):
        row = np.clip((y * self.k).astype(int), self.top + self.INSET, self.rgb.shape[0] - 1)
        lo, hi = self.left[row] + self.INSET, self.right[row] - self.INSET
        col = np.clip((x * self.k), np.minimum(lo, hi), np.maximum(lo, hi)).astype(int)
        return self.soft[row, col]


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def paint_of(p, n, front, profile, back):
    """The colour of each point, from the pictures that face it."""
    x, y, depth = p[..., 0], p[..., 1], p[..., 2]
    ahead, aside, up = -n[..., 2], np.abs(n[..., 0]), -n[..., 1]
    # The face belongs to the front's picture, eyes above all: seen from the
    # side, they must be the same eyes.
    own = bump(np.abs(x), y, (38, 345), (34, 26), 4)
    w_front = smooth(0.46, 0.64, ahead + 0.4 * own)
    # Hair and whiskers are the profile's even where their edge faces forward.
    w_front = w_front * (1 - smooth(-10, -3, depth - along(HAIRLINE, y)) * smooth(196, 212, y))
    w_back = smooth(0.6, 0.8, -ahead)
    w_side = np.maximum(1 - w_front - w_back, 0)
    # No picture sees the crown: it takes the hair of the profile from as far
    # down as the point is from the head's side.
    crown = smooth(0.25, 0.75, up) * smooth(785, 815, depth)
    side = profile.paint(depth, along(PROFILE_HEIGHT, y) + crown * np.maximum(88 - np.abs(x), 0) * (0.2 + 0.7 * smooth(800, 840, depth)))
    # The back's picture is bald on top, against the other two: its hair, turned
    # over, covers that.
    fold = 318.0
    behind = back.paint(MIDDLE - x, np.where(y < fold, fold + (fold - y) * 0.6, np.minimum(y, 398)))
    return w_front[..., None] * front.paint(MIDDLE + x, np.maximum(y, 198)) + w_back[..., None] * behind + w_side[..., None] * side


class Figure:
    """The mesh being built: skins (grids of points), each with its rectangle of
    the texture, its paint and the bones that carry it."""

    def __init__(self):
        self.verts, self.uvs, self.faces, self.weights = [], [], [], []
        self.canvas = np.zeros((TEXTURE, TEXTURE, 3))

    def skin(self, points, u, v, rect, weights, outward):
        """Adds a grid. u, v: its place in the rectangle (x, y, width, height, in
        texels, y down). weights: bone -> how much it carries each point.
        outward: a point the faces look away from, one for each row or one."""
        rows, cols = points.shape[:2]
        base = len(self.verts)
        self.verts.extend(points.reshape(-1, 3))
        x, y, w, h = rect
        # Half a texel in, so no neighbour's paint shows at the seams.
        tu = (x + 0.5 + np.clip(u, 0, 1) * (w - 1)) / TEXTURE
        tv = 1 - (y + 0.5 + np.clip(v, 0, 1) * (h - 1)) / TEXTURE
        self.uvs.extend(np.stack([tu, tv], axis=-1).reshape(-1, 2))
        total = sum(np.broadcast_to(k, (rows, cols)) for k in weights.values())
        for q in range(rows * cols):
            self.weights.append({bone: float(np.broadcast_to(k, (rows, cols)).flat[q] / total.flat[q])
                                 for bone, k in weights.items()})
        n = np.cross(np.gradient(points, axis=1), np.gradient(points, axis=0))
        away = points - outward
        turned = np.sum(n * away) < 0
        for i in range(rows - 1):
            for k in range(cols - 1):
                q = (base + i * cols + k, base + (i + 1) * cols + k, base + (i + 1) * cols + k + 1, base + i * cols + k + 1)
                # Units have y down: a mirror, which turns the faces round.
                self.faces.append(q if turned else q[::-1])

    def paint(self, rect, colours, exposure=1.0):
        x, y, w, h = rect
        self.canvas[y:y + h, x:x + w] = colours * exposure

    def shut_eyes(self):
        """The paint with the eyelids down, for the blink."""
        self.paint(HEAD_RECT, self.shut)


def texels(rect):
    """u and v at the middle of each texel of a rectangle, matching skin()."""
    return np.meshgrid(np.linspace(0, 1, rect[2]), np.linspace(0, 1, rect[3]))


# The ear in the profile's picture: its middle, half sizes and lean.
EAR = (858.0, 366.0)
EAR_SIZE = (25.0, 42.0)
EAR_LEAN = np.radians(12)


def ear(r, a):
    """A point of the left ear's outer face: r from its middle, a round it."""
    s, t = r * np.cos(a), r * np.sin(a)
    narrow = 1 - 0.22 * t
    dx = EAR_SIZE[0] * s * narrow
    dy = EAR_SIZE[1] * t
    depth = EAR[0] + dx * np.cos(EAR_LEAN) - dy * np.sin(EAR_LEAN)
    y = EAR[1] + dy * np.cos(EAR_LEAN) + dx * np.sin(EAR_LEAN)
    # It opens to the back, its rim stands out and the shell goes in.
    out = 102 + 11 * (s + 0.6) + 4 * np.exp(-((r - 0.82) / 0.16) ** 2) - 7 * np.exp(-(r / 0.45) ** 2)
    return np.stack([out, y, depth], axis=-1)


def smaller(p):
    return HEAD_BASE + (p - HEAD_BASE) * HEAD_SIZE


def lids(p, front):
    """How much of the closed lid each point of the face takes, and its paint: the
    skin over the eye drawn down across it, and the lashes at its foot."""
    a, y = np.abs(p[..., 0]), p[..., 1]
    t = (a - 41) / 23
    top, foot = 332 + 13 * t ** 2, 352 - 6 * t ** 2
    share = smooth(1.0, 0.92, np.abs(t)) * smooth(-1.5, 0.5, y - top) * smooth(1.5, 0.0, y - foot) * (p[..., 2] < 790)
    down = np.clip((y - top) / np.maximum(foot - top, 1), 0, 1)
    skin_over = front.paint(MIDDLE + p[..., 0], top + 0.5 - 1.5 * down)
    lash = smooth(0.74, 0.88, down)[..., None]
    return share[..., None], skin_over * (1 - 0.18 * down[..., None]) * (1 - 0.8 * lash)


def add_head(fig, front, profile, back):
    # Closed under the jaw toward the neck.
    u, v = np.meshgrid(np.linspace(0, 1, COLUMNS + 1), np.linspace(0, 1, RINGS + 1))
    head = skin(u, v, 0.25)
    under = []
    for k in (0.93, 0.75, 0.45):
        ring = head[-1].copy()
        ring[:, 0] *= k
        ring[:, 2] = PIVOT[2] + (ring[:, 2] - PIVOT[2]) * k
        ring[:, 1] += (1 - k) * 8
        under.append(ring)
    grid = np.concatenate([head, np.stack(under)])
    gu = np.concatenate([u, u[:3]])
    gv = np.concatenate([v, np.ones((3, COLUMNS + 1))])
    middle = np.array([0.0, 340.0, 830.0])
    fig.skin(smaller(grid), gu, gv, HEAD_RECT, {"head": 1.0}, smaller(middle))
    p = skin(*texels(HEAD_RECT), 0.0)
    face = paint_of(p, normals(p), front, profile, back)
    fig.paint(HEAD_RECT, face, SKIN_EXPOSURE)
    share, lid = lids(p, front)
    fig.shut = (face + (lid - face) * share) * SKIN_EXPOSURE

    # The neck: skin, and at its foot the shirt's collar and the neckcloth.
    def neck(u, v):
        a = 2 * np.pi * u
        return np.stack([55 * np.sin(a), 430 + 150 * v, 838 + 14 * v - 55 * np.cos(a)], axis=-1)
    u, v = np.meshgrid(np.linspace(0, 1, 25), np.linspace(0, 1, 7))
    fig.skin(neck(u, v), u, v, NECK_RECT, {"neck": 1 - 0.6 * v, "chest": 0.6 * v}, np.array([0.0, 500.0, 845.0]))
    p = neck(*texels(NECK_RECT))
    strip = front.paint(MIDDLE + np.linspace(-14, 14, 29)[None], np.array([[516.0]])).mean(axis=1, keepdims=True)
    seen = front.paint(MIDDLE + p[..., 0] * 0.95, np.maximum(p[..., 1], 500))
    ahead = smooth(0.0, 0.3, (845 - p[..., 2]) / 60) * smooth(496, 506, p[..., 1])
    fig.paint(NECK_RECT, strip + (seen - strip) * ahead[..., None], SKIN_EXPOSURE)

    # The ears, the right one mirrored, each with its back.
    a, q = np.meshgrid(np.linspace(0, 2 * np.pi, 25), np.linspace(0, 1, 7))
    face = ear(q, a)
    behind = face.copy()
    behind[..., 0] -= 7 * (1 - q ** 6) + 1
    eu, ev = 0.5 + 0.48 * q * np.cos(a), 0.5 + 0.48 * q * np.sin(a)
    for side in (1, -1):
        for part, away in ((face, 60.0), (behind, 160.0)):
            grid = part.copy()
            grid[..., 0] *= side
            fig.skin(smaller(grid), eu, ev, EAR_RECT, {"head": 1.0}, smaller(np.array([away * side, EAR[1], EAR[0]])))
    tu, tv = texels(EAR_RECT)
    s, t = (tu - 0.5) / 0.48, (tv - 0.5) / 0.48
    e = ear(np.minimum(np.hypot(s, t), 0.84), np.arctan2(t, s))
    fig.paint(EAR_RECT, profile.paint(e[..., 2], along(PROFILE_HEIGHT, e[..., 1])), SKIN_EXPOSURE)


# The coat's body, down it: half width, front, back.
TORSO_WIDTH = {478: 72, 500: 118, 530: 172, 560: 208, 600: 226, 700: 228, 900: 224, 1050: 226, 1150: 222, 1230: 190}
TORSO_FACE = {478: 782, 500: 768, 560: 738, 620: 714, 700: 700, 850: 692, 1050: 694, 1150: 704, 1230: 740}
# What hangs from his strap stands out of the coat; 0 for whoever wears no strap.
HUNG = 1.0
TORSO_BACK = {478: 922, 500: 946, 560: 988, 620: 1010, 700: 1020, 850: 1012, 1000: 996, 1150: 1006, 1230: 980}


def torso(u, v):
    """The coat over the chest, closed: u as in skin(). What hangs from the
    strap stands out of it."""
    t = np.abs(2 * u - 1)
    side = np.where(u < 0.5, -1.0, 1.0)
    angle = np.pi * t
    y = 478 + 752 * v
    face, rear = along(TORSO_FACE, y), along(TORSO_BACK, y)
    middle = (face + rear) / 2
    n = 2.5
    x = along(TORSO_WIDTH, y) * np.abs(np.sin(angle)) ** (2 / n) * side
    depth = middle - np.sign(np.cos(angle)) * (rear - face) / 2 * np.abs(np.cos(angle)) ** (2 / n)
    ahead = np.clip(np.cos(angle) * 3, 0, 1)
    # The can leans to his right; the wicks hang beside it.
    out = 44 * bump(x + 0.25 * (y - 890), y, (10, 890), (46, 78), 5)
    out += 22 * bump(x, y, (124, 930), (24, 74), 4)
    out *= HUNG
    # The waistcoat lies under the coat's edges.
    opening = along({478: 60, 560: 70, 860: 82, 1150: 95, 1230: 95}, y)
    out -= 14 * (1 - smooth(opening - 8, opening + 4, np.abs(x))) * smooth(560, 640, y)
    return np.stack([x, y, depth - out * ahead], axis=-1)


HEM = 1655.0


def skirt(u, v):
    """The coat below the waist: open in front, u from its right edge round the
    back to its left one."""
    y = 1040 + (HEM - 1040) * v
    wide = along({1040: 232, 1100: 246, 1200: 262, 1300: 274, 1500: 296, 1660: 308}, y)
    # Close over the thighs, or it stands off them once he sits.
    face = along({1040: 684, 1200: 710, 1400: 738, 1660: 748}, y)
    rear = along({1040: 1004, 1200: 1012, 1400: 1020, 1660: 1030}, y)
    gap = along({1040: 0.4, 1200: 0.42, 1660: 0.46}, y)
    # Angle from the front, his right side first.
    angle = gap + (2 * np.pi - 2 * gap) * u
    n = 2.4
    x = -wide * np.sign(np.sin(angle)) * np.abs(np.sin(angle)) ** (2 / n)
    depth = (face + rear) / 2 - (rear - face) / 2 * np.sign(np.cos(angle)) * np.abs(np.cos(angle)) ** (2 / n)
    # Folds, deeper to the hem.
    fold = 9 * v * np.sin(angle * 9 + 0.6)
    return np.stack([x + fold * np.sign(x) * np.abs(np.sin(angle)), y, depth - fold * np.cos(angle)], axis=-1)


def collar(u, v):
    """The coat's collar, turned over: from behind the neck to its two points."""
    angle = 0.62 + (2 * np.pi - 1.24) * u
    ahead = (1 + np.cos(angle)) / 2
    top = np.stack([-78 * np.sin(angle), 436 + 70 * ahead, 846 - 72 * np.cos(angle)], axis=-1)
    reach = np.where(np.cos(angle) > 0, 146, 112)
    low = np.stack([-(148 + 32 * ahead) * np.sin(angle), 512 + 88 * ahead, 850 - reach * np.cos(angle)], axis=-1)
    crest = np.sin(np.pi * v)[..., None] * np.array([0.0, -6.0, 0.0])
    return top + (low - top) * v[..., None] + crest


def tube(points, radii):
    """A sleeve round a line: the point for a (0 to 1 round it, 0 at his front)
    and v along it, and where its middle is."""
    points = np.asarray(points, dtype=float)
    length = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))])
    length /= length[-1]

    def at(a, v):
        middle = np.stack([np.interp(v, length, points[:, k]) for k in range(3)], axis=-1)
        r = along(radii, v)
        angle = 2 * np.pi * a
        line = points[-1] - points[0]
        across = np.array([line[1], -line[0], 0.0]) / np.hypot(line[0], line[1])
        return middle + r[..., None] * (np.sin(angle)[..., None] * across + np.cos(angle)[..., None] * np.array([0, 0, -1.0])), middle
    return at


def paint_limb(p, middle, front, back, high=None):
    """Front and back pictures over a limb, never reaching its outline."""
    x = middle[..., 0] + (p[..., 0] - middle[..., 0]) * 0.8
    y = middle[..., 1] + (p[..., 1] - middle[..., 1]) * 0.8
    if high is not None:
        # Above this the coat hides it in the pictures: the cloth below, folded over.
        y = np.where(y < high, high + np.abs((high - y + 150) % 300 - 150), y)
    ahead = smooth(-0.25, 0.25, (middle[..., 2] - p[..., 2]) / np.maximum(np.linalg.norm(p - middle, axis=-1), 1e-6))
    return front.paint(MIDDLE + x, y) * ahead[..., None] + back.paint(MIDDLE - x, y) * (1 - ahead[..., None])


# The joints, on his left (x mirrors on the right): x, y, depth.
HIPS = np.array([0.0, 1190.0, 862.0])
SPINE = np.array([0.0, 1040.0, 862.0])
CHEST = np.array([0.0, 840.0, 862.0])
NECK = np.array([0.0, 540.0, 856.0])
SHOULDER = np.array([205.0, 604.0, 872.0])
ELBOW = np.array([340.0, 868.0, 872.0])
WRIST = np.array([458.0, 1140.0, 872.0])
THIGH = np.array([108.0, 1190.0, 862.0])
# The picture's legs are short for the bench: longer by this, or the feet hang.
LEG = 1.2
KNEE = np.array([134.0, 1190 + 385 * LEG, 862.0])
ANKLE = np.array([150.0, 1190 + 765 * LEG, 862.0])
SOLE = 1190 + 888 * LEG


def add_torso(fig, front, back):
    u, v = np.meshgrid(np.linspace(0, 1, 57), np.linspace(0, 1, 41))
    p = torso(u, v)
    y = p[..., 1]
    chest, spine = 1 - smooth(780, 900, y), 1 - smooth(980, 1100, y)
    fig.skin(p, u, v, TORSO_RECT, {"chest": chest, "spine": spine - chest, "hips": 1 - spine + 1e-6},
             np.stack([0 * y, y, 0 * y + 860], axis=-1))
    p = torso(*texels(TORSO_RECT))
    edge = along(TORSO_WIDTH, p[..., 1]) - 16
    x = np.clip(p[..., 0], -edge, edge)
    ahead = smooth(-0.15, 0.15, (858 - p[..., 2]) / 160)[..., None]
    fig.paint(TORSO_RECT, front.paint(MIDDLE + x, p[..., 1]) * ahead + back.paint(MIDDLE - x, p[..., 1]) * (1 - ahead),
              CLOTH_EXPOSURE)


def add_skirt(fig, front, profile, back):
    u, v = np.meshgrid(np.linspace(0, 1, 61), np.linspace(0, 1, 25))
    p = skirt(u, v)
    # Each half goes with its thigh, and past the knee with the shin.
    left = smooth(-60, 60, p[..., 0])
    leg = smooth(1070, 1270, p[..., 1])
    shin = smooth(KNEE[1] - 130, KNEE[1] + 30, p[..., 1])
    w = {"hips": 1 - leg + 1e-6}
    for name, half in (("L", left), ("R", 1 - left)):
        w[f"thigh.{name}"] = half * leg * (1 - shin)
        w[f"shin.{name}"] = half * leg * shin
    fig.skin(p, u, v, SKIRT_RECT, w, np.stack([0 * v, p[..., 1], 0 * v + 860], axis=-1))
    p = skirt(*texels(SKIRT_RECT))
    x, y, depth = p[..., 0], p[..., 1], p[..., 2]
    limit = along({1040: 218, 1100: 226, 1200: 246, 1300: 258, 1500: 280, 1660: 290}, y)
    seen = np.clip(x, -limit, limit)
    # The front panels start past the waistcoat's opening.
    seen = np.where(x < 0, np.minimum(seen, -112), np.maximum(seen, 128))
    row = np.minimum(y, 1622)
    n = normals(p)
    w_front, w_back = smooth(0.35, 0.7, -n[..., 2]), smooth(0.35, 0.7, n[..., 2])
    # The hand hangs over the profile's coat down to 1370.
    flank = profile.paint(np.clip(depth, 740, 1050), np.where(row < 1390, 1390 + (1390 - row) * 0.55, row))
    fig.paint(SKIRT_RECT, front.paint(MIDDLE + seen, row) * w_front[..., None]
              + back.paint(MIDDLE - np.clip(x, -limit, limit), row) * w_back[..., None]
              + flank * (1 - w_front - w_back)[..., None], CLOTH_EXPOSURE)


def add_collar(fig, front, profile, back):
    u, v = np.meshgrid(np.linspace(0, 1, 41), np.linspace(0, 1, 7))
    p = collar(u, v)
    fig.skin(p, u, v, COLLAR_RECT, {"chest": 1.0}, np.stack([0 * v, 0 * v + 640, 0 * v + 862], axis=-1))
    p = collar(*texels(COLLAR_RECT))
    n = normals(p)
    w_front, w_back = smooth(0.2, 0.6, -n[..., 2]), smooth(0.2, 0.6, n[..., 2])
    y = np.clip(p[..., 1], 470, 585)
    x = np.sign(p[..., 0]) * np.clip(np.abs(p[..., 0]), 88, 150)
    fig.paint(COLLAR_RECT, front.paint(MIDDLE + x, y) * w_front[..., None]
              + back.paint(MIDDLE - np.clip(p[..., 0], -120, 120), np.clip(p[..., 1], 448, 500)) * w_back[..., None]
              + profile.paint(np.clip(p[..., 2], 860, 930), np.clip(p[..., 1], 500, 560))
              * (1 - w_front - w_back)[..., None], CLOTH_EXPOSURE)


def add_limbs(fig, front, back, profile):
    for side, name in ((1, "L"), (-1, "R")):
        m = np.array([side, 1, 1])
        # The sleeve, from inside the coat's shoulder to the cuff, and into it.
        end = ELBOW + (WRIST - ELBOW) * 0.93
        line = [SHOULDER + [-72, 6, 0], SHOULDER, ELBOW, end, ELBOW + (WRIST - ELBOW) * 0.86]
        at = tube(np.array(line) * m, {0: 4, 0.03: 40, 0.11: 62, 0.22: 76, 0.5: 66, 0.73: 52, 0.75: 63, 0.93: 66, 0.945: 61, 1: 38})
        u, v = np.meshgrid(np.linspace(0, 1, 21), np.unique(np.concatenate([np.linspace(0, 1, 25), [0.03, 0.73, 0.75, 0.93, 0.945]])))
        p, middle = at(u, v)
        rect = SLEEVE_RECTS[name]
        bent = smooth(0.42, 0.6, v)
        chest = 1 - smooth(0.04, 0.24, v)
        fig.skin(p, u, v, rect, {"chest": chest, f"upperarm.{name}": (1 - chest) * (1 - bent), f"forearm.{name}": bent}, middle)
        fig.paint(rect, paint_limb(*at(*texels(rect)), front, back), CLOTH_EXPOSURE)

        at = tube(np.array([THIGH + [0, -40, 0], KNEE, ANKLE + [0, 6, 0]]) * m, {0: 100, 0.3: 98, 0.5: 84, 0.75: 76, 1: 78})
        u, v = np.meshgrid(np.linspace(0, 1, 21), np.linspace(0, 1, 27))
        p, middle = at(u, v)
        rect = LEG_RECTS[name]
        bent = smooth(KNEE[1] - 70, KNEE[1] + 70, p[..., 1])
        fig.skin(p, u, v, rect, {f"thigh.{name}": 1 - bent, f"shin.{name}": bent}, middle)
        p, middle = at(*texels(rect))
        for q in (p, middle):
            q[..., 1] = 1190 + (q[..., 1] - 1190) / LEG
        fig.paint(rect, paint_limb(p, middle, front, back, 1715), CLOTH_EXPOSURE)

        add_shoe(fig, side, name)
        add_glove(fig, side, name)
    # One shoe and one glove, painted once: the near shoe of the profile, and the
    # back of the glove hanging there.
    u, v = texels(SHOE_RECT)
    fig.paint(SHOE_RECT, profile.paint(716 + 285 * u, 2064 - (1 - v) * along({0: 26, 0.1: 50, 0.25: 72, 0.4: 92, 0.5: 100, 1: 100}, u)), CLOTH_EXPOSURE)
    u, v = texels(GLOVE_RECT)
    fig.paint(GLOVE_RECT, profile.paint(885 + 70 * u, 1195 + 90 * v), CLOTH_EXPOSURE)


def add_shoe(fig, side, name, ankle=ANKLE, sole=SOLE, size=1.0):
    """A boot along the foot, its toe turned a little out: round toe and heel, the
    waist drawn in between them, an instep that falls to the toe, a flat sole."""
    # Closer together at the two ends, which are round.
    u, a = np.meshgrid((1 - np.cos(np.linspace(0, np.pi, 23))) / 2, np.linspace(0, 1, 21), indexing="ij")
    # u from the toe (0) to the heel (1).
    top = along({0: 16, 0.03: 32, 0.1: 47, 0.25: 57, 0.4: 74, 0.55: 106, 0.7: 146, 0.9: 150, 1: 124}, u)
    half = along({0: 4, 0.02: 19, 0.06: 32, 0.14: 44, 0.28: 50, 0.42: 45, 0.6: 37, 0.8: 39, 0.92: 34, 0.98: 20, 1: 4}, u)
    angle = 2 * np.pi * a
    high = np.cos(angle)
    # Widest low down; over it the upper is round, under it the sole is flat.
    widest = 0.3 * top
    under = 9 * bump(u, 0, (0.62, 0), (0.12, 1)) + 7 * (1 - smooth(0, 0.12, u))
    up = np.where(high > 0, widest + (top - widest) * high, under + (widest - under) * (1 - np.abs(high) ** 0.45))
    x = size * half * np.sin(angle)
    ahead = size * (180 - 262 * u)
    turn = np.radians(14)
    p = np.stack([side * (ankle[0] + x * np.cos(turn) + ahead * np.sin(turn)), sole - size * up,
                  ankle[2] - ahead * np.cos(turn) + x * np.sin(turn)], axis=-1)
    fig.skin(p, u, 1 - up / top, SHOE_RECT, {f"foot.{name}": 1.0}, p.mean(axis=1, keepdims=True))


def add_glove(fig, side, name, elbow=ELBOW, wrist=WRIST, size=HAND_SIZE):
    """A gloved hand going on from the forearm: thumb ahead, palm to the leg,
    fingers together and a little bent."""
    m = np.array([side, 1, 1])
    along_arm = (wrist - elbow) / np.linalg.norm(wrist - elbow)
    thumb = np.array([0, 0, -1.0])
    palm = np.cross(along_arm, thumb)
    palm *= -np.sign(palm[0])

    def bone(points, radii, flat, rows=9, sides=11):
        points = [wrist + (along_arm * q[0] + thumb * q[1] + palm * q[2]) * size for q in points]
        t = np.linspace(0, 1, rows)
        path = np.stack([np.interp(t, np.linspace(0, 1, len(points)), np.array(points)[:, k]) for k in range(3)], axis=-1)
        r = np.interp(t, np.linspace(0, 1, len(radii)), radii) * size
        # Round ends.
        r = r * np.sqrt(np.clip(1 - np.clip((t - 0.86) / 0.15, 0, 1) ** 2, 0.02, 1))
        a = np.linspace(0, 2 * np.pi, sides)
        ring = np.cos(a)[None, :, None] * thumb + flat * np.sin(a)[None, :, None] * palm
        p = (path[:, None] + r[:, None, None] * ring) * m
        u, v = np.meshgrid(0.5 + 0.45 * np.cos(a), t)
        fig.skin(p, u, v, GLOVE_RECT, {f"hand.{name}": 1.0}, path[:, None] * m)

    bone([(-40, 0, 0), (10, 0, 0), (60, 0, 2), (112, 0, 6)], [36, 38, 50, 47], 0.55)
    for k, reach in enumerate((82, 94, 88, 68)):
        across = 36 - 24 * k
        bone([(92, across, 4), (92 + reach * 0.5, across, 8), (92 + reach, across, 26)], [13.5, 12.5, 11], 1.0, 7, 9)
    bone([(18, 30, 4), (58, 58, 14), (100, 62, 24)], [17, 15, 12], 1.0, 7, 9)


def game(p, sole=SOLE):
    """A point in units to Blender's coordinates, in metres, the floor at the soles."""
    p = np.asarray(p, dtype=float)
    return c.G(*(np.array([-p[0], sole - p[1], p[2] - HIPS[2]]) * SCALE))


# What a body's skeleton is made from; another figure's script gives its own.
JOINTS = {"hips": HIPS, "spine": SPINE, "chest": CHEST, "neck": NECK, "pivot": np.array(PIVOT), "shoulder": SHOULDER,
          "elbow": ELBOW, "wrist": WRIST, "thigh": THIGH, "knee": KNEE, "ankle": ANKLE, "sole": SOLE}


def bones(j):
    """Name -> parent, joint, end."""
    out = {"hips": (None, j["hips"], j["spine"]), "spine": ("hips", j["spine"], j["chest"]), "chest": ("spine", j["chest"], j["neck"]),
           "neck": ("chest", j["neck"], j["pivot"]), "head": ("neck", j["pivot"], np.array([0, 190, 832.0]))}
    for side, name in ((1, "L"), (-1, "R")):
        m = np.array([side, 1, 1])
        out[f"upperarm.{name}"] = ("chest", j["shoulder"] * m, j["elbow"] * m)
        out[f"forearm.{name}"] = (f"upperarm.{name}", j["elbow"] * m, j["wrist"] * m)
        out[f"hand.{name}"] = (f"forearm.{name}", j["wrist"] * m, (j["wrist"] + (j["wrist"] - j["elbow"]) * 0.4) * m)
        out[f"thigh.{name}"] = ("hips", j["thigh"] * m, j["knee"] * m)
        out[f"shin.{name}"] = (f"thigh.{name}", j["knee"] * m, j["ankle"] * m)
        out[f"foot.{name}"] = (f"shin.{name}", j["ankle"] * m, (j["ankle"] + [0, 60, -120]) * m)
    return out


def turn_to(rest, wanted):
    """The turn that takes two directions (the line, and one across it) to two others."""
    def frame(line, across):
        line = Vector(line).normalized()
        across = Vector(across)
        across = (across - line * across.dot(line)).normalized()
        return Matrix((line, across, line.cross(across))).transposed()
    return frame(*wanted) @ frame(*rest).transposed()


def sit(rig, arm=None, held=None, apart=9):
    """The seated pose, as the action "sit": hips on a bench of SEAT metres, feet on
    the floor, a little bent over himself, the hands on his thighs. Directions are
    Blender's: +Y ahead of him, Z up, his left on -X.
    arm: where another figure's hands go instead: for a side (L or R, and its sign)
    and where its joints are, the wrist, the way the elbow points, and the turn of
    the forearm and of the hand, each as the two directions of turn_to().
    held: the bone, if any, of a thing modelled as it is held, already seated.
    apart: how far each thigh turns out, in degrees."""
    bpy.context.view_layer.objects.active = rig
    X = Vector((1, 0, 0))
    lean = {"hips": 6, "spine": -4, "chest": -13, "neck": -9, "head": -1}
    turns = {name: Matrix.Rotation(math.radians(a), 3, X) for name, a in lean.items()}
    head = {name: rig.data.bones[name].head_local.copy() for name in rig.data.bones.keys()}
    at = {"hips": Vector((0, 0, SEAT + 88 * SCALE))}

    def follow(name):
        parent = rig.data.bones[name].parent.name
        at[name] = at[parent] + turns[parent] @ (head[name] - head[parent])

    for name in ("spine", "chest", "neck", "head"):
        follow(name)
    for name, s in (("L", -1), ("R", 1)):
        thigh, shin, foot = (f"{k}.{name}" for k in ("thigh", "shin", "foot"))
        follow(thigh)
        rest = head[shin] - head[thigh]
        # The knee as low as the shin lets it, with the sole on the floor.
        knee_height = head[shin].z
        drop = at[thigh].z - knee_height
        flat = math.sqrt(max(rest.length ** 2 - drop ** 2, 0))
        splay = math.radians(apart)
        turns[thigh] = turn_to((rest, (1, 0, 0)), ((s * math.sin(splay) * flat, math.cos(splay) * flat, -drop), (1, 0, 0)))
        follow(shin)
        turns[shin] = Matrix.Rotation(-s * splay, 3, "Z")
        follow(foot)
        turns[foot] = turns[shin]

        upper, fore, hand = (f"{k}.{name}" for k in ("upperarm", "forearm", "hand"))
        follow(upper)
        a, b = (head[fore] - head[upper]).length, (head[hand] - head[fore]).length
        along_thigh = (at[shin] - at[thigh]).normalized()
        if arm is None:
            # The wrist over the thigh, resting on the coat.
            wrist = at[thigh] + along_thigh * 175 * SCALE + Vector((s * 6 * SCALE, 0, 152 * SCALE))
            out = Vector((s * 0.75, -0.65, -0.1))
            fore_across = (-s * 0.6, 0.4, 0.8)
            hand_way = (along_thigh + Vector((-s * 0.25, 0, -0.06)), (-s, 0.25, 0))
        else:
            wrist, out, fore_across, hand_way = arm(name, s, at, turns, head)
        reach = wrist - at[upper]
        d = min(reach.length, (a + b) * 0.995)
        way = reach.normalized()
        out = (out - way * out.dot(way)).normalized()
        k = (a * a - b * b + d * d) / (2 * d)
        elbow = at[upper] + way * k + out * math.sqrt(max(a * a - k * k, 0))
        turns[upper] = turn_to((head[fore] - head[upper], (0, 1, 0)), (elbow - at[upper], (0, 1, 0.4)))
        follow(fore)
        turns[fore] = turn_to((head[hand] - head[fore], (0, 1, 0)), (wrist - at[fore], fore_across))
        follow(hand)
        turns[hand] = turn_to((head[hand] - head[fore], (0, 1, 0)), hand_way)

    if held is not None:
        at[held], turns[held] = head[held], Matrix.Identity(3)

    action = bpy.data.actions.new("sit")
    rig.animation_data_create()
    rig.animation_data.action = action
    for bone in rig.data.bones:
        pose = rig.pose.bones[bone.name]
        pose.rotation_mode = "QUATERNION"
        pose.matrix = Matrix.Translation(at[bone.name]) @ (turns[bone.name] @ bone.matrix_local.to_3x3()).to_4x4()
        bpy.context.view_layer.update()
        pose.keyframe_insert("location", frame=1)
        pose.keyframe_insert("rotation_quaternion", frame=1)


def save(canvas, folder, name):
    high, wide = canvas.shape[:2]
    out = bpy.data.images.new(name, wide, high)
    rgba = np.concatenate([canvas[::-1] / 255, np.ones((high, wide, 1))], axis=-1).astype(np.float32)
    out.pixels.foreach_set(rgba.ravel())
    out.filepath_raw = os.path.join(folder, f"{name}.png")
    out.file_format = "PNG"
    out.save()
    return out


def export_figure(fig, name, joints, top, arm=None, held=None, apart=9, seated=True):
    """Writes the figure's model and its two paints (eyes open and shut), with its
    skeleton and seated. held: a bone more, and the one that carries it (see sit()).
    seated: False leaves the figure standing, for the game to move, and with no
    second paint: it has no eyes to shut."""
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    folder = os.path.abspath(args[0]) if args else os.path.join(c.ROOT, "assets", "graphics", "visitors")
    os.makedirs(folder, exist_ok=True)
    out = save(fig.canvas, folder, f"{name}_albedo")
    if seated:
        fig.shut_eyes()
        save(fig.canvas, folder, f"{name}_eyes_closed")

    mesh = bpy.data.meshes.new("Body")
    mesh.from_pydata([tuple(game(q, joints["sole"])) for q in fig.verts], [], fig.faces)
    layer = mesh.uv_layers.new(name="UVMap").data
    for loop in mesh.loops:
        layer[loop.index].uv = fig.uvs[loop.vertex_index]
    for poly in mesh.polygons:
        poly.use_smooth = True
    mesh.update()
    body = bpy.data.objects.new("Body", mesh)
    bpy.context.scene.collection.objects.link(body)
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    # The coat's skirt is a sheet, seen from inside where it opens.
    mat.use_backface_culling = False
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = out
    tex.interpolation = "Closest"
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.85
    mesh.materials.append(mat)

    rig = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig"))
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    skeleton = bones(joints)
    if held is not None:
        skeleton[held[0]] = (held[1], np.array([0.0, joints["sole"], HIPS[2]]), np.array([0.0, joints["sole"] - 100, HIPS[2]]))
    for bone_name, (parent, start, end) in skeleton.items():
        bone = rig.data.edit_bones.new(bone_name)
        bone.head, bone.tail = game(start, joints["sole"]), game(end, joints["sole"])
        if parent:
            bone.parent = rig.data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    groups = {key: body.vertex_groups.new(name=key) for key in rig.data.bones.keys()}
    for index, weights in enumerate(fig.weights):
        for key, weight in weights.items():
            if weight > 0.001:
                groups[key].add([index], weight, "REPLACE")
    body.parent = rig
    body.modifiers.new("rig", "ARMATURE").object = rig
    if seated:
        sit(rig, arm, held[0] if held is not None else None, apart)

    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    body.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(folder, f"{name}.glb"), export_format="GLB",
                              use_selection=True, export_image_format="NONE", export_animations=seated)
    print(f"MODEL {name}.glb tris={sum(len(q.vertices) - 2 for q in mesh.polygons)} height={(joints["sole"] - top) * SCALE:.3f}")
    return rig, body


def main():
    c.reset_scene()
    front, profile, back = (Picture(f"acendedor_{v}.jpg") for v in ("frente", "perfil", "costas"))
    fig = Figure()
    add_head(fig, front, profile, back)
    add_torso(fig, front, back)
    add_skirt(fig, front, profile, back)
    add_collar(fig, front, profile, back)
    add_limbs(fig, front, back, profile)
    return export_figure(fig, "lamplighter", JOINTS, TOP)


if __name__ == "__main__":
    main()
