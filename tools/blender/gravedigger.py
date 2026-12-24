# The gravedigger, seated on the cabin's bench (card #194), made the way the bride
# and the mother are (tools/blender/women.py). Of her own: the headscarf, which is
# her hair's shape with its knot where the others have a bun, the two ends that hang
# from the knot, the sleeves rolled up over bare forearms, and the shovel of her
# portrait (card #198), standing at her right with that hand on its grip. Its tip
# goes under the floor: on the boards it stands, on the refuge's ground it is stuck.
#
# Left out on purpose: the neckerchief as a piece, which is in the dress's paint.
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/gravedigger.py [-- <output folder>]
import os
import sys

import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402
import lamplighter as man  # noqa: E402
import women  # noqa: E402
from lamplighter import MIDDLE, Figure, Picture, smooth, texels, tube  # noqa: E402

ENDS_RECT = (192, 896, 128, 128)
WOOD_RECT = (512, 640, 128, 256)
METAL_RECT = (640, 640, 192, 128)
BLADE_RECT = (832, 640, 192, 256)

# As the tables of women.py: heights and depths in units of the pictures.
GRAVEDIGGER = {
    "name": "gravedigger", "pictures": "coveira", "portrait": "coveira.webp",
    "skin": 0.58, "cloth": 0.8,
    "top": 138, "chin": 455,
    "face": {138: 850, 141: 812, 150: 775, 165: 737, 180: 714, 200: 700, 220: 691, 260: 688, 290: 690, 313: 697, 330: 699,
             350: 700, 375: 698, 388: 695, 402: 696, 412: 701, 425: 703, 440: 705, 455: 725},
    "nape": {138: 850, 141: 880, 150: 903, 170: 930, 200: 952, 230: 963, 260: 976, 290: 982, 320: 974, 345: 953, 370: 925, 400: 900, 455: 880},
    "width": {138: 0, 141: 22, 150: 42, 170: 63, 200: 76, 260: 84, 330: 86, 360: 84, 390: 76, 410: 68, 430: 53, 455: 32},
    "hair": {138: 0, 150: 16, 170: 26, 200: 30, 240: 38, 270: 40, 310: 32, 340: 16, 380: 4, 455: 0},
    "hairline": {138: 705, 200: 706, 230: 716, 260: 742, 290: 766, 320: 788, 350: 812, 400: 830, 455: 830},
    "jaw": {0: 455, 25: 453, 50: 445, 80: 432, 110: 415, 140: 403, 180: 398},
    "bun": ((0, 368, 948), (40, 34, 34)),
    "marks": (288, 313, 378, 403, 455), "relief": 0.9,
    "nose": {300: 0, 318: 9, 338: 20, 356: 30, 364: 27, 372: 14, 380: 0},
    "eyes": 43, "lid": 0.9,
    "neck": ((425, 50, 838), (505, 74, 850)), "strip": 468,
    "torso_width": {468: 60, 490: 104, 520: 160, 560: 182, 620: 186, 720: 184, 800: 181, 860: 176, 920: 172, 960: 180},
    "torso_face": {468: 790, 500: 768, 540: 748, 600: 710, 660: 684, 720: 673, 780: 666, 840: 672, 900: 672, 960: 676},
    "torso_back": {468: 920, 500: 955, 540: 976, 600: 990, 660: 1000, 720: 1000, 780: 992, 840: 984, 900: 976, 960: 984},
    "skirt_width": {880: 172, 940: 180, 1000: 200, 1100: 228, 1200: 248, 1400: 264, 1650: 285, 1790: 300},
    "skirt_seen": {880: 166, 1000: 192, 1080: 218, 1200: 246, 1320: 263, 1440: 282, 1560: 294, 1680: 308, 1790: 312},
    "skirt_face": {880: 680, 940: 680, 1000: 690, 1100: 706, 1300: 724, 1600: 730, 1790: 712},
    "skirt_back": {880: 976, 1000: 990, 1100: 992, 1300: 978, 1790: 985},
    "hem": 1788.0,
    "shoulder": (172, 600, 880), "elbow": (274, 834, 886), "wrist": (398, 1130, 880),
    "sleeve": {0: 4, 0.03: 22, 0.1: 40, 0.2: 53, 0.42: 60, 0.55: 62, 0.63: 61, 0.665: 55, 0.69: 42, 0.8: 35, 0.945: 29, 1: 22},
    "sleeve_from": 665, "hand_size": 1.06, "hand_seen": (745, 1170, 75, 90),
    "shoe": (690, 262, 2112),
}
W = GRAVEDIGGER


def bare_forearms(fig, views):
    """The sleeves again, the skin below the rolled cuff in the skin's light."""
    front, _, back = views
    shoulder, elbow, wrist = (np.array(W[k], dtype=float) for k in ("shoulder", "elbow", "wrist"))
    for side, name in ((1, "L"), (-1, "R")):
        m = np.array([side, 1, 1])
        line = [shoulder + [-70, -14, 0], shoulder, elbow, elbow + (wrist - elbow) * 0.95, elbow + (wrist - elbow) * 0.86]
        rect = man.SLEEVE_RECTS[name]
        u, v = texels(rect)
        p, middle = tube(np.array(line) * m, W["sleeve"])(u, v)
        light = W["cloth"] + (W["skin"] - W["cloth"]) * smooth(0.665, 0.69, v)
        fig.paint(rect, man.paint_limb(p, middle, front, back, W["sleeve_from"]) * light[..., None], 1.0)


def add_ends(fig, back):
    """The scarf's two ends, down and out from the knot."""
    for side in (1, -1):
        at = tube([(6 * side, 372, 958), (44 * side, 398, 972), (76 * side, 432, 974), (98 * side, 462, 966)],
                  {0: 12, 0.3: 21, 0.65: 25, 0.9: 13, 1: 2})

        def flat(u, v):
            p, middle = at(u, v)
            return middle + (p - middle) * np.array([1, 1, 0.35]), middle
        u, v = np.meshgrid(np.linspace(0, 1, 11), np.linspace(0, 1, 9))
        p, middle = flat(u, v)
        fig.skin(women.smaller(W, p), u, v, ENDS_RECT, {"head": 1.0}, women.smaller(W, middle))
    # One paint for both: the back's picture, its left end.
    u, v = texels(ENDS_RECT)
    p, _ = flat(u, v)
    fig.paint(ENDS_RECT, back.paint(MIDDLE - np.clip(np.abs(p[..., 0]), 68, 96), np.clip(p[..., 1], 412, 440)), W["skin"])


# The shovel, in metres of the seated figure (her right on -x, up y, ahead z): the
# middle of the grip, and where the shaft would meet the floor.
# Drawn back to her hip: farther ahead, the player's lantern goes through the hand
# (tests/game/test_lantern_low.gd).
# And close to her side, turned half edge-on: the next seat is 0.5 m away, and
# wider it goes through the neighbour's foot (tests/game/test_bench_riders.gd).
GRIP = np.array([-0.235, 0.665, 0.19])
FOOT = np.array([-0.245, 0.0, 0.30])
TWIST = np.radians(-50)
# Under the floor, and the blade's length over its tip.
STUCK, BLADE = 0.05, 0.25


def add_shovel(fig):
    door = women.portrait(W)
    up = (GRIP - FOOT) / np.linalg.norm(GRIP - FOOT)
    across = np.array([1.0, 0.0, 0.0]) - up * up[0]
    across /= np.linalg.norm(across)
    ahead = np.cross(across, up)
    across, ahead = (across * np.cos(TWIST) + ahead * np.sin(TWIST), ahead * np.cos(TWIST) - across * np.sin(TWIST))
    length = np.linalg.norm(GRIP - FOOT)

    def at(x, y, z):
        """From the foot: across, along the shaft and ahead of it, in metres."""
        q = FOOT + np.multiply.outer(x, across) + np.multiply.outer(y, up) + np.multiply.outer(z, ahead)
        return np.moveaxis(women.seated(q[..., 0], q[..., 1], q[..., 2]), 0, -1)

    def rod(points, radii, rect, turns=9, steps=9):
        line = [at(np.array(x), np.array(y), np.array(0.0)) for x, y in points]
        u, v = np.meshgrid(np.linspace(0, 1, turns), np.linspace(0, 1, steps))
        p, middle = tube(line, {k: r / man.SCALE for k, r in radii.items()})(u, v)
        fig.skin(p, u, v, rect, {"leant": 1.0}, middle)

    rod([(0, length - 0.13), (0, BLADE - 0.09)], {0: 0.0125, 1: 0.0125}, WOOD_RECT, steps=5)
    # The socket, the two arms of the yoke and the bar between them.
    rod([(0, length - 0.075), (0, length - 0.15)], {0: 0.010, 0.2: 0.0155, 0.95: 0.0165, 1: 0.012}, METAL_RECT)
    for s in (1, -1):
        rod([(0, length - 0.085), (s * 0.024, length - 0.07), (s * 0.044, length - 0.04), (s * 0.05, length + 0.008)],
            {0: 0.008, 1: 0.0065}, METAL_RECT)
    rod([(-0.05, length), (0.05, length)], {0: 0.0095, 1: 0.0095}, WOOD_RECT, steps=5)
    # The blade's own socket, and the blade: hollow, its shoulders square, its tip round.
    rod([(0, BLADE + 0.05), (0, BLADE - 0.10)], {0: 0.014, 0.6: 0.0165, 1: 0.004}, METAL_RECT)
    u, v = np.meshgrid(np.linspace(0, 1, 13), np.linspace(0, 1, 15))
    wide = 0.078 * np.sqrt(np.clip(1 - np.clip((v - 0.55) / 0.45, 0, 1) ** 2.4, 0, 1)) * (0.96 + 0.04 * v)
    x = (2 * u - 1) * wide
    y = BLADE - v * (BLADE + STUCK)
    hollow = 0.022 * (2 * u - 1) ** 2 + 0.012 * np.sin(np.pi * v)
    for side in (1, -1):
        # Two sheets, back to back: one alone is lit from one side only.
        fig.skin(at(x, y, hollow + side * 0.002), u, v, BLADE_RECT, {"leant": 1.0}, at(x, y, hollow - side * 0.05))

    # Lighter than her portrait: at its own tone the shovel was lost in the dark cabin.
    u, v = texels(WOOD_RECT)
    fig.paint(WOOD_RECT, women.seen_at(door, 418 + 30 * np.abs(2 * u - 1), 985 + 160 * v), 1.5)
    u, v = texels(METAL_RECT)
    fig.paint(METAL_RECT, women.seen_at(door, 416 + 34 * np.abs(2 * u - 1), 932 + 18 * v), 2.0)
    # Worn iron, with the earth of her apron dried on it, more to the tip.
    u, v = texels(BLADE_RECT)
    iron = women.seen_at(door, 417 + 32 * u, 934 + 14 * v)
    earth = women.seen_at(door, 490 + 50 * u, 1040 + 100 * v)
    dirt = np.clip(smooth(0.25, 0.95, v + 0.12 * np.sin(9 * u) + 0.06 * np.sin(23 * u + 5 * v)), 0, 0.85)[..., None]
    edge = 1 + 0.35 * smooth(0.9, 1.0, np.abs(2 * u - 1))[..., None]
    fig.paint(BLADE_RECT, np.clip((iron * (1 - dirt) + earth * dirt) * edge * 1.8, 0, 255))


def arms(name, s, at, turns, head):
    """The right hand on the shovel's grip, the left at rest on her lap."""
    if name == "R":
        way = Vector((0.1, 0.75, -0.6))
        return Vector((0.227, 0.105, 0.73)), Vector((0.3, -0.6, -0.75)), (-0.6, 0.4, 0.8), (way, (-0.2, 0.6, 0.75))
    wrist = Vector((s * 0.085, 0.27, 0.635))
    out = Vector((s * 0.7, -0.35, -0.6))
    return wrist, out, (-s * 0.3, 0.6, 0.75), (Vector((-s * 0.75, 0.6, -0.25)), (-s * 0.2, 0.4, 0.9))


def main():
    c.reset_scene()
    views = [Picture(f"{W['pictures']}_{v}.jpg") for v in ("frente", "perfil", "costas")]
    fig = Figure()
    women.add_head(fig, W, views)
    add_ends(fig, views[2])
    women.add_dress(fig, W, views)
    women.add_limbs(fig, W, views)
    bare_forearms(fig, views)
    add_shovel(fig)
    return man.export_figure(fig, W["name"], women.joints(W), W["top"], arms, ("leant", "hips"), 6.0)


if __name__ == "__main__":
    main()
