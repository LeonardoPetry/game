# The girl in the hood, seated on the cabin's bench (card #192), made the way the
# bride and the mother are (tools/blender/women.py, on the lamplighter's skins and
# skeleton): the shape from the outlines of three pictures of her at the same
# height, their paint laid over it. Here is what she asks for of her own: the hood,
# open round the face; the shawl over the shoulders; a coat short enough to show
# the legs; and the satchel, which she keeps on her lap under both hands.
#
# The portrait at the door rules where the pictures disagree with it, or the bench
# would show a false sign of an impostor: there the satchel hangs on her right, and
# in the front's picture on her left. So from the neck down that one is turned
# over; the face is not, for its scar is already on the right side.
#
# Left out on purpose: the strap as a piece (it is in the coat's paint), the loose
# strands of hair, and the shawl's hanging end as a piece, in the paint too.
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/courier.py [-- <output folder>]
import os
import sys

import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402
import lamplighter as man  # noqa: E402
import women  # noqa: E402
from lamplighter import MIDDLE, Figure, Picture, along, smooth, texels, tube  # noqa: E402
from women import crown, ellipse, seated, seen_at, smaller  # noqa: E402

HOOD_RECT = (512, 640, 512, 256)
SHAWL_RECT = (512, 896, 512, 128)
LINING_RECT = (384, 704, 128, 192)
SATCHEL_RECT = (192, 896, 320, 128)

# As the tables of women.py: heights and depths in units of the pictures.
COURIER = {
    "name": "courier", "pictures": "capuz", "portrait": "moca_capuz_vermelho_pintado.jpg",
    "skin": 0.58, "cloth": 0.8,
    "top": 178, "chin": 458,
    "face": {178: 850, 181: 815, 188: 780, 200: 745, 215: 722, 235: 706, 260: 702, 290: 702, 303: 704, 318: 710, 332: 712,
             350: 713, 375: 712, 395: 711, 406: 714, 418: 718, 430: 724, 444: 724, 458: 742},
    "nape": {178: 850, 181: 880, 190: 905, 210: 926, 240: 940, 290: 944, 340: 936, 380: 916, 420: 896, 458: 880},
    "width": {178: 0, 181: 22, 188: 40, 205: 58, 225: 70, 260: 77, 330: 78, 360: 76, 385: 72, 405: 67, 425: 57, 442: 46, 458: 32},
    "hair": {178: 0, 200: 6, 300: 8, 400: 6, 458: 0},
    "hairline": {178: 720, 240: 735, 300: 775, 350: 800, 458: 812},
    "jaw": {0: 458, 25: 456, 50: 447, 80: 434, 110: 418, 140: 408, 180: 404},
    # Under the hood: nobody sees it.
    "bun": ((0, 320, 900), (30, 30, 24)),
    "marks": (303, 327, 388, 413, 458), "relief": 0.75, "full_face": 66,
    # Her eyes sit in deep shadow: lids as light as the others' would flash.
    "lid": 0.9,
    "nose": {312: 0, 332: 9, 350: 19, 366: 27, 375: 25, 383: 13, 390: 0},
    "eyes": 41,
    "neck": ((430, 50, 838), (500, 70, 850)), "strip": 470,
    "torso_width": {465: 60, 490: 100, 520: 158, 560: 180, 620: 184, 700: 182, 780: 176, 860: 170, 910: 168, 960: 178},
    "torso_face": {465: 790, 520: 775, 560: 740, 600: 712, 650: 690, 720: 678, 800: 680, 900: 688, 960: 684},
    "torso_back": {465: 920, 520: 956, 560: 976, 650: 992, 720: 994, 800: 984, 900: 976, 960: 982},
    "skirt_width": {880: 166, 940: 180, 1000: 204, 1100: 236, 1200: 252, 1440: 272, 1628: 280},
    "skirt_seen": {880: 160, 940: 174, 1000: 192, 1080: 218, 1200: 236, 1320: 255, 1440: 273, 1560: 262, 1628: 250},
    "skirt_face": {880: 690, 940: 686, 1000: 690, 1100: 706, 1300: 722, 1628: 722},
    "skirt_back": {880: 976, 1000: 996, 1100: 1000, 1300: 988, 1628: 990},
    "hem": 1628.0,
    "shoulder": (190, 596, 880), "elbow": (274, 846, 886), "wrist": (384, 1112, 880),
    "sleeve": {0: 4, 0.03: 24, 0.1: 44, 0.2: 52, 0.42: 55, 0.55: 55, 0.76: 53, 0.8: 62, 0.93: 63, 0.945: 58, 1: 34},
    "sleeve_from": 665, "hand_size": 1.0, "hand_seen": (866, 1142, 74, 146),
    "shoe": (672, 340, 2100),
}
W = COURIER

# The hood's outline, by height: half width, and depth in front (above its edge)
# and behind.
HOOD_TOP = 150.0
HOOD_WIDE = {150: 0, 153: 22, 160: 40, 180: 68, 200: 92, 220: 103, 250: 113, 300: 130, 350: 137, 400: 150, 420: 152, 445: 144, 500: 140}
HOOD_REAR = {150: 840, 153: 858, 160: 876, 180: 916, 200: 940, 230: 962, 260: 978, 300: 974, 340: 975, 385: 990, 420: 984, 445: 972, 500: 966}
# Its opening: how far from the middle the edge is in front, and how deep from the side.
OPEN_WIDE = {150: 0, 203: 0, 208: 22, 220: 44, 250: 66, 300: 98, 350: 105, 400: 116, 450: 110, 500: 96}
OPEN_DEEP = {150: 840, 153: 815, 160: 785, 180: 739, 200: 700, 208: 702, 220: 726, 250: 770, 300: 814, 350: 824, 400: 846, 450: 842, 500: 820}
SECTION = 2.1


def turned_over(view):
    """Her picture with the satchel painted out, for it is a piece: the coat there
    takes the paint of the other hip. In front, turned over first (see above)."""
    def mend(rgb):
        if view == "perfil":
            return rgb
        k = rgb.shape[1] / man.PICTURE_WIDTH
        h, w = rgb.shape[:2]
        mirror = np.clip((2 * MIDDLE * k - np.arange(w)).astype(int), 0, w - 1)
        row, col = np.mgrid[0:h, 0:w]
        y, x = row / k, col / k
        # In both pictures it hangs on the image's right.
        bag = (y > 890 + 95 * (x < 1010)) & (y < 1275) & (x > 915) & (x < 1127)
        plain = np.where(bag[..., None], rgb[:, mirror], rgb)
        return np.where((y > 640)[..., None], plain[:, mirror], plain) if view == "frente" else plain
    return mend


def hood(u, v):
    """Open round the face from under the brow of the cloth down: u from the edge on
    her left round the back to the other; v down it."""
    y = HOOD_TOP + 345 * v ** 1.3
    wide, rear = crown(HOOD_WIDE, y, HOOD_TOP), crown(HOOD_REAR, y, HOOD_TOP)
    edge = crown(OPEN_DEEP, y, HOOD_TOP)
    gap = np.arcsin(np.clip(along(OPEN_WIDE, y) / np.maximum(wide, 1), 0, 0.98) ** (SECTION / 2))
    half = (rear - edge) / (1 + np.cos(gap) ** (2 / SECTION))
    angle = gap + (2 * np.pi - 2 * gap) * u
    x, depth = ellipse(angle, wide, rear - 2 * half, rear, SECTION)
    fold = 4 * smooth(0.3, 0.8, v) * np.sin(angle * 11)
    return np.stack([x + fold * np.sin(angle), y, depth - fold * np.cos(angle)], axis=-1), angle


def add_hood(fig, views):
    front, profile, back = views
    u, v = np.meshgrid(np.linspace(0, 1, 73), np.linspace(0, 1, 41))
    p, _ = hood(u, v)
    middle = np.stack([0 * v, np.maximum(p[..., 1], 270), 0 * v + 850], axis=-1)
    top = 1 - smooth(440, 495, p[..., 1])
    small = p + (smaller(W, p) - p) * top[..., None]
    weights = {"head": top, "chest": 1 - top + 1e-6}
    fig.skin(small, u, v, HOOD_RECT, weights, middle)
    # Its inside, dark, a little within; and the edge between the two.
    inner = middle + (p - middle) * 0.955
    inner = inner + (smaller(W, inner) - inner) * top[..., None]
    fig.skin(inner, u, v, LINING_RECT, weights, middle + (p - middle) * 3)
    for end, side in ((0, 1), (-1, -1)):
        rim = np.stack([small[:, end], inner[:, end]], axis=1)
        ru = np.stack([0 * v[:, 0], 0 * v[:, 0] + 0.02], axis=1) if end == 0 else np.stack([0 * v[:, 0] + 1, 0 * v[:, 0] + 0.98], axis=1)
        fig.skin(rim, ru, np.stack([v[:, 0]] * 2, axis=1), HOOD_RECT, {"head": np.stack([top[:, end]] * 2, 1), "chest": np.stack([1 - top[:, end] + 1e-6] * 2, 1)},
                 rim.mean(axis=1, keepdims=True) + np.array([side * 40.0, 0, 60.0]))

    p, angle = hood(*texels(HOOD_RECT))
    x, y, depth = p[..., 0], p[..., 1], p[..., 2]
    w_front, w_back = smooth(0.25, 0.6, np.cos(angle)), smooth(0.25, 0.6, -np.cos(angle))
    # The opening shows her face: never nearer the middle than the edge.
    out = np.maximum(np.abs(x), np.where(y > 203, along(OPEN_WIDE, y) + 9, 0))
    seen = np.sign(x) * np.minimum(out, along(HOOD_WIDE, y) - 6)
    low = np.minimum(y, 448)
    flank = profile.paint(np.maximum(depth, np.where(y > 208, along(OPEN_DEEP, y) + 12, 0)), np.maximum(low, HOOD_TOP + 14))
    fig.paint(HOOD_RECT, front.paint(MIDDLE + seen, np.maximum(low, HOOD_TOP + 12)) * w_front[..., None]
              + back.paint(MIDDLE - x, np.clip(y, HOOD_TOP + 12, 425)) * w_back[..., None]
              + flank * (1 - w_front - w_back)[..., None], W["cloth"])
    s, t = texels(LINING_RECT)
    fig.paint(LINING_RECT, np.array([34.0, 14.0, 13.0]) * (0.8 + 0.25 * np.sin(s * 40 + 5 * t))[..., None])


def shawl(u, v):
    """Wound round the neck and closed all round: u from the back."""
    angle = 2 * np.pi * u - np.pi
    turn = np.degrees(np.abs(angle))
    high = along({0: 508, 25: 500, 55: 470, 90: 450, 180: 444}, turn)
    low = along({0: 628, 30: 612, 60: 588, 90: 566, 130: 590, 180: 628}, turn) + 10 * np.sin(angle * 23) * smooth(0.85, 1, v)
    y = high + (low - high) * v
    wide = along({444: 118, 460: 140, 480: 160, 510: 196, 540: 226, 580: 246, 640: 252}, y)
    face = along({444: 800, 470: 762, 500: 730, 520: 712, 560: 694, 640: 676}, y)
    rear = along({444: 962, 470: 992, 510: 1016, 560: 1030, 640: 1034}, y)
    x, depth = ellipse(angle, wide, face, rear, 2.2)
    # Its turns, one over the other.
    fold = 8 * np.sin(v * 15 + 1.3 * np.sin(angle * 2)) * smooth(0, 0.12, v) + 3 * np.sin(angle * 13) * v
    return np.stack([x + fold * np.sin(angle), y, depth - fold * np.cos(angle)], axis=-1), angle


def add_shawl(fig, views):
    front, profile, back = views
    u, v = np.meshgrid(np.linspace(0, 1, 73), np.linspace(0, 1, 19))
    p, _ = shawl(u, v)
    x, y = p[..., 0], p[..., 1]
    arm = 0.7 * smooth(170, 250, np.abs(x)) * smooth(500, 580, y)
    fig.skin(p, u, v, SHAWL_RECT, {"chest": 1 - arm + 1e-6, "upperarm.L": arm * (x > 0), "upperarm.R": arm * (x < 0)},
             np.stack([0 * v, y, 0 * v + 855], axis=-1))
    p, angle = shawl(*texels(SHAWL_RECT))
    x, y = p[..., 0], p[..., 1]
    w_front, w_back = smooth(0.1, 0.5, np.cos(angle)), smooth(0.1, 0.5, -np.cos(angle))
    # The frayed edge is above the shape's own, or the coat's brown would be on it.
    lower = np.minimum(y, along({0: 604, 90: 596, 170: 574, 230: 556, 260: 548}, np.abs(x)))
    fig.paint(SHAWL_RECT, front.paint(MIDDLE + np.clip(x, -215, 215), np.maximum(lower, 478 + 32 * (np.abs(x) < 70))) * w_front[..., None]
              + back.paint(MIDDLE - np.clip(x, -205, 205), np.maximum(lower, 452)) * w_back[..., None]
              + profile.paint(np.clip(p[..., 2], 760, 960), np.clip(y, 478, 530)) * (1 - w_front - w_back)[..., None], W["cloth"])


def add_limbs(fig, views):
    front, profile, back = views
    shoulder, elbow, wrist = (np.array(W[k], dtype=float) for k in ("shoulder", "elbow", "wrist"))
    for side, name in ((1, "L"), (-1, "R")):
        m = np.array([side, 1, 1])
        line = [shoulder + [-70, -14, 0], shoulder, elbow, elbow + (wrist - elbow) * 0.95, elbow + (wrist - elbow) * 0.86]
        at = tube(np.array(line) * m, W["sleeve"])
        u, v = np.meshgrid(np.linspace(0, 1, 21), np.unique(np.concatenate([np.linspace(0, 1, 27), [0.03, 0.76, 0.8, 0.93, 0.945]])))
        p, middle = at(u, v)
        rect = man.SLEEVE_RECTS[name]
        bent, chest = smooth(0.44, 0.6, v), 1 - smooth(0.02, 0.3, v)
        fig.skin(p, u, v, rect, {"chest": chest, f"upperarm.{name}": (1 - chest) * (1 - bent), f"forearm.{name}": bent}, middle)
        fig.paint(rect, man.paint_limb(*at(*texels(rect)), front, back, W["sleeve_from"]), W["cloth"])

        # Trousers, tucked into laced boots.
        at = tube(np.array([man.THIGH + [0, -40, 0], man.KNEE, man.ANKLE + [0, 6, 0]]) * m,
                  {0: 88, 0.3: 84, 0.5: 74, 0.62: 72, 0.68: 66, 0.7: 62, 0.85: 55, 1: 46})
        u, v = np.meshgrid(np.linspace(0, 1, 19), np.linspace(0, 1, 27))
        p, middle = at(u, v)
        rect = man.LEG_RECTS[name]
        bent = smooth(man.KNEE[1] - 70, man.KNEE[1] + 70, p[..., 1])
        fig.skin(p, u, v, rect, {f"thigh.{name}": 1 - bent, f"shin.{name}": bent}, middle)
        p, middle = at(*texels(rect))
        for q in (p, middle):
            q[..., 1] = man.HIPS[1] + (q[..., 1] - man.HIPS[1]) / man.LEG
        fig.paint(rect, man.paint_limb(p, middle, front, back, 1665), 0.9)
        man.add_shoe(fig, side, name)
        man.add_glove(fig, side, name, elbow, wrist, W["hand_size"])
    toe, length, sole = W["shoe"]
    u, v = texels(man.SHOE_RECT)
    height = along({0: 26, 0.1: 50, 0.25: 72, 0.4: 92, 0.5: 100, 1: 100}, u)
    fig.paint(man.SHOE_RECT, profile.paint(toe + length * u, sole - 35 - (1 - v) * height), 0.9)
    x, y, wide, high = W["hand_seen"]
    u, v = texels(man.GLOVE_RECT)
    fig.paint(man.GLOVE_RECT, profile.paint(x + wide * u, y + high * v), 0.75)


# The satchel on her lap, in metres of the seated figure: its middle and half sizes.
SATCHEL_AT = np.array([0.0, 0.64, 0.222])
SATCHEL_HALF = np.array([0.125, 0.085, 0.045])
# Its flap in the portrait, in its pixels: top left, top right, bottom right, bottom left.
FLAP = np.array([(352, 1722), (640, 1772), (600, 2085), (285, 2010)], dtype=float)


def satchel(u, v):
    """A soft box: u round it from behind, v from the bottom (0) to the top."""
    a = 2 * np.pi * u - np.pi
    s, k = np.sin(a), np.cos(a)
    round_ = along({0: 0.0, 0.05: 0.72, 0.14: 0.97, 0.4: 1.04, 0.8: 0.94, 0.93: 0.72, 1: 0.0}, v)
    x = np.sign(s) * np.abs(s) ** 0.45 * round_
    z = np.sign(k) * np.abs(k) ** 0.6 * round_
    # The flap's edge, and the leather that sags between the ends.
    lip = 0.12 * smooth(0.28, 0.31, v) * (k > 0)
    y = 2 * v - 1 - 0.14 * smooth(0.7, 1, v) * (1 - x ** 2)
    return np.stack([x, y, z * (1 + lip)], axis=-1)


def add_satchel(fig):
    door = women.portrait(W)
    u, v = np.meshgrid(np.linspace(0, 1, 41), np.linspace(0, 1, 23))

    def place(q):
        q = q * SATCHEL_HALF + SATCHEL_AT
        return np.moveaxis(seated(q[..., 0], q[..., 1], q[..., 2]), 0, -1)
    fig.skin(place(satchel(u, v)), u, v, SATCHEL_RECT, {"held": 1.0}, place(np.zeros((1, 1, 3))))
    q = satchel(*texels(SATCHEL_RECT))
    # Her left is the portrait's right.
    s, t = np.clip((q[..., 0] + 1) / 2, 0, 1)[..., None], np.clip((1 - q[..., 1]) / 2, 0, 1)[..., None]
    at = (FLAP[0] * (1 - s) + FLAP[1] * s) * (1 - t) + (FLAP[3] * (1 - s) + FLAP[2] * s) * t
    face = seen_at(door, at[..., 0], at[..., 1])
    plain = seen_at(door, 420 + 60 * np.abs((q[..., 0] * 3) % 2 - 1), 1800 + 50 * np.abs((q[..., 1] * 3) % 2 - 1))
    ahead = smooth(0.1, 0.5, q[..., 2])[..., None]
    fig.paint(SATCHEL_RECT, face * ahead + plain * (1 - ahead), 0.85)


def arms(name, s, at, turns, head):
    """Both hands over the satchel, one on the other: nobody else touches it."""
    wrist = Vector((s * 0.115, 0.222, 0.75 if name == "R" else 0.74))
    out = Vector((s * 0.45, -0.75, -0.45))
    return wrist, out, (-s * 0.2, 0.25, 0.95), (Vector((-s * 0.85, 0.35, -0.3)), (-s * 0.25, 0.3, 0.92))


def main():
    c.reset_scene()
    views = [Picture(f"{W['pictures']}_{v}.jpg", turned_over(v)) for v in ("frente", "perfil", "costas")]
    fig = Figure()
    women.add_head(fig, W, views)
    women.add_dress(fig, W, views)
    add_limbs(fig, views)
    add_hood(fig, views)
    add_shawl(fig, views)
    add_satchel(fig)
    return man.export_figure(fig, W["name"], women.joints(W), HOOD_TOP, arms, ("held", "chest"), 3.0)


if __name__ == "__main__":
    main()
