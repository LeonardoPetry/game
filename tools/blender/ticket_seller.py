# The old man in the suit, seated on the cabin's bench (card #193). He is built on
# the lamplighter's head, coat and skeleton (tools/blender/lamplighter.py): only a
# front picture of him exists, and the two are old men of the same build. So:
#   - his front is moved, row by row, until his face and shoulders stand at the
#     lamplighter's heights;
#   - the hair of his nape and the ears are the lamplighter's pictures', with the
#     whiskers painted out;
#   - the back and the sides of the coat are his own coat's cloth, for the
#     lamplighter's back has a strap across it;
#   - the coat ends above the knee, and the hands are bare.
#
# Left out on purpose: the spectacles as a piece. They are in the face's paint, and
# at the game's size a second rim ahead of it would read as a doubled line.
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/ticket_seller.py [-- <output folder>]
import os
import sys

import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402
import lamplighter as man  # noqa: E402
from lamplighter import MIDDLE, Figure, Picture, along, smooth, texels, tube  # noqa: E402

# Heights of the lamplighter's figure, and where the same place is in his picture.
ROWS = ((0, 186, 319, 343, 412, 437, 496, 560, 640, 2212), (0, 133, 263, 288, 355, 385, 442, 520, 640, 2212))
SHOULDER = np.array([192.0, 604.0, 872.0])
ELBOW = np.array([290.0, 868.0, 872.0])
WRIST = np.array([350.0, 1165.0, 872.0])
HEM = 1350.0
JOINTS = dict(man.JOINTS, shoulder=SHOULDER, elbow=ELBOW, wrist=WRIST)
# No whiskers: past the ear the hair is short, and the cheek is the face's.
HAIR = {186: 0, 200: 7, 220: 14, 270: 17, 310: 14, 350: 13, 390: 11, 425: 3, 496: 0}
HAIRLINE = {205: 780, 225: 806, 285: 806, 330: 812, 360: 826, 400: 840, 496: 846}


def at_his_heights(rgb):
    """His front, each row where the lamplighter's figure has the same place."""
    k = rgb.shape[1] / man.PICTURE_WIDTH
    rows = np.interp(np.arange(rgb.shape[0]) / k, *ROWS) * k
    return rgb[np.clip(rows, 0, rgb.shape[0] - 1).astype(int)]


def plain_cloth(rgb):
    """His front as his back would be: over the shirt and the waistcoat, the cloth
    of the coat's own panels, from below the lapels."""
    rgb = at_his_heights(rgb)
    k = rgb.shape[1] / man.PICTURE_WIDTH
    h, w = rgb.shape[:2]
    row, col = np.mgrid[0:h, 0:w]
    x, y = col / k - MIDDLE, row / k
    panel = (y > 470) & (y < HEM + 30) & (np.abs(x) < 205)
    # There and back along the clean stretch of the panel, so no edge repeats.
    fold = 132 + np.abs((np.abs(x) + 26) % 104 - 52)
    down = 790 + np.abs((y + 95) % 380 - 190)
    from_col = np.clip((MIDDLE + np.where(x < 0, -fold, fold)) * k, 0, w - 1).astype(int)
    from_row = np.clip(down * k, 0, h - 1).astype(int)
    return np.where(panel[..., None], rgb[from_row, from_col], rgb)


def without_whiskers(rgb):
    """The lamplighter's profile with one even skin where his whiskers are: any piece
    of his cheek laid there came with its wrinkles, as blotches."""
    k = rgb.shape[1] / man.PICTURE_WIDTH
    h, w = rgb.shape[:2]
    row, col = np.mgrid[0:h, 0:w]
    x, y = col / k, row / k
    cheek = np.median(rgb[int(380 * k):int(405 * k), int(728 * k):int(752 * k)].reshape(-1, 3), axis=0)
    # Darker down the hollow of the cheek and under the jaw.
    tone = cheek * (0.98 - 0.2 * smooth(390, 480, y) - 0.1 * smooth(745, 840, x))[..., None]
    share = smooth(738, 758, x) * smooth(872, 846, x) * smooth(352, 378, y) * smooth(500, 480, y)
    return rgb * (1 - share[..., None]) + tone * share[..., None]


def skirt(u, v):
    """As the lamplighter's, shorter and closer: open in front."""
    y = 1040 + (HEM - 1040) * v
    wide = along({1040: 214, 1140: 236, 1240: 250, 1350: 262}, y)
    face = along({1040: 692, 1200: 716, 1350: 738}, y)
    rear = along({1040: 996, 1200: 1004, 1350: 1010}, y)
    gap = along({1040: 0.4, 1200: 0.46, 1350: 0.56}, y)
    angle = gap + (2 * np.pi - 2 * gap) * u
    s, k = np.sin(angle), np.cos(angle)
    x = -wide * np.sign(s) * np.abs(s) ** (2 / 2.4)
    depth = (face + rear) / 2 - (rear - face) / 2 * np.sign(k) * np.abs(k) ** (2 / 2.4)
    fold = 6 * v * np.sin(angle * 9 + 0.6)
    return np.stack([x + fold * np.sign(x) * np.abs(s), y, depth - fold * k], axis=-1)


def add_skirt(fig, front, back):
    u, v = np.meshgrid(np.linspace(0, 1, 61), np.linspace(0, 1, 21))
    p = skirt(u, v)
    left = smooth(-60, 60, p[..., 0])
    leg = smooth(1070, 1270, p[..., 1])
    fig.skin(p, u, v, man.SKIRT_RECT, {"hips": 1 - leg + 1e-6, "thigh.L": left * leg, "thigh.R": (1 - left) * leg},
             np.stack([0 * v, p[..., 1], 0 * v + 860], axis=-1))
    p = skirt(*texels(man.SKIRT_RECT))
    x, y = p[..., 0], np.minimum(p[..., 1], HEM - 22)
    limit = along({1040: 206, 1200: 232, 1350: 244}, y)
    seen = np.clip(x, -limit, limit)
    panel = np.where(x < 0, np.minimum(seen, -140), np.maximum(seen, 140))
    ahead = smooth(-0.1, 0.35, (858 - p[..., 2]) / 150)[..., None]
    fig.paint(man.SKIRT_RECT, front.paint(MIDDLE + panel, y) * ahead + back.paint(MIDDLE - seen, y) * (1 - ahead), man.CLOTH_EXPOSURE)


def add_limbs(fig, front, profile):
    for side, name in ((1, "L"), (-1, "R")):
        m = np.array([side, 1, 1])
        line = [SHOULDER + [-72, 6, 0], SHOULDER, ELBOW, ELBOW + (WRIST - ELBOW) * 0.95, ELBOW + (WRIST - ELBOW) * 0.86]
        at = tube(np.array(line) * m, {0: 4, 0.03: 38, 0.11: 58, 0.22: 66, 0.5: 62, 0.74: 54, 0.93: 58, 0.945: 52, 1: 32})
        u, v = np.meshgrid(np.linspace(0, 1, 21), np.unique(np.concatenate([np.linspace(0, 1, 25), [0.03, 0.93, 0.945]])))
        p, middle = at(u, v)
        rect = man.SLEEVE_RECTS[name]
        bent, chest = smooth(0.42, 0.6, v), 1 - smooth(0.04, 0.24, v)
        fig.skin(p, u, v, rect, {"chest": chest, f"upperarm.{name}": (1 - chest) * (1 - bent), f"forearm.{name}": bent}, middle)
        # The back of a sleeve is the front of the other.
        fig.paint(rect, man.paint_limb(*at(*texels(rect)), front, front), man.CLOTH_EXPOSURE)

        at = tube(np.array([man.THIGH + [0, -40, 0], man.KNEE, man.ANKLE + [0, 6, 0]]) * m, {0: 94, 0.3: 91, 0.5: 78, 0.75: 70, 1: 72})
        u, v = np.meshgrid(np.linspace(0, 1, 21), np.linspace(0, 1, 27))
        p, middle = at(u, v)
        rect = man.LEG_RECTS[name]
        bent = smooth(man.KNEE[1] - 70, man.KNEE[1] + 70, p[..., 1])
        fig.skin(p, u, v, rect, {f"thigh.{name}": 1 - bent, f"shin.{name}": bent}, middle)
        p, middle = at(*texels(rect))
        for q in (p, middle):
            q[..., 1] = 1190 + (q[..., 1] - 1190) / man.LEG
        fig.paint(rect, man.paint_limb(p, middle, front, front, 1400), man.CLOTH_EXPOSURE)
        man.add_shoe(fig, side, name)
        man.add_glove(fig, side, name, ELBOW, WRIST, 1.06)
    u, v = texels(man.SHOE_RECT)
    height = along({0: 26, 0.1: 50, 0.25: 72, 0.4: 92, 0.5: 100, 1: 100}, u)
    fig.paint(man.SHOE_RECT, profile.paint(716 + 285 * u, 2064 - (1 - v) * height), man.CLOTH_EXPOSURE)
    # Bare hands: the back of the one in his picture, above its fingers.
    u, v = texels(man.GLOVE_RECT)
    fig.paint(man.GLOVE_RECT, front.paint(448 + 66 * u, 1206 + 46 * v), man.SKIN_EXPOSURE)


def arms(name, s, at, turns, head):
    """One hand laid over the other in his lap, as he stands at the door."""
    wrist = Vector((s * 0.105, 0.2, 0.7 if name == "L" else 0.68))
    out = Vector((s * 0.6, -0.7, -0.4))
    return wrist, out, (-s * 0.2, 0.3, 0.93), (Vector((-s * 0.85, 0.45, -0.3)), (-s * 0.25, 0.3, 0.92))


def main():
    c.reset_scene()
    man.HAIR, man.HAIRLINE, man.HUNG = HAIR, HAIRLINE, 0.0
    man.TORSO_WIDTH = {y: wide * 0.92 for y, wide in man.TORSO_WIDTH.items()}
    front, cloth = Picture("velho_frente.jpg", at_his_heights), Picture("velho_frente.jpg", plain_cloth)
    profile, nape = Picture("acendedor_perfil.jpg", without_whiskers), Picture("acendedor_costas.jpg")
    fig = Figure()
    man.add_head(fig, front, profile, nape)
    man.add_torso(fig, front, cloth)
    add_skirt(fig, front, cloth)
    man.add_collar(fig, front, profile, cloth)
    add_limbs(fig, front, profile)
    return man.export_figure(fig, "ticket_seller", JOINTS, man.TOP, arms, None, 6.0)


if __name__ == "__main__":
    main()
