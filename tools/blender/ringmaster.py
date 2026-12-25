# The Apresentador (cards #153 and #161), standing, made the way the lamplighter is
# (tools/blender/lamplighter.py, which explains it and lends the skins, the skeleton
# and the export): the shape from the outlines of three pictures of him at the same
# height, their paint laid over it.
#
# Everything is measured in pixels of his pictures (864 wide): x from the middle of
# the face, y down, depth as the profile's x. units() takes a point to the
# lamplighter's units, where the skeleton and the export work.
#
# The pictures came out with a man's proportions. Here his neck, arms and legs are
# longer than there: almost a man is what makes him wrong.
#
# Left out on purpose: any pose. He walks, claps, bows and reaches out in the game,
# bone by bone (game/carriage/ringmaster_figure.gd), so the .glb has no animation.
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/ringmaster.py [-- <output folder>]
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402
import lamplighter as man  # noqa: E402
from lamplighter import HEAD_RECT, HIPS, Figure, Picture, along, bump, smooth, texels, tube  # noqa: E402
from women import ellipse  # noqa: E402

# Units for each pixel: some 2.4 m from the soles to the top of the hat.
SIZE = 3.0
HIP, AXIS, MIDDLE = 640.0, 440.0, 432.0
LEG, ARM, LIFT = 1.14, 1.2, 20.0
SKIN, CLOTH, FELT = 0.72, 0.95, 0.95

HAT_RECT = (0, 288, 384, 96)
NECK_RECT = (384, 288, 128, 96)
BRIM_RECT = (384, 384, 128, 128)
HAND_RECT = (384, 512, 128, 128)
TORSO_RECT = (512, 0, 512, 352)
TAIL_RECTS = {"L": (512, 352, 256, 288), "R": (768, 352, 256, 288)}
COLLAR_RECT = (512, 640, 512, 64)
PELVIS_RECT = (512, 704, 512, 128)

SHOULDER, ELBOW, WRIST = (np.array(p, dtype=float) for p in ((92, 312, 446), (168, 438, 446), (272, 575, 446)))
THIGH, KNEE, ANKLE = (np.array(p, dtype=float) for p in ((46, HIP, 440), (57, 815, 442), (66, 1045, 446)))
SOLE = 1094.0


def units(p):
    p = np.asarray(p, dtype=float)
    y = (p[..., 1] - HIP) * SIZE
    return np.stack([p[..., 0] * SIZE, HIPS[1] + np.where(y > 0, y * LEG, y), HIPS[2] + (p[..., 2] - AXIS) * SIZE], axis=-1)


def raised(p):
    """A point of the head or of the hat, on the longer neck."""
    return units(np.asarray(p, dtype=float) - [0.0, LIFT, 0.0])


# --- Head ---

# Height: value, down the head, from inside the hat.
TOP = 132.0
WIDTH = {132: 42, 150: 45, 184: 45, 196: 44, 206: 41, 216: 37, 226: 33, 236: 27, 244: 19, 250: 11, 254: 5}
FACE = {132: 378, 150: 373, 166: 370, 186: 372, 201: 371, 216: 372, 226: 374, 236: 376, 246: 377, 251: 381, 254: 388}
NAPE = {132: 474, 150: 476, 176: 473, 186: 472, 196: 469, 206: 465, 216: 461, 232: 458, 254: 450}
JAW = {0: 254, 30: 252, 60: 247, 90: 240, 130: 234, 180: 232}
NOSE = {172: 0, 186: 3, 196: 7, 202: 8, 209: 4, 218: 1, 226: 0}


def features(x, y):
    """How far the cloth comes forward here, over the plain section."""
    a = np.abs(x)
    out = along(NOSE, y) * np.exp(-(a / 8) ** 2)
    out -= 9 * bump(a, y, (19, 179), (13, 10), 2.6)
    out += 3 * bump(a, y, (20, 164), (22, 5))
    out += 3 * bump(a, y, (31, 195), (12, 7))
    out -= 5 * bump(a, y, (27, 218), (11, 14))
    out += 3 * bump(a, y, (0, 246), (15, 6))
    # The teeth under it, all the way round the jaw.
    return out + 1.6 * np.sin(a * 1.05) * bump(0, y, (0, 220), (1, 15), 4) * smooth(4, 10, a)


def head(u, v):
    """u round it from the nape (0.5 at the nose), v down it."""
    t = np.abs(2 * u - 1)
    side = np.where(u < 0.5, -1.0, 1.0)
    angle = np.pi * t ** 1.15
    y = TOP + (along(JAW, np.degrees(angle)) - TOP) * v
    x, depth = ellipse(angle * side, along(WIDTH, y), along(FACE, y), along(NAPE, y), 2.3)
    return np.stack([x, y, depth - features(x, y) * np.clip(np.cos(angle) * 2.5, 0, 1)], axis=-1)


def add_head(fig, front, profile, back):
    u, v = np.meshgrid(np.linspace(0, 1, 105), np.linspace(0, 1, 77))
    grid = head(u, v)
    under = []
    for k in (0.9, 0.7, 0.4):
        ring = grid[-1].copy()
        ring[:, 0] *= k
        ring[:, 2] = 425 + (ring[:, 2] - 425) * k
        ring[:, 1] += (1 - k) * 3
        under.append(ring)
    grid = np.concatenate([grid, np.stack(under)])
    middle = np.array([0.0, 195.0, 420.0])
    fig.skin(raised(grid), np.concatenate([u, u[:3]]), np.concatenate([v, np.ones((3, u.shape[1]))]), HEAD_RECT, {"head": 1.0}, raised(middle))
    p = head(*texels(HEAD_RECT))
    x, y, depth = p[..., 0], p[..., 1], p[..., 2]
    ahead = -man.normals(p, middle)[..., 2]
    # The hollows of the eyes and the seam are the front's, from the side too.
    own = np.maximum(bump(np.abs(x), y, (19, 179), (17, 14), 4), bump(x, y, (0, 200), (9, 70), 4)) * (depth < 400)
    w_front = np.maximum(smooth(0.38, 0.6, ahead), smooth(0.2, 0.6, own))
    w_back = smooth(0.5, 0.75, -ahead)
    w_side = np.maximum(1 - w_front - w_back, 0)
    paint = (w_front[..., None] * front.paint(MIDDLE + x, np.maximum(y, 163))
             + w_side[..., None] * profile.paint(depth, np.maximum(y, 163 + 18 * smooth(430, 472, depth)))
             + w_back[..., None] * back.paint(MIDDLE - x, np.clip(y, 173, 234)))
    # The game's few tones lose what is only a little darker: the hollows deeper.
    hollow = bump(np.abs(x), y, (19, 180), (12, 9), 2.6) * (depth < 400)
    shade = smooth(178, 160, y) * 0.35
    fig.paint(HEAD_RECT, paint * (1 - 0.6 * hollow - shade * (1 - hollow))[..., None], SKIN)

    def neck(u, v):
        a = 2 * np.pi * u - np.pi
        x, depth = ellipse(a, 30 + 3 * v, 405 + 0 * v, 463 + 8 * v, 2.0)
        return np.stack([x, 212 + 78 * v, depth], axis=-1)
    u, v = np.meshgrid(np.linspace(0, 1, 25), np.linspace(0, 1, 9))
    fig.skin(units(neck(u, v)), u, v, NECK_RECT, {"neck": 1 - 0.7 * v, "chest": 0.7 * v, "head": 0.6 * smooth(0.4, 0, v)}, units([0.0, 250.0, 436.0]))
    p = neck(*texels(NECK_RECT))
    folded = 236 + np.abs((p[..., 1] - 212) % 40 - 20)
    fig.paint(NECK_RECT, profile.paint(np.clip(p[..., 2], 418, 452), folded), SKIN * 0.8)


# --- Hat ---

HAT_WIDTH = {60: 47, 70: 48, 78: 48, 86: 46, 96: 43, 106: 42, 126: 42, 140: 45, 154: 46}
HAT_FACE = {60: 380, 70: 380, 86: 381, 106: 382, 126: 378, 140: 374, 154: 371}
HAT_BACK = {60: 474, 72: 480, 84: 485, 96: 481, 106: 478, 126: 475, 154: 478}


def crown(u, v):
    """From the middle of its flat top (v 0) out to the edge and down to the brim."""
    angle = 2 * np.pi * u - np.pi
    share = np.clip(v / 0.2, 0, 1)
    # The top leans back, as if sat on.
    y = 62 + 92 * np.clip((v - 0.2) / 0.8, 0, 1)
    x, depth = ellipse(angle, along(HAT_WIDTH, y), along(HAT_FACE, y), along(HAT_BACK, y), 2.0)
    centre = 430.0
    y = y + 10 * smooth(1, 0, (y - 62) / 60) * (depth - centre) / 50 * share
    return np.stack([x * share, y, centre + (depth - centre) * share], axis=-1)


def brim(u, v):
    """Turned up at the sides, down at the back."""
    angle = 2 * np.pi * u - np.pi
    inner, inner_depth = ellipse(angle, 44, 373, 476, 2.0)
    outer, outer_depth = ellipse(angle, 72, 346, 501, 2.0)
    k = np.cos(angle)
    edge = 143 + np.where(k > 0, 8, 25) * k ** 2
    base = 153 + 4 * np.maximum(-k, 0)
    y = base + (edge - base) * v ** 1.6
    return np.stack([inner + (outer - inner) * v, y, inner_depth + (outer_depth - inner_depth) * v], axis=-1)


def add_hat(fig, front, profile, back):
    u, v = np.meshgrid(np.linspace(0, 1, 49), np.unique(np.concatenate([np.linspace(0, 1, 21), [0.2, 0.21]])))
    fig.skin(raised(crown(u, v)), u, v, HAT_RECT, {"head": 1.0}, raised([0.0, 112.0, 430.0]))
    p = crown(*texels(HAT_RECT))
    angle = 2 * np.pi * texels(HAT_RECT)[0] - np.pi
    y = np.maximum(p[..., 1], 74)
    w_front, w_back = smooth(0.5, 0.75, np.cos(angle)), smooth(0.5, 0.75, -np.cos(angle))
    fig.paint(HAT_RECT, front.paint(MIDDLE + p[..., 0], np.minimum(y, 143)) * w_front[..., None]
              + back.paint(MIDDLE - p[..., 0], np.minimum(y, 150)) * w_back[..., None]
              + profile.paint(p[..., 2], np.clip(y, 84, 134)) * (1 - w_front - w_back)[..., None], FELT)
    u, v = np.meshgrid(np.linspace(0, 1, 49), np.linspace(0, 1, 7))
    top = brim(u, v)
    for lower, away in ((0.0, 400.0), (3.0, -400.0)):
        sheet = top + np.array([0.0, lower, 0.0]) * np.sqrt(np.clip(1 - v, 0, 1))[..., None]
        fig.skin(raised(sheet), u, v, BRIM_RECT, {"head": 1.0}, raised(sheet + np.array([0.0, away, 0.0])))
    u, v = texels(BRIM_RECT)
    felt = front.paint(MIDDLE + np.linspace(-60, 60, 128)[None].repeat(128, 0), 148 + 6 * v)
    # Its edge is worn pale, which draws it against the dark.
    fig.paint(BRIM_RECT, felt * (0.8 + 1.0 * smooth(0.86, 0.97, v))[..., None], FELT)


# --- Coat ---

TORSO_WIDTH = {258: 34, 266: 48, 278: 72, 292: 94, 312: 104, 345: 104, 380: 98, 410: 93, 440: 88, 470: 85, 500: 88, 546: 97}
TORSO_FACE = {258: 410, 270: 402, 290: 391, 320: 379, 350: 371, 380: 364, 410: 360, 450: 361, 500: 363, 546: 368}
TORSO_BACK = {258: 474, 270: 487, 290: 505, 320: 517, 350: 520, 400: 514, 450: 506, 500: 499, 546: 501}


def torso(u, v):
    y = 258 + 288 * v
    angle = 2 * np.pi * u - np.pi
    x, depth = ellipse(angle, along(TORSO_WIDTH, y), along(TORSO_FACE, y), along(TORSO_BACK, y), 2.3)
    out = 8 * bump(x, y, (0, 294), (36, 13), 4)
    # The waistcoat and the shirt lie under the coat's edges.
    opening = along({258: 20, 310: 26, 400: 44, 480: 40, 546: 62}, y)
    out -= 5 * smooth(opening + 3, opening - 4, np.abs(x)) * smooth(312, 330, y)
    return np.stack([x, y, depth - out * (np.cos(angle) > 0)], axis=-1)


def pelvis(u, v):
    y = 505 + 212 * v
    angle = 2 * np.pi * u - np.pi
    x, depth = ellipse(angle, along({505: 80, 545: 90, 600: 89, 650: 88, 690: 80, 717: 52}, y),
                       along({505: 378, 545: 374, 640: 380, 690: 392, 717: 412}, y),
                       along({505: 490, 560: 497, 640: 496, 690: 484, 717: 465}, y), 2.3)
    return np.stack([x, y, depth], axis=-1)


def tail(u, v, side):
    """One tail of the coat: u from its edge at the front of the hip to the slit
    behind, its hem falling to a point beside the slit."""
    hem = 700 + 106 * smooth(0.15, 0.9, u) + 7 * np.sin(u * 37)
    y = 515 + (hem - 515) * v
    slit = 0.2 * smooth(670, 806, y)
    angle = 1.2 + (np.pi - slit - 1.2) * u
    wide = along({515: 94, 560: 102, 640: 110, 700: 113, 815: 108}, y)
    x, depth = ellipse(angle, wide, along({515: 370, 815: 376}, y), along({515: 502, 600: 513, 680: 523, 815: 531}, y), 2.3)
    fold = 3.5 * v * np.sin(angle * 10)
    return np.stack([side * (x + fold * np.sin(angle)), y, depth - fold * np.cos(angle)], axis=-1)


def collar(u, v):
    """The coat's collar, standing behind the neck and turned over to the front."""
    angle = 0.7 + (2 * np.pi - 1.4) * u
    ahead = (1 + np.cos(angle)) / 2
    top = np.stack([-(38 + 4 * ahead) * np.sin(angle), 244 + 34 * ahead, 440 - 38 * np.cos(angle)], axis=-1)
    low = np.stack([-(66 + 4 * ahead) * np.sin(angle), 270 + 52 * ahead, 442 - np.where(np.cos(angle) > 0, 56, 52) * np.cos(angle)], axis=-1)
    return top + (low - top) * v[..., None] - np.sin(np.pi * v)[..., None] * np.array([0.0, 5.0, 0.0])


def two_sided(p, front, back, limit, high, low=2000.0, behind=0.0):
    x = np.clip(p[..., 0], -limit, limit)
    ahead = smooth(-0.15, 0.15, (AXIS - p[..., 2]) / 70)[..., None]
    y = np.clip(p[..., 1], high, low)
    return front.paint(MIDDLE + x, y) * ahead + back.paint(MIDDLE - x, np.maximum(y, behind)) * (1 - ahead)


def add_coat(fig, front, profile, back):
    u, v = np.meshgrid(np.linspace(0, 1, 65), np.linspace(0, 1, 45))
    p = torso(u, v)
    y = p[..., 1]
    chest, spine = 1 - smooth(395, 455, y), 1 - smooth(495, 545, y)
    axis = np.stack([0 * y, y, 0 * y + AXIS], axis=-1)
    fig.skin(units(p), u, v, TORSO_RECT, {"chest": chest, "spine": spine - chest + 1e-6, "hips": 1 - spine + 1e-6}, units(axis))
    p = torso(*texels(TORSO_RECT))
    fig.paint(TORSO_RECT, two_sided(p, front, back, along(TORSO_WIDTH, p[..., 1]) - 10, 262, behind=268), CLOTH)

    u, v = np.meshgrid(np.linspace(0, 1, 49), np.linspace(0, 1, 15))
    p = pelvis(u, v)
    leg = smooth(630, 715, p[..., 1]) * 0.8
    left = smooth(-25, 25, p[..., 0])
    fig.skin(units(p), u, v, PELVIS_RECT, {"hips": 1 - leg, "thigh.L": leg * left, "thigh.R": leg * (1 - left)},
             units(np.stack([0 * v, p[..., 1], 0 * v + AXIS], axis=-1)))
    p = pelvis(*texels(PELVIS_RECT))
    # Behind, the tails cover the trousers in the picture.
    fig.paint(PELVIS_RECT, front.paint(MIDDLE + np.clip(p[..., 0], -72, 72), np.maximum(p[..., 1], 556)), CLOTH)

    for side, name in ((1, "L"), (-1, "R")):
        u, v = np.meshgrid(np.linspace(0, 1, 33), np.linspace(0, 1, 25))
        p = tail(u, v, side)
        swing = 0.45 * smooth(600, 800, p[..., 1])
        rect = TAIL_RECTS[name]
        fig.skin(units(p), u, v, rect, {"hips": 1 - swing, f"thigh.{name}": swing}, units(np.stack([0 * v, p[..., 1], 0 * v + AXIS], axis=-1)))
        p = tail(*texels(rect), side)
        inner = np.where(p[..., 1] > 676, 6 + 0.12 * (p[..., 1] - 676), 3)
        x = side * np.clip(np.abs(p[..., 0]), inner, along({515: 90, 700: 102, 815: 96}, p[..., 1]))
        row = np.minimum(p[..., 1], along({0: 700, 40: 740, 70: 720, 113: 690}, np.abs(x)))
        fig.paint(rect, back.paint(MIDDLE - x, row), CLOTH)

    u, v = np.meshgrid(np.linspace(0, 1, 41), np.linspace(0, 1, 7))
    fig.skin(units(collar(u, v)), u, v, COLLAR_RECT, {"chest": 1.0}, units([0.0, 330.0, AXIS]))
    p = collar(*texels(COLLAR_RECT))
    ahead = smooth(-0.1, 0.3, (AXIS - p[..., 2]) / 50)[..., None]
    x = np.sign(p[..., 0]) * np.clip(np.abs(p[..., 0]), 44, 70)
    fig.paint(COLLAR_RECT, front.paint(MIDDLE + x, np.clip(p[..., 1], 272, 330)) * ahead
              + back.paint(MIDDLE - np.clip(p[..., 0], -50, 50), np.clip(p[..., 1], 250, 268)) * (1 - ahead), CLOTH)


# --- Limbs ---


def limb_paint(p, middle, front, back):
    x, y = (middle[..., k] + (p[..., k] - middle[..., k]) * 0.75 for k in (0, 1))
    ahead = smooth(-0.25, 0.25, (middle[..., 2] - p[..., 2]) / np.maximum(np.linalg.norm(p - middle, axis=-1), 1e-6))[..., None]
    return front.paint(MIDDLE + x, y) * ahead + back.paint(MIDDLE - x, y) * (1 - ahead)


def longer(p):
    """A joint of the arm, on the longer arm."""
    return SHOULDER + (p - SHOULDER) * ARM


def add_limbs(fig, front, profile, back):
    for side, name in ((1, "L"), (-1, "R")):
        m = np.array([side, 1, 1])
        radii = {0: 6, 0.04: 20, 0.12: 29, 0.25: 28, 0.5: 25, 0.74: 23, 0.83: 23, 0.845: 28, 0.96: 29, 0.975: 24, 1: 15}

        def line(grown):
            wrist, elbow = grown(WRIST), grown(ELBOW)
            return tube(np.array([SHOULDER + [-34, -2, 0], SHOULDER, elbow, wrist, wrist + (elbow - wrist) * 0.06]) * m, radii)
        u, v = np.meshgrid(np.linspace(0, 1, 21), np.unique(np.concatenate([np.linspace(0, 1, 33), [0.83, 0.845, 0.96, 0.975]])))
        p, middle = line(longer)(u, v)
        rect = man.SLEEVE_RECTS[name]
        elbow = longer(ELBOW)[1]
        bent = smooth(elbow - 24, elbow + 24, middle[..., 1])
        chest = 1 - smooth(0.03, 0.2, v)
        fig.skin(units(p), u, v, rect, {"chest": chest, f"upperarm.{name}": (1 - chest) * (1 - bent), f"forearm.{name}": bent}, units(middle))
        fig.paint(rect, limb_paint(*line(lambda q: q)(*texels(rect)), front, back), CLOTH)

        at = tube(np.array([THIGH + [0, -10, 0], KNEE, ANKLE + [0, 12, 0]]) * m,
                  {0: 44, 0.15: 43, 0.28: 38, 0.4: 31, 0.55: 28, 0.8: 25, 0.93: 28, 1: 26})
        u, v = np.meshgrid(np.linspace(0, 1, 21), np.linspace(0, 1, 31))
        p, middle = at(u, v)
        rect = man.LEG_RECTS[name]
        bent = smooth(KNEE[1] - 28, KNEE[1] + 28, p[..., 1])
        fig.skin(units(p), u, v, rect, {f"thigh.{name}": 1 - bent, f"shin.{name}": bent}, units(middle))
        p, middle = at(*texels(rect))
        # The tails hang over the back of the thigh: the front's trousers go round.
        seen = limb_paint(p, middle, front, back)
        round_it = front.paint(MIDDLE + middle[..., 0] + (p[..., 0] - middle[..., 0]) * 0.7, np.maximum(p[..., 1], 640))
        fig.paint(rect, np.where((p[..., 1] < 812)[..., None], round_it, seen), CLOTH)

        man.add_shoe(fig, side, name, units(ANKLE), units([0.0, SOLE, 0.0])[1], 1.75)
        add_hand(fig, side, name)
    u, v = texels(man.SHOE_RECT)
    fig.paint(man.SHOE_RECT, profile.paint(362 + 126 * u, 1090 - (1 - v) * along({0: 14, 0.1: 24, 0.25: 34, 0.4: 46, 0.5: 54, 1: 58}, u)), CLOTH)
    u, v = texels(HAND_RECT)
    fig.paint(HAND_RECT, profile.paint(447 + 30 * u, 632 + 52 * v) * (1 - 0.3 * smooth(0.75, 1.0, v))[..., None], SKIN)


def add_hand(fig, side, name):
    """A thin hand with fingers too long, spread, each bent at two joints."""
    m = np.array([side, 1, 1])
    elbow, wrist = units(longer(ELBOW)), units(longer(WRIST))
    ahead = (wrist - elbow) / np.linalg.norm(wrist - elbow)
    thumb = np.array([0, 0, -1.0])
    palm = np.cross(ahead, thumb)
    palm *= -np.sign(palm[0])

    def bone(points, radii, flat, rows=11, sides=11):
        points = np.array([wrist + ahead * q[0] + thumb * q[1] + palm * q[2] for q in points])
        t = np.linspace(0, 1, rows)
        path = np.stack([np.interp(t, np.linspace(0, 1, len(points)), points[:, k]) for k in range(3)], axis=-1)
        r = np.interp(t, np.linspace(0, 1, len(radii)), radii) * np.sqrt(np.clip(1 - np.clip((t - 0.9) / 0.11, 0, 1) ** 2, 0.02, 1))
        a = np.linspace(0, 2 * np.pi, sides)
        ring = np.cos(a)[None, :, None] * thumb + flat * np.sin(a)[None, :, None] * palm
        u, v = np.meshgrid(0.5 + 0.45 * np.cos(a), t)
        fig.skin((path[:, None] + r[:, None, None] * ring) * m, u, v, HAND_RECT, {f"hand.{name}": 1.0}, path[:, None] * m)

    bone([(-40, 0, 0), (20, 0, 0), (75, 0, 2), (140, 0, 5)], [36, 34, 50, 50], 0.45)
    for k, reach in enumerate((165, 190, 178, 140)):
        across, spread = 40 - 26 * k, 17 - 12 * k
        bone([(118, across, 3), (130 + reach * 0.42, across + spread * 0.5, -4), (128 + reach * 0.74, across + spread, 8),
              (124 + reach, across + spread * 1.2, 34)], [15, 13, 12.5, 8], 1.0, 13, 9)
    bone([(14, 28, 3), (70, 74, 12), (128, 98, 20), (170, 100, 34)], [20, 15, 13, 8], 1.0, 13, 9)


def joints():
    j = {"hips": [0, HIP, AXIS], "spine": [0, 530, AXIS], "chest": [0, 420, AXIS], "neck": [0, 275, 444], "pivot": [0, 238 - LIFT, 434],
         "shoulder": SHOULDER, "elbow": longer(ELBOW), "wrist": longer(WRIST), "thigh": THIGH, "knee": KNEE, "ankle": ANKLE}
    return {k: units(p) for k, p in j.items()} | {"sole": units([0.0, SOLE, 0.0])[1]}


def main():
    c.reset_scene()
    # Asked for in their own pixels.
    front, profile, back = (Picture(f"apresentador_{v}.jpg") for v in ("frente", "perfil", "costas"))
    for view in (front, profile, back):
        view.k = 1.0
    fig = Figure()
    add_head(fig, front, profile, back)
    add_hat(fig, front, profile, back)
    add_coat(fig, front, profile, back)
    add_limbs(fig, front, profile, back)
    return man.export_figure(fig, "ringmaster", joints(), raised([0.0, 60.0, 0.0])[1], seated=False)


if __name__ == "__main__":
    main()
