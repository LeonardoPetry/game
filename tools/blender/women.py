# The bride and the mother, seated on the cabin's bench (card #135), made the way
# the lamplighter is (tools/blender/lamplighter.py, which explains it and lends
# the skins, the skeleton and the export): the shape from the outlines of three
# pictures of each at the same height, their paint laid over it. Here is what a
# long dress and pinned hair ask for, and what each one brings from her portrait
# at the door: the veil, the flowers and the bouquet; the shawl and the doll.
#
# The portrait rules where the pictures disagree with it, or the bench would show
# a false sign of an impostor:
#   - the bride's flowers are on her right; the profile's and the back's pictures
#     have them on her left, so they are painted out and made as a piece;
#   - the doll lies on the mother's right and lacks its right eye: it is painted
#     from the portrait itself.
#
# Left out on purpose: the veil over the bride's face (the game's material for the
# riders is opaque, and a face nobody can read says nothing: here it is thrown
# back), the loose strands of hair, and the ears as pieces, under the hair.
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/women.py [-- <output folder>]
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402
import lamplighter as man  # noqa: E402
from art_pipeline import retexture  # noqa: E402
from lamplighter import HEAD_RECT, HEAD_SIZE, HIPS, LEG, MIDDLE, SCALE, SOLE, Figure, Picture, bump, smooth, texels, tube  # noqa: E402

PORTRAITS = os.path.join(c.ROOT, "arte", "retratos", "originais")
# Where each part is in the texture: x, y, width, height, in texels, y down. The
# head's, the neck's, the sleeves' and the legs' are the lamplighter's.
TORSO_RECT = (512, 0, 512, 288)
SKIRT_RECT = (512, 288, 512, 352)
DRAPE_RECT = (512, 640, 512, 256)
BUN_RECT = (0, 896, 192, 128)
DOLL_HEAD_RECT = (512, 896, 192, 128)
BUNDLE_RECT = (704, 896, 192, 128)
STEM_RECT = (896, 896, 128, 128)
# One flower each, side by side.
FLOWER, FLOWERS_AT, FLOWERS_IN_ROW = 48, (192, 912), 6

# The closed lid beside the skin round the eye.
LID_LIGHT = 1.12

# Heights and depths in units of the pictures (see lamplighter.py). Each table is
# height: value, unless said.
BRIDE = {
    "name": "bride", "pictures": "noiva", "portrait": "noiva.jpg",
    "skin": 0.58, "cloth": 0.66,
    "top": 150, "chin": 465,
    "face": {150: 850, 153: 812, 160: 780, 172: 752, 190: 725, 212: 703, 235: 697, 260: 696, 290: 694, 312: 702, 326: 704,
             345: 706, 370: 709, 395: 704, 408: 704, 420: 708, 432: 717, 445: 719, 455: 725, 465: 740},
    "nape": {150: 850, 153: 878, 162: 903, 180: 928, 205: 943, 240: 950, 290: 950, 340: 942, 380: 926, 420: 905, 465: 885},
    "width": {150: 0, 153: 22, 160: 40, 180: 62, 200: 72, 240: 80, 300: 80, 340: 80, 380: 76, 400: 72, 420: 65, 440: 55, 465: 36},
    "hair": {150: 0, 160: 16, 180: 22, 200: 31, 240: 36, 300: 46, 330: 44, 360: 32, 380: 24, 410: 15, 440: 5, 465: 0},
    "hairline": {150: 700, 225: 706, 240: 722, 262: 748, 280: 763, 300: 778, 340: 797, 400: 812, 465: 818},
    "jaw": {0: 465, 25: 463, 50: 455, 80: 442, 110: 424, 140: 412, 180: 408},
    "bun": ((0, 326, 940), (80, 84, 58)),
    # Where the lamplighter's features (brow, eye, foot of the nose, mouth, chin) are on her.
    "marks": (299, 331, 392, 420, 465), "relief": 0.75,
    "nose": {322: 0, 340: 9, 355: 19, 370: 28, 378: 25, 386: 13, 394: 0},
    "eyes": 42,
    "neck": ((432, 52, 836), (505, 74, 850)), "strip": 474,
    "torso_width": {478: 62, 497: 74, 515: 104, 540: 146, 565: 166, 610: 172, 700: 170, 750: 163, 800: 143, 860: 134, 910: 138, 960: 165},
    "torso_face": {478: 784, 530: 782, 560: 764, 600: 735, 650: 704, 690: 682, 720: 677, 755: 681, 800: 697, 860: 706, 960: 704},
    "torso_back": {478: 908, 510: 930, 550: 958, 600: 978, 650: 986, 720: 983, 800: 966, 900: 962, 960: 966},
    "skirt_width": {880: 136, 940: 172, 1000: 205, 1100: 236, 1200: 250, 1400: 262, 1650: 285, 1870: 305},
    "skirt_seen": {880: 130, 940: 165, 1000: 200, 1050: 222, 1100: 238, 1200: 262, 1300: 283, 1400: 300, 1600: 333, 1770: 358, 1870: 362},
    "skirt_face": {880: 706, 940: 702, 1000: 704, 1100: 716, 1300: 728, 1600: 730, 1870: 700},
    "skirt_back": {880: 962, 1000: 985, 1100: 990, 1300: 975, 1870: 985},
    "hem": 1866.0,
    "shoulder": (184, 590, 890), "elbow": (246, 868, 892), "wrist": (330, 1112, 890),
    "sleeve": {0: 4, 0.03: 26, 0.1: 42, 0.2: 50, 0.42: 46, 0.55: 45, 0.8: 38, 0.86: 47, 0.945: 44, 1: 26},
    "sleeve_from": 665, "hand_size": 0.98, "hand_seen": (775, 1150, 72, 90),
    "shoe": (686, 262, 2094),
}
MOTHER = {
    "name": "mother", "pictures": "mae", "portrait": "mae.jpg",
    "skin": 0.6, "cloth": 0.68,
    "top": 132, "chin": 446,
    "face": {132: 850, 135: 812, 142: 780, 156: 745, 175: 716, 195: 706, 215: 706, 235: 702, 255: 699, 275: 694, 288: 700, 302: 705,
             320: 707, 350: 709, 375: 707, 388: 706, 398: 712, 408: 714, 418: 720, 432: 720, 446: 736},
    "nape": {132: 850, 135: 880, 145: 905, 165: 926, 190: 940, 220: 946, 280: 945, 330: 938, 370: 918, 410: 900, 446: 890},
    "width": {132: 0, 135: 22, 142: 40, 160: 60, 180: 70, 220: 78, 290: 78, 330: 76, 370: 70, 390: 65, 405: 60, 425: 50, 446: 33},
    "hair": {132: 0, 142: 16, 160: 22, 180: 25, 210: 30, 240: 39, 280: 47, 305: 42, 330: 32, 360: 28, 385: 18, 410: 5, 446: 0},
    "hairline": {132: 705, 200: 712, 212: 728, 240: 750, 270: 768, 300: 785, 340: 812, 380: 826, 446: 826},
    "jaw": {0: 446, 25: 444, 50: 436, 80: 424, 110: 408, 140: 398, 180: 394},
    "bun": ((0, 284, 948), (64, 68, 52)),
    "marks": (280, 305, 367, 397, 446), "relief": 0.95,
    "nose": {300: 0, 318: 10, 335: 20, 350: 28, 358: 26, 364: 14, 370: 0},
    "eyes": 42,
    "neck": ((415, 54, 846), (495, 70, 852)), "strip": 458,
    "torso_width": {465: 60, 490: 100, 520: 160, 560: 178, 620: 180, 700: 176, 780: 160, 860: 146, 910: 142, 960: 160},
    "torso_face": {465: 788, 520: 780, 560: 758, 600: 733, 650: 704, 700: 684, 730: 680, 790: 690, 860: 694, 910: 700, 960: 700},
    "torso_back": {465: 920, 520: 956, 560: 972, 650: 985, 720: 982, 800: 968, 900: 962, 960: 966},
    "skirt_width": {880: 142, 940: 166, 1000: 200, 1100: 232, 1200: 250, 1400: 265, 1650: 285, 1890: 305},
    "skirt_seen": {880: 120, 950: 125, 1100: 170, 1180: 235, 1200: 255, 1300: 278, 1400: 293, 1600: 320, 1800: 345, 1890: 350},
    "skirt_face": {880: 702, 940: 700, 1000: 704, 1100: 716, 1300: 728, 1600: 730, 1890: 700},
    "skirt_back": {880: 962, 1000: 985, 1100: 990, 1300: 975, 1890: 985},
    "hem": 1886.0,
    "shoulder": (186, 585, 890), "elbow": (300, 868, 900), "wrist": (404, 1100, 890),
    "sleeve": {0: 4, 0.03: 20, 0.1: 34, 0.2: 40, 0.42: 48, 0.55: 51, 0.78: 48, 0.83: 45, 0.945: 45, 1: 28},
    "sleeve_from": 845, "hand_size": 1.02, "hand_seen": (822, 1140, 76, 100),
    "shoe": (712, 264, 2132),
}


def along(table, at):
    return man.along(table, at)


def crown(table, at, top):
    """As a round top goes: over the square root of the height from it."""
    keys = {math.sqrt(k - top): v for k, v in table.items()}
    return man.along(keys, np.sqrt(np.maximum(np.asarray(at, dtype=float) - top, 0)))


def ellipse(angle, wide, face, back, n):
    """x and depth on a rounded section, the angle from the front to her left."""
    s, k = np.sin(angle), np.cos(angle)
    x = wide * np.sign(s) * np.abs(s) ** (2 / n)
    return x, (face + back) / 2 - (back - face) / 2 * np.sign(k) * np.abs(k) ** (2 / n)


def base_of(w):
    """What the head shrinks towards: the top of the neck."""
    return np.array([0.0, w["chin"] - 12.0, 842.0])


def smaller(w, p):
    return base_of(w) + (p - base_of(w)) * HEAD_SIZE


# --- Pictures ---


def copied(rgb, k, to, source, turned=False):
    """Paints an ellipse of the picture (x, y and half sizes, in units) with
    another place of it, soft at the edge. turned: mirrored left to right."""
    (x, y, rx, ry), (sx, sy) = to, source
    h, w = rgb.shape[:2]
    row, col = np.mgrid[0:h, 0:w]
    dx, dy = col / k - x, row / k - y
    share = smooth(1.0, 0.85, np.hypot(dx / rx, dy / ry))[..., None]
    from_col = np.clip((sx + (-dx if turned else dx)) * k, 0, w - 1).astype(int)
    from_row = np.clip((sy + dy) * k, 0, h - 1).astype(int)
    return rgb * (1 - share) + rgb[from_row, from_col] * share


def without_flowers(view):
    """The bride's picture with the flowers painted out: with the hair of the other
    side, or in the profile, where there is no other side, with hair near them."""
    def mend(rgb):
        k = rgb.shape[1] / man.PICTURE_WIDTH
        if view == "perfil":
            for to, source in (((820, 208, 42, 34), (820, 172)), ((872, 246, 48, 50), (790, 250)), ((925, 282, 40, 46), (955, 372))):
                rgb = copied(rgb, k, to, source)
            return rgb
        # Leaves reach out past the hair: that whole side is the other's, turned over.
        h, w = rgb.shape[:2]
        mirror = np.clip((2 * MIDDLE * k - np.arange(w)).astype(int), 0, w - 1)
        row, col = np.mgrid[0:h, 0:w]
        share = smooth(312, 296, row / k) * smooth(796, 780, col / k)
        return rgb * (1 - share[..., None]) + rgb[:, mirror] * share[..., None]
    return mend


def portrait(w):
    image = bpy.data.images.load(os.path.join(PORTRAITS, w["portrait"]))
    rgb = c.pixels(image)[::-1].astype(np.float64)
    return retexture._box_sum(rgb, 1) / retexture._box_sum(np.ones(rgb.shape[:2]), 1)[..., None]


def seen_at(rgb, x, y):
    return rgb[np.clip(y, 0, rgb.shape[0] - 1).astype(int), np.clip(x, 0, rgb.shape[1] - 1).astype(int)]


# --- Head ---


def face_height(w, y):
    """The height in the lamplighter's face of the same feature."""
    return np.interp(y, (w["top"], *w["marks"]), (186, 319, 343, 412, 437, 496))


def head(w, u, v):
    """As lamplighter.skin(): u round it from the nape (0.5 at the nose), v down it."""
    t = np.abs(2 * u - 1)
    side = np.where(u < 0.5, -1.0, 1.0)
    angle = np.pi * t ** 1.25
    low = along(w["jaw"], np.degrees(angle))
    y = w["top"] + (low - w["top"]) * (0.45 * v + 0.55 * v ** 2)
    x, depth = ellipse(angle * side, crown(w["width"], y, w["top"]), crown(w["face"], y, w["top"]), crown(w["nape"], y, w["top"]), 2.15)
    chin = w["chin"]
    x = x * (1 - 0.3 * smooth(chin - 110, chin - 60, y) * smooth(1.7, 2.6, angle))
    lift = along(w["hair"], y) * smooth(-10, 26, depth - along(w["hairline"], y)) * np.sin(angle) ** 0.7
    lift = lift * (1 + 0.05 * np.sin(y * 0.13 + depth * 0.05))
    facing = np.clip(np.cos(angle) * 2.5, 0, 1)
    # The nose is hers; the rest of the relief is the lamplighter's, gentler.
    his = face_height(w, y)
    a = np.abs(x)
    relief = man.features(x, his) - man.along(man.NOSE, his) * np.exp(-(a / man.along(man.NOSE_WIDTH, his)) ** 2.4)
    nose = along(w["nose"], y) * np.exp(-(a / (8.5 + 5 * smooth(w["marks"][1], w["marks"][2], y))) ** 2.4)
    return np.stack([x + side * lift, y, depth - (w["relief"] * relief + nose) * facing], axis=-1)


def outward_normals(p, middle):
    n = np.cross(np.gradient(p, axis=1), np.gradient(p, axis=0))
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)
    return n * (-1.0 if np.sum(n * (p - middle)) < 0 else 1.0)


def hair_and_face(w, p, n, views):
    front, profile, back = views
    x, y, depth = p[..., 0], p[..., 1], p[..., 2]
    ahead, up = -n[..., 2], -n[..., 1]
    eyes = bump(np.abs(x), y, (w["eyes"] - 2, w["marks"][1]), (36, 26), 4)
    w_front = smooth(0.42, 0.62, ahead + 0.4 * eyes)
    w_back = smooth(0.55, 0.8, -ahead)
    w_side = np.maximum(1 - w_front - w_back, 0)
    top = smooth(0.25, 0.75, up) * smooth(740, 790, depth)
    side = profile.paint(depth, y + top * np.maximum(90 - np.abs(x), 0) * 0.5 + 6)
    return (w_front[..., None] * front.paint(MIDDLE + x, np.maximum(y, w["top"] + 14))
            + w_back[..., None] * back.paint(MIDDLE - x, np.clip(y, w["top"] + 14, w["chin"] - 75)) + w_side[..., None] * side)


def add_head(fig, w, views):
    front, profile, back = views
    u, v = np.meshgrid(np.linspace(0, 1, man.COLUMNS + 1), np.linspace(0, 1, man.RINGS + 1))
    grid = head(w, u, v)
    under = []
    for k in (0.93, 0.75, 0.45):
        ring = grid[-1].copy()
        ring[:, 0] *= k
        ring[:, 2] = 832 + (ring[:, 2] - 832) * k
        ring[:, 1] += (1 - k) * 8
        under.append(ring)
    grid = np.concatenate([grid, np.stack(under)])
    middle = np.array([0.0, (w["top"] + w["chin"]) / 2, 830.0])
    fig.skin(smaller(w, grid), np.concatenate([u, u[:3]]), np.concatenate([v, np.ones((3, u.shape[1]))]), HEAD_RECT,
             {"head": 1.0}, smaller(w, middle))
    p = head(w, *texels(HEAD_RECT))
    face = hair_and_face(w, p, outward_normals(p, middle), views)
    fig.paint(HEAD_RECT, face, w["skin"])
    # The lid drawn down across the eye, the lashes at its foot.
    x, y = p[..., 0], p[..., 1]
    eye = w["marks"][1]
    t = (np.abs(x) - w["eyes"]) / 25
    top, foot = eye - 11 + 12 * t ** 2, eye + 10 - 6 * t ** 2
    share = smooth(1.0, 0.9, np.abs(t)) * smooth(-1.5, 0.5, y - top) * smooth(1.5, 0.0, y - foot) * (p[..., 2] < 800)
    down = np.clip((y - top) / np.maximum(foot - top, 1), 0, 1)
    lash = smooth(0.74, 0.88, down)[..., None]
    # The brow's grain in the tone of the skin round the eye, a little lighter: as
    # dark as that skin the blink could not be told, and as light as the brow the
    # eyes went blank and pale, like an impostor's sign (review of #135).
    around = (np.abs(np.hypot(t, (y - eye) / 17) - 1.05) < 0.15) & (p[..., 2] < 800)
    brow = front.paint(MIDDLE + x * 0.6, w["marks"][0] - 26 + 4 * down)
    lid = brow / brow[share > 0.5].mean(axis=0) * face[around].mean(axis=0) * LID_LIGHT
    lid = lid * (0.94 + 0.12 * down[..., None]) * (1 - 0.7 * lash)
    fig.shut = (face + (lid - face) * share[..., None]) * w["skin"]

    # The bun, over the nape.
    (bx, by, bz), (rx, ry, rz) = w["bun"]

    def bun(u, v):
        a, b = 2 * np.pi * u, np.pi * v
        lumps = 1 + 0.045 * np.sin(5 * a + 4 * b)
        return np.stack([bx + rx * np.sin(b) * np.cos(a) * lumps, by + ry * np.sin(b) * np.sin(a) * lumps, bz - rz * np.cos(b)], axis=-1)
    u, v = np.meshgrid(np.linspace(0, 1, 25), np.linspace(0.12, 1, 11))
    fig.skin(smaller(w, bun(u, v)), u, (v - 0.12) / 0.88, BUN_RECT, {"head": 1.0}, smaller(w, np.array([bx, by, bz])))
    tu, tv = texels(BUN_RECT)
    p = bun(tu, 0.12 + 0.88 * tv)
    behind = smooth(0.25, 0.6, (p[..., 2] - bz) / rz)[..., None]
    fig.paint(BUN_RECT, back.paint(MIDDLE - p[..., 0] * 0.93, by + (p[..., 1] - by) * 0.93) * behind
              + profile.paint(np.clip(p[..., 2], 900, 985), by + (p[..., 1] - by) * 0.85) * (1 - behind), w["skin"])

    # The neck, with the dress's collar round its foot.
    (y0, r0, z0), (y1, r1, z1) = w["neck"]

    def neck(u, v):
        a = 2 * np.pi * u
        r = r0 + (r1 - r0) * v ** 2
        return np.stack([r * np.sin(a), y0 + (y1 - y0) * v, z0 + (z1 - z0) * v - r * np.cos(a)], axis=-1)
    u, v = np.meshgrid(np.linspace(0, 1, 25), np.linspace(-0.4, 1, 9))
    fig.skin(neck(u, np.maximum(v, 0)) + np.stack([0 * v, np.minimum(v, 0) * 90, 0 * v], axis=-1), u, np.clip(v, 0, 1), man.NECK_RECT,
             {"neck": 1 - 0.7 * smooth(0.2, 1, v), "chest": 0.7 * smooth(0.2, 1, v) + 1e-6}, np.array([0.0, (y0 + y1) / 2, 845.0]))
    p = neck(*texels(man.NECK_RECT))
    x, y = p[..., 0], p[..., 1]
    ahead = smooth(-0.1, 0.3, (845 - p[..., 2]) / 60)[..., None]
    # Under the jaw the pictures have the chin: the skin just below it instead.
    seen = front.paint(MIDDLE + x * 0.84, np.maximum(y, w["strip"]))
    behind = back.paint(MIDDLE - x * 0.8, np.maximum(y, w["chin"] - 20))
    fig.paint(man.NECK_RECT, seen * ahead + behind * (1 - ahead), w["skin"])


# --- Dress ---


def torso(w, u, v):
    y0, y1 = min(w["torso_width"]), max(w["torso_width"])
    y = y0 + (y1 - y0) * v
    x, depth = ellipse(2 * np.pi * u - np.pi, along(w["torso_width"], y), along(w["torso_face"], y), along(w["torso_back"], y), 2.3)
    return np.stack([x, y, depth], axis=-1)


def longer(y):
    """The legs are longer than the pictures' (lamplighter.LEG), and the skirt with them."""
    return np.where(y > HIPS[1], HIPS[1] + (y - HIPS[1]) * LEG, y)


def skirt(w, u, v):
    """Closed all round, in the pictures' heights: u from the back round her right."""
    y = 880 + (w["hem"] - 880) * v
    angle = 2 * np.pi * u - np.pi
    x, depth = ellipse(angle, along(w["skirt_width"], y), along(w["skirt_face"], y), along(w["skirt_back"], y), 2.3)
    fold = (3 + 7 * v) * smooth(0, 0.12, v) * np.sin(angle * 17)
    # A torn hem.
    y = y + 14 * smooth(0.9, 1, v) * np.sin(angle * 11 + 1.3)
    return np.stack([x + fold * np.sin(angle), y, depth - fold * np.cos(angle)], axis=-1)


def add_dress(fig, w, views):
    front, profile, back = views
    u, v = np.meshgrid(np.linspace(0, 1, 49), np.linspace(0, 1, 31))
    p = torso(w, u, v)
    y = p[..., 1]
    chest = 1 - smooth(740, 860, y)
    fig.skin(p, u, v, TORSO_RECT, {"chest": chest, "spine": 1 - chest + 1e-6}, np.stack([0 * y, y, 0 * y + 845], axis=-1))
    p = torso(w, *texels(TORSO_RECT))
    edge = along(w["torso_width"], p[..., 1]) - 12
    x = np.clip(p[..., 0], -edge, edge)
    ahead = smooth(-0.15, 0.15, (845 - p[..., 2]) / 140)[..., None]
    fig.paint(TORSO_RECT, front.paint(MIDDLE + x, p[..., 1]) * ahead + back.paint(MIDDLE - x, p[..., 1]) * (1 - ahead), w["cloth"])

    u, v = np.meshgrid(np.linspace(0, 1, 103), np.linspace(0, 1, 33))
    p = skirt(w, u, v)
    p[..., 1] = longer(p[..., 1])
    x, y = p[..., 0], p[..., 1]
    left = smooth(-90, 90, x)
    waist = 1 - smooth(900, 1040, y)
    leg = smooth(1070, 1270, y)
    shin = smooth(man.KNEE[1] - 130, man.KNEE[1] + 60, y)
    weights = {"spine": waist, "hips": (1 - waist) * (1 - leg) + 1e-6}
    for name, half in (("L", left), ("R", 1 - left)):
        weights[f"thigh.{name}"] = half * leg * (1 - shin)
        weights[f"shin.{name}"] = half * leg * shin
    fig.skin(p, u, v, SKIRT_RECT, weights, np.stack([0 * v, y, 0 * v + 850], axis=-1))
    tu, tv = texels(SKIRT_RECT)
    p = skirt(w, tu, tv)
    y = 880 + (w["hem"] - 880) * tv
    angle = 2 * np.pi * tu - np.pi
    share = p[..., 0] / along(w["skirt_width"], y)
    seen = np.clip(share, -0.94, 0.94) * along(w["skirt_seen"], y)
    row = np.minimum(y, w["hem"] - 14)
    w_front, w_back = smooth(0.25, 0.55, np.cos(angle)), smooth(0.25, 0.55, -np.cos(angle))
    # Her arm and hand hang over the profile's skirt down to here.
    clear = 1375
    flank = profile.paint(850 + np.clip((p[..., 2] - 850) * 1.5, -200, 200), np.where(row < clear, clear + (clear - row) * 0.6, row))
    # The mother's shawl hangs over the top of her skirt, in front and behind.
    high = 1190 if w is MOTHER else 940
    row = np.where(row < high, high + (high - row) * 0.6, row) if w is MOTHER else row
    fig.paint(SKIRT_RECT, front.paint(MIDDLE + seen, row) * w_front[..., None] + back.paint(MIDDLE - seen, row) * w_back[..., None]
              + flank * (1 - w_front - w_back)[..., None], w["cloth"])


def add_limbs(fig, w, views):
    front, profile, back = views
    shoulder, elbow, wrist = (np.array(w[k], dtype=float) for k in ("shoulder", "elbow", "wrist"))
    for side, name in ((1, "L"), (-1, "R")):
        m = np.array([side, 1, 1])
        line = [shoulder + [-70, -14, 0], shoulder, elbow, elbow + (wrist - elbow) * 0.95, elbow + (wrist - elbow) * 0.86]
        at = tube(np.array(line) * m, w["sleeve"])
        u, v = np.meshgrid(np.linspace(0, 1, 21), np.unique(np.concatenate([np.linspace(0, 1, 27), [0.03, 0.83, 0.86, 0.945]])))
        p, middle = at(u, v)
        rect = man.SLEEVE_RECTS[name]
        bent = smooth(0.44, 0.6, v)
        chest = 1 - smooth(0.02, 0.3, v)
        fig.skin(p, u, v, rect, {"chest": chest, f"upperarm.{name}": (1 - chest) * (1 - bent), f"forearm.{name}": bent}, middle)
        p, middle = at(*texels(rect))
        # Above this the pictures have the mother's shawl, and a tear at the bride's shoulder.
        fig.paint(rect, man.paint_limb(p, middle, front, back, w["sleeve_from"]), w["cloth"])

        at = tube(np.array([man.THIGH + [0, -40, 0], man.KNEE, man.ANKLE + [0, 6, 0]]) * m, {0: 88, 0.3: 84, 0.5: 66, 0.75: 48, 1: 38})
        u, v = np.meshgrid(np.linspace(0, 1, 17), np.linspace(0, 1, 23))
        p, middle = at(u, v)
        rect = man.LEG_RECTS[name]
        bent = smooth(man.KNEE[1] - 70, man.KNEE[1] + 70, p[..., 1])
        fig.skin(p, u, v, rect, {f"thigh.{name}": 1 - bent, f"shin.{name}": bent}, middle)
        # The legs are seen only below the hem: the boot's leather, all the way up.
        p, middle = at(*texels(rect))
        toe, length, sole = w["shoe"]
        fig.paint(rect, profile.paint(toe + length * 0.76 + (p[..., 2] - middle[..., 2]) * 0.7, sole - 160 + np.abs(p[..., 1] % 80 - 40)), 0.9)
        man.add_shoe(fig, side, name)
        man.add_glove(fig, side, name, elbow, wrist, w["hand_size"])
    toe, length, sole = w["shoe"]
    u, v = texels(man.SHOE_RECT)
    height = along({0: 26, 0.1: 50, 0.25: 72, 0.4: 92, 0.5: 100, 1: 100}, u)
    fig.paint(man.SHOE_RECT, profile.paint(toe + length * u, sole - (1 - v) * height), 0.9)
    x, y, wide, high = w["hand_seen"]
    u, v = texels(man.GLOVE_RECT)
    fig.paint(man.GLOVE_RECT, profile.paint(x + wide * u, y + high * v), w["skin"])


# --- What each one brings ---


def seated(x, y, z):
    """A point of the seated figure in metres (her left on +x, up y, ahead z) in
    the units of the skins, for what is modelled as she holds it."""
    return np.array([x / SCALE, SOLE - y / SCALE, HIPS[2] - z / SCALE])


def flower(fig, slot, at, facing, radius, bone, rgb, x, y, r, k=1.0, exposure=0.6):
    """A round head of petals looking this way, painted from a picture's flower."""
    facing = np.asarray(facing, dtype=float) / np.linalg.norm(facing)
    across = np.cross(facing, [0.0, 1.0, 0.0])
    across /= np.linalg.norm(across)
    down = np.cross(across, facing)
    down *= np.sign(down[1])
    # The picture's left is her right.
    across *= np.sign(across[0]) if abs(across[0]) > 0.05 else 1.0
    a, q = np.meshgrid(np.linspace(0, 2 * np.pi, 21), np.linspace(0, 1, 7))
    reach = q * (1 + 0.1 * np.cos(5 * a) * q)
    rise = 0.32 * (1 - q ** 2) + 0.07 * np.sin(3 * a + 9 * q) * q - 0.12 * q ** 6
    p = np.asarray(at) + radius * (reach[..., None] * (np.cos(a)[..., None] * across + np.sin(a)[..., None] * down) + rise[..., None] * facing)
    col, row = slot % FLOWERS_IN_ROW, slot // FLOWERS_IN_ROW
    rect = (FLOWERS_AT[0] + col * FLOWER, FLOWERS_AT[1] + row * FLOWER, FLOWER, FLOWER)
    fig.skin(p, 0.5 + 0.48 * q * np.cos(a), 0.5 + 0.48 * q * np.sin(a), rect, {bone: 1.0}, np.asarray(at) - facing * radius * 3)
    s, t = (np.array(texels(rect)) - 0.5) / 0.48
    d = np.maximum(np.hypot(s, t), 1e-6)
    inside = np.minimum(d, 0.88) / d
    fig.paint(rect, seen_at(rgb, (x + s * inside * r) * k, (y + t * inside * r) * k), exposure)


def add_veil(fig, w):
    """Thrown back: from the crown over the hair and the shoulders to the elbows,
    open in front from the hairline down."""
    wide = {142: 0, 146: 40, 158: 74, 180: 98, 210: 122, 260: 140, 320: 148, 400: 150, 470: 164, 530: 214, 600: 248, 700: 268, 900: 285}
    face = {142: 885, 146: 862, 158: 842, 200: 800, 300: 730, 420: 700, 520: 740, 600: 745, 900: 730}
    rear = {142: 885, 146: 905, 158: 925, 190: 960, 240: 992, 300: 1012, 400: 1014, 480: 1008, 560: 1014, 700: 1040, 900: 1062}
    gap = {142: 0.55, 170: 0.75, 200: 0.95, 240: 1.12, 300: 1.22, 420: 1.2, 520: 0.98, 620: 0.85, 900: 0.95}

    def veil(u, v):
        y = 142 + 738 * v ** 1.25
        g = along(gap, y)
        angle = g + (2 * np.pi - 2 * g) * u
        x, depth = ellipse(angle, crown(wide, y, 142), crown(face, y, 142), crown(rear, y, 142), 2.1)
        fold = 9 * smooth(0.25, 0.75, v) * np.sin(angle * 15 + 2.5 * np.sin(3 * angle))
        y = y + smooth(0.85, 1, v) * (16 * np.sin(angle * 23) + 26 * np.sin(angle * 4 + 0.7))
        return np.stack([x + fold * np.sin(angle), y, depth - fold * np.cos(angle)], axis=-1), angle
    u, v = np.meshgrid(np.linspace(0, 1, 97), np.linspace(0, 1, 37))
    p, angle = veil(u, v)
    top = 1 - smooth(430, 580, p[..., 1])
    p = p + (smaller(w, p) - p) * top[..., None]
    fig.skin(p, u, v, DRAPE_RECT, {"head": top, "chest": 1 - top + 1e-6}, np.stack([0 * v, np.maximum(p[..., 1], 260), 0 * v + 850], axis=-1))
    # Its paint: old tulle, light on the folds, and a lace hem and edge.
    u, v = texels(DRAPE_RECT)
    p, angle = veil(u, v)
    crest = 0.5 + 0.5 * np.sin(angle * 15 + 2.5 * np.sin(3 * angle))
    streak = 0.5 + 0.5 * np.sin(angle * 61 + 4 * np.sin(angle * 7) + v * 3)
    light = 0.5 + 0.2 * crest * smooth(0.1, 0.5, v) + 0.14 * streak
    stain = 0.5 + 0.5 * np.sin(angle * 5 + 6 * v) * np.sin(v * 17 + angle * 3)
    light -= 0.12 * stain * smooth(0.4, 1, v)
    edge = np.minimum(np.minimum(u, 1 - u) * 14, (1 - v) * 7)
    lace = smooth(1.0, 0.8, edge)
    holes = smooth(0.1, 0.5, np.sin(u * 512 * 0.9) * np.sin(v * 256 * 0.9))
    light = light + lace * (0.3 - 0.42 * holes)
    dark, pale = np.array([62.0, 48.0, 38.0]), np.array([214.0, 194.0, 164.0])
    fig.paint(DRAPE_RECT, dark + (pale - dark) * np.clip(light, 0, 1)[..., None], 0.72)


def add_flowers(fig, w):
    """In the hair, on her right, over the veil's edge; and the bouquet, held."""
    rgb = c.pixels(bpy.data.images.load(os.path.join(man.SOURCES, "noiva_perfil.jpg")))[::-1].astype(np.float64)
    k = rgb.shape[1] / man.PICTURE_WIDTH
    # Place (her right is -x), way it looks, size; then where it is in the profile.
    for slot, (at, facing, radius, x, y, r) in enumerate((
            ((-76, 176, 776), (-0.55, -0.45, -0.7), 26, 824, 207, 22), ((-126, 214, 800), (-0.85, -0.15, -0.55), 38, 872, 246, 32),
            ((-146, 272, 822), (-0.95, 0.1, -0.4), 27, 917, 272, 21))):
        flower(fig, slot, smaller(w, np.array(at, dtype=float)), facing, radius * HEAD_SIZE, "head", rgb, x, y, r, k, 0.66)
    door = portrait(w)
    # Close to her: further out, the lantern of whoever stands before her went into it.
    middle = np.array([0.0, 0.70, 0.215])
    for slot, (dx, dy, dz, radius, x, y, r) in enumerate((
            (0.0, 0.135, 0.0, 0.040, 412, 722, 38), (0.004, 0.075, 0.035, 0.036, 424, 772, 30), (-0.044, 0.04, 0.03, 0.040, 376, 811, 36),
            (0.046, 0.04, 0.03, 0.040, 475, 812, 36), (-0.066, 0.09, 0.005, 0.038, 341, 766, 34), (0.062, 0.098, 0.005, 0.036, 481, 738, 30)), 3):
        at = seated(middle[0] + dx, middle[1] + dy, middle[2] + dz)
        flower(fig, slot, at, (dx * 7, -0.35, -1.0), radius / SCALE, "held", door, x, y, r, 1.0, 0.8)
    # The stems and leaves: a sheaf, narrow in her hands and open under the flowers.
    u, v = np.meshgrid(np.linspace(0, 1, 17), np.linspace(0, 1, 9))
    r = along({0: 0.03, 0.35: 0.028, 0.6: 0.016, 0.8: 0.014, 1: 0.022}, v) * (1 + 0.18 * np.cos(2 * np.pi * u * 8))
    a = 2 * np.pi * u
    height = 0.77 - 0.17 * v
    p = np.moveaxis(seated(r * np.sin(a), height, 0.205 + 0.03 * v + 0.7 * r * np.cos(a)), 0, -1)
    axis = np.moveaxis(seated(0 * r, height, 0.205 + 0.03 * v), 0, -1)
    fig.skin(p, u, v, STEM_RECT, {"held": 1.0}, axis)
    u, v = texels(STEM_RECT)
    light = (0.35 + 0.35 * np.sin(u * 60) * np.sin(u * 23 + 2 * v))[..., None]
    fig.paint(STEM_RECT, np.array([44.0, 33.0, 25.0]) + np.array([60.0, 48.0, 36.0]) * np.clip(light, 0, 1))


def add_shawl(fig, w, views):
    """Round the neck and over the arms, open in front, its two ends hanging there
    and its point behind."""
    front, profile, back = views
    wide = {425: 74, 450: 92, 480: 142, 520: 200, 580: 236, 650: 272, 760: 326, 900: 330, 1100: 330}
    face = {425: 800, 460: 792, 520: 772, 580: 742, 650: 696, 720: 668, 800: 672, 1100: 676}
    rear = {425: 922, 460: 952, 520: 992, 600: 1024, 700: 1040, 850: 1056, 1100: 1040}
    gap = {425: 0.5, 480: 0.45, 560: 0.42, 650: 0.36, 760: 0.34, 1100: 0.4}
    # How low it hangs, by the degrees from the front.
    hem = {0: 985, 28: 985, 45: 900, 62: 800, 90: 778, 120: 800, 150: 930, 180: 1040}

    def shawl(u, v):
        turn = 0.42 + (2 * np.pi - 0.84) * u
        low = along(hem, np.degrees(np.pi - np.abs(turn - np.pi)))
        # Frayed.
        low = low + 13 * np.sin(turn * 37) * smooth(0.85, 1, v)
        y = 425 + (low - 425) * v
        g = along(gap, y)
        angle = g + (2 * np.pi - 2 * g) * u
        x, depth = ellipse(angle, along(wide, y), along(face, y), along(rear, y), 2.2)
        fold = 7 * smooth(0.2, 0.7, v) * np.sin(angle * 13)
        return np.stack([x + fold * np.sin(angle), y, depth - fold * np.cos(angle)], axis=-1), angle
    u, v = np.meshgrid(np.linspace(0, 1, 97), np.linspace(0, 1, 29))
    p, _ = shawl(u, v)
    x, y = p[..., 0], p[..., 1]
    arm = smooth(150, 270, np.abs(x)) * smooth(500, 640, y)
    weights = {"chest": 1 - arm + 1e-6, "upperarm.L": arm * (x > 0), "upperarm.R": arm * (x < 0)}
    fig.skin(p, u, v, DRAPE_RECT, weights, np.stack([0 * v, y, 0 * v + 850], axis=-1))
    p, angle = shawl(*texels(DRAPE_RECT))
    x, y = p[..., 0], p[..., 1]
    w_front, w_back = smooth(0.1, 0.5, np.cos(angle)), smooth(0.1, 0.5, -np.cos(angle))
    # The opening shows the dress: never nearer the middle than the shawl's edge.
    edge = along({425: 112, 470: 112, 520: 112, 600: 122, 700: 128, 800: 136, 1100: 140}, y)
    seen = np.sign(x) * np.clip(np.abs(x), edge, np.maximum(along({425: 118, 480: 150, 520: 215, 600: 255, 700: 300, 760: 320, 800: 215, 1100: 200}, y), edge))
    fig.paint(DRAPE_RECT, front.paint(MIDDLE + seen, np.maximum(y, 478)) * w_front[..., None]
              + back.paint(MIDDLE - np.clip(x, -300, 300) * smooth(1250, 700, y), y) * w_back[..., None]
              + profile.paint(np.clip(p[..., 2], 830, 1010), np.minimum(y, 770)) * (1 - w_front - w_back)[..., None], w["cloth"] * 0.95)


# The doll in the portrait: the middle of its face, in the portrait's pixels; and
# its head's half width and height, in metres.
DOLL_FACE = (306.0, 408.0)
DOLL_WIDE, DOLL_HIGH = 0.043, 0.061
DOLL_AT = np.array([-0.075, 0.925, 0.215])
DOLL_LEAN = math.radians(-12)


def doll_place(q):
    """Points of the doll (its left +x, up y, ahead z, from the middle of its
    head) where she holds it."""
    k, s = math.cos(DOLL_LEAN), math.sin(DOLL_LEAN)
    q = np.stack([q[..., 0] * k - q[..., 1] * s, q[..., 0] * s + q[..., 1] * k, q[..., 2]], axis=-1) + DOLL_AT
    return np.moveaxis(seated(q[..., 0], q[..., 1], q[..., 2]), 0, -1)


def add_doll(fig, w):
    door = portrait(w)

    def skull(u, v):
        a, b = 2 * np.pi * u - np.pi, np.pi * v
        ring = np.sin(b) ** 0.9
        # An oval that narrows to the chin: as round as a ball, the face looked fat
        # (Matheus, 22/12).
        low = np.clip(-np.cos(b), 0, 1)
        wide = DOLL_WIDE * (1 - 0.3 * low ** 1.6)
        q = np.stack([wide * ring * np.sin(a), DOLL_HIGH * np.cos(b), 0.045 * (1 - 0.15 * low) * ring * np.cos(a)], axis=-1)
        # The face lies in the bonnet, its frill round it; and a button of a nose.
        far = np.hypot(q[..., 0] / (wide * 0.8), (q[..., 1] + 0.004) / (DOLL_HIGH * 0.84))
        ahead = np.clip(np.cos(a) * 3, 0, 1)
        q[..., 2] += ahead * (0.005 * np.exp(-((far - 1.0) / 0.12) ** 2) - 0.003 * smooth(1, 0.7, far)
                              + 0.006 * np.exp(-((q[..., 0] - 0.004) / 0.006) ** 2 - ((q[..., 1] + 0.016) / 0.007) ** 2))
        return q
    u, v = np.meshgrid(np.linspace(0, 1, 41), np.linspace(0, 1, 25))
    fig.skin(doll_place(skull(u, v)), u, v, DOLL_HEAD_RECT, {"held": 1.0}, doll_place(np.zeros((1, 1, 3))))
    q = skull(*texels(DOLL_HEAD_RECT))
    x, y = DOLL_FACE[0] + q[..., 0] / DOLL_WIDE * 82, DOLL_FACE[1] - q[..., 1] / DOLL_HIGH * 90
    # Behind, the bonnet's cloth: a clean stretch of its top, over and over.
    cloth = seen_at(door, 268 + np.abs((q[..., 0] * 1200) % 40 - 20), 322 + np.abs((q[..., 1] * 900) % 14 - 7))
    ahead = smooth(-0.012, 0.004, q[..., 2])[..., None]
    fig.paint(DOLL_HEAD_RECT, seen_at(door, x, y) * ahead + cloth * (1 - ahead), 0.66)

    def bundle(u, v):
        a = 2 * np.pi * u - np.pi
        r = along({0: 0.012, 0.05: 0.036, 0.2: 0.060, 0.45: 0.068, 0.75: 0.060, 0.93: 0.036, 1: 0.004}, v)
        r = r * (1 + 0.05 * np.sin(2 * a + 14 * v))
        return np.stack([r * np.sin(a) + 0.03 * v, -0.045 - 0.27 * v, 0.85 * r * np.cos(a) - 0.004], axis=-1)
    u, v = np.meshgrid(np.linspace(0, 1, 29), np.linspace(0, 1, 23))
    q = bundle(u, v)
    middle = np.stack([0.03 * v, q[..., 1], 0 * v], axis=-1)
    fig.skin(doll_place(q), u, v, BUNDLE_RECT, {"held": 1.0}, doll_place(middle))
    # From the portrait where her hands do not cover it: one stretch over, one under.
    u, v = texels(BUNDLE_RECT)
    turn = np.abs((u * 4) % 2 - 1)
    over = seen_at(door, 232 + 92 * turn, 520 + 330 * v)
    under = seen_at(door, 385 + 112 * turn, 700 + 160 * np.clip((v - 0.45) / 0.55, 0, 1))
    share = smooth(0.42, 0.52, v)[..., None]
    cloth = over * (1 - share) + under * share
    # The ribbon at its neck.
    q = bundle(u, v)
    bow = seen_at(door, 328 + (q[..., 0] - 0.004) * 1500, 505 + v * 420)
    knot = (smooth(0.034, 0.03, np.abs(q[..., 0] - 0.004)) * smooth(0.13, 0.11, v) * (q[..., 2] > 0))[..., None]
    fig.paint(BUNDLE_RECT, cloth * (1 - knot) + bow * knot, 0.6)


# --- How they sit ---

# Degrees each thigh turns out: under a skirt the knees keep together.
KNEES_APART = 2.0


def bride_arms(name, s, at, turns, head):
    """Both hands before her, over the lap, round the stems."""
    wrist = Vector((s * 0.066, 0.196, 0.652))
    out = Vector((s * 0.9, -0.35, -0.25))
    return wrist, out, (-s * 0.1, 0.3, 0.95), (Vector((-s * 0.85, 0.42, -0.05)), (-s * 0.05, 0.25, 0.95))


def mother_arms(name, s, at, turns, head):
    """Her left arm under the doll, her right hand over it, as at the door."""
    if name == "L":
        return Vector((-0.045, 0.262, 0.655)), Vector((-0.85, -0.3, -0.35)), (0.0, 0.5, 0.85), (Vector((0.95, 0.12, 0.05)), (0.0, 0.35, 0.93))
    return Vector((0.13, 0.262, 0.745)), Vector((0.8, -0.35, -0.45)), (0.0, 0.4, 0.9), (Vector((-0.85, 0.2, 0.35)), (0.25, 0.3, 0.9))


def joints(w):
    return man.JOINTS | {"neck": np.array([0.0, w["neck"][1][0] + 10.0, 854.0]), "pivot": np.array([0.0, w["chin"] - 50.0, 836.0]),
                         "chest": np.array([0.0, 800.0, 855.0]), "spine": np.array([0.0, 1010.0, 860.0]),
                         "shoulder": np.array(w["shoulder"], dtype=float), "elbow": np.array(w["elbow"], dtype=float),
                         "wrist": np.array(w["wrist"], dtype=float)}


def build(w):
    c.reset_scene()
    views = [Picture(f"{w['pictures']}_{v}.jpg", without_flowers(v) if w is BRIDE else None) for v in ("frente", "perfil", "costas")]
    fig = Figure()
    add_head(fig, w, views)
    add_dress(fig, w, views)
    add_limbs(fig, w, views)
    if w is BRIDE:
        add_veil(fig, w)
        add_flowers(fig, w)
        return man.export_figure(fig, w["name"], joints(w), w["top"], bride_arms, ("held", "hand.R"), KNEES_APART)
    add_shawl(fig, w, views)
    add_doll(fig, w)
    return man.export_figure(fig, w["name"], joints(w), w["top"], mother_arms, ("held", "chest"), KNEES_APART)


def main():
    for w in (BRIDE, MOTHER):
        build(w)


if __name__ == "__main__":
    main()
