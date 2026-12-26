# What the bride and the mother bring to the bench from their portraits at the door
# (card #135): the veil and the bouquet; the doll. And how each holds it. Their bodies
# are Tripo's since card #213 (tripo_body.py, which calls this).
#
# The portrait rules, or the bench would show a false sign of an impostor: the doll
# lies on the mother's right and lacks its right eye, so it is painted from the
# portrait itself.
#
# Left out on purpose: the veil over the bride's face (the game's material for the
# riders is opaque, and a face nobody can read says nothing: here it is thrown back).
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402
import figure as man  # noqa: E402
from art_pipeline import retexture  # noqa: E402
from figure import HIPS, SCALE, SOLE, along, smooth, texels  # noqa: E402

PORTRAITS = os.path.join(c.ROOT, "arte", "retratos", "originais")
# Where each piece is in the texture: x, y, width, height, in texels, y down. Only the
# rows from tripo_body.STRIP_FROM on are kept.
DRAPE_RECT = (512, 640, 512, 256)
DOLL_HEAD_RECT = (512, 896, 192, 128)
BUNDLE_RECT = (704, 896, 192, 128)
STEM_RECT = (896, 896, 128, 128)
# One flower each, side by side.
FLOWER, FLOWERS_AT, FLOWERS_IN_ROW = 48, (192, 912), 6


def crown(table, at, top):
    """As a round top goes: over the square root of the height from it."""
    keys = {math.sqrt(k - top): v for k, v in table.items()}
    return man.along(keys, np.sqrt(np.maximum(np.asarray(at, dtype=float) - top, 0)))


def ellipse(angle, wide, face, back, n):
    """x and depth on a rounded section, the angle from the front to her left."""
    s, k = np.sin(angle), np.cos(angle)
    x = wide * np.sign(s) * np.abs(s) ** (2 / n)
    return x, (face + back) / 2 - (back - face) / 2 * np.sign(k) * np.abs(k) ** (2 / n)


# --- Pictures ---


def portrait(name):
    image = bpy.data.images.load(os.path.join(PORTRAITS, name))
    rgb = c.pixels(image)[::-1].astype(np.float64)
    return retexture._box_sum(rgb, 1) / retexture._box_sum(np.ones(rgb.shape[:2]), 1)[..., None]


def seen_at(rgb, x, y):
    return rgb[np.clip(y, 0, rgb.shape[0] - 1).astype(int), np.clip(x, 0, rgb.shape[1] - 1).astype(int)]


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


def add_veil(fig):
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
    # Out to Tripo's hair, wider than the pictures'.
    wider = np.stack([p[..., 0] * 1.12, p[..., 1] + 4, 850 + (p[..., 2] - 850) * 1.1], axis=-1)
    p = p + (wider - p) * top[..., None]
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


def add_bouquet(fig):
    """The bouquet, held: the flowers in her hair are in Tripo's mesh."""
    door = portrait("noiva.jpg")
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


def add_doll(fig):
    door = portrait("mae.jpg")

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
