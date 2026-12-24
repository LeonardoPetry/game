# The gravedigger, seated on the cabin's bench (card #194), made the way the bride
# and the mother are (tools/blender/women.py). Of her own: the headscarf, which is
# her hair's shape with its knot where the others have a bun, the two ends that hang
# from the knot, the sleeves rolled up over bare forearms, and the seat of someone
# used to work: forearms on her thighs, hands together ahead of her.
#
# Left out on purpose: the shovel she leans on at the door (no picture shows it
# whole), and the neckerchief as a piece, which is in the dress's paint.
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

# As the tables of women.py: heights and depths in units of the pictures.
GRAVEDIGGER = {
    "name": "gravedigger", "pictures": "coveira",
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


def arms(name, s, at, turns, head):
    """Leaning on her own thighs, one hand held in the other."""
    wrist = Vector((s * 0.085, 0.27, 0.65 if name == "R" else 0.635))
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
    return man.export_figure(fig, W["name"], women.joints(W), W["top"], arms, None, 6.0)


if __name__ == "__main__":
    main()
