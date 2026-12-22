# The boy of the mask, seated on the cabin's bench (card #148), made the way the
# lamplighter is (tools/blender/lamplighter.py, which explains it and lends the
# skins, the skeleton and the export): the shape from the outlines of three
# pictures of him at the same height, their paint laid over it. Here is what he
# asks for of his own: the mask, a shell that stands off his cheeks; the ears that
# show beside it; the scarf; and a size below everyone else's.
#
# Everything is measured in pixels of his pictures (864 wide): x from the middle of
# the face, y down, depth as the profile's x. units() takes a point to the
# lamplighter's units, where the skeleton and the export work.
#
# The profile's picture has only the head from the side; the body came out turned
# half to the viewer, so the coat's depths are set by hand, and its sides are
# painted from the front and the back.
#
# His hands are at the coat's edges, as at the door.
#
# Left out on purpose: the mask as a piece that comes off (nobody takes it off),
# the loose strands of hair, and the cord as a piece: it is in the paint.
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/boy.py [-- <output folder>]
import os
import sys

import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402
import lamplighter as man  # noqa: E402
from lamplighter import HEAD_RECT, HIPS, Figure, Picture, along, bump, smooth, texels, tube  # noqa: E402
from women import crown, ellipse  # noqa: E402

# Units for each pixel. The bodies share one scale (lamplighter.SCALE), so this is
# his height: seated, his head is some 10 cm below the lamplighter's.
SIZE = 1.45
# The head beside the body. A little broader than the pictures': rounded, the mask
# read as a narrow face, older than the one at the door.
HEAD_SIZE, HEAD_BROAD = 1.0, 1.08
# The hips in the pictures, and how much longer the legs are than there: a boy of
# this size would not reach the floor from the bench.
HIP, AXIS = 655.0, 446.0
LEG = 1.41
MIDDLE = 432.0

# Where each part is in the texture: x, y, width, height, in texels, y down. The
# head's, the sleeves', the legs', the shoe's and the hand's are the lamplighter's.
SCARF_RECT = (0, 288, 384, 96)
TORSO_RECT = (512, 0, 512, 352)
SKIRT_RECT = (512, 352, 512, 352)
COLLAR_RECT = (512, 704, 512, 64)
EAR_RECT = (384, 384, 128, 128)
SCARF_END_RECT = (384, 512, 128, 128)
NECK_RECT = (512, 768, 256, 64)

SKIN, CLOTH = 0.58, 0.9
# The mask is the lightest thing on him: as bright as his skin it went whole to the
# palette's palest tone beside the lantern, and the cracks were lost.
MASK = 0.52

TOP, CHIN = 66.0, 268.0
EYES, EYE_HEIGHT, EYE_HOLE = 29.0, 179.0, 17.5
# Height: value, down the head.
FACE = {66: 435, 70: 405, 78: 385, 90: 367, 102: 359, 114: 354, 126: 355, 140: 353, 155: 352, 168: 357, 180: 360, 195: 361,
        210: 362, 220: 361, 230: 359, 240: 361, 250: 365, 260: 367, 268: 380}
NAPE = {66: 435, 70: 462, 78: 474, 90: 487, 102: 497, 114: 503, 126: 508, 150: 510, 165: 508, 180: 504, 195: 500, 205: 495,
        215: 487, 225: 478, 235: 470, 268: 460}
WIDTH = {66: 0, 70: 20, 78: 36, 90: 48, 102: 55, 114: 58, 126: 59, 150: 60, 170: 60, 185: 59, 200: 57, 215: 53, 228: 49,
         240: 42, 252: 31, 262: 19, 268: 10}
JAW = {0: 268, 25: 266, 50: 258, 72: 247, 95: 237, 130: 232, 180: 232}
# How far the hair stands out to the sides, and the depth it begins at.
HAIR = {66: 0, 78: 6, 90: 8, 102: 10, 126: 13, 150: 13, 165: 9, 180: 5, 200: 1, 268: 0}
HAIRLINE = {66: 330, 116: 340, 124: 372, 134: 400, 150: 428, 170: 438, 185: 474, 268: 478}
# The mask's edge, and the depth his own face is behind it.
RIM = {66: 330, 118: 340, 126: 380, 134: 398, 142: 414, 152: 423, 165: 428, 190: 429, 215: 424, 235: 414, 250: 402, 262: 390, 268: 386}
NOSE = {168: 0, 180: 4, 190: 8, 200: 13, 208: 17, 212: 18, 216: 12, 220: 3, 224: 0}
SHELL = 5.0

EAR, EAR_SIZE, EAR_LEAN = (460.0, 194.0), (15.0, 22.0), np.radians(10)

SHOULDER, ELBOW, WRIST = (np.array(p, dtype=float) for p in ((100, 337, 450), (158, 482, 450), (212, 630, 450)))
THIGH, KNEE, ANKLE = (np.array(p, dtype=float) for p in ((50, HIP, AXIS), (62, 846, AXIS), (68, 1048, AXIS)))
SOLE = 1114.0
# The boots and the hands beside the lamplighter's.
SHOE, HAND = 0.86, 0.76


def units(p):
    p = np.asarray(p, dtype=float)
    y = (p[..., 1] - HIP) * SIZE
    return np.stack([p[..., 0] * SIZE, HIPS[1] + np.where(y > 0, y * LEG, y), HIPS[2] + (p[..., 2] - AXIS) * SIZE], axis=-1)


HEAD_BASE = units([0.0, 262.0, 440.0])


def smaller(p):
    """A point of the head, in units, at the head's size."""
    return HEAD_BASE + (units(p) - HEAD_BASE) * HEAD_SIZE * [HEAD_BROAD, 1, 1]


def views():
    out = [Picture(f"menino_{v}.jpg") for v in ("frente", "perfil", "costas")]
    for view in out:
        # Asked for in its own pixels.
        view.k = 1.0
    return out


# --- Head ---


def features(x, y):
    """How far the mask comes forward here, over the plain section."""
    a = np.abs(x)
    out = along(NOSE, y) * np.exp(-(a / (6 + 6 * smooth(180, 212, y))) ** 2.4)
    out += 3 * bump(a, y, (36, 206), (14, 12))
    out += 2 * bump(a, y, (28, 158), (20, 5))
    out += 3 * bump(a, y, (0, 238), (30, 7))
    out -= 2 * bump(a, y, (0, 231), (36, 2))
    out += 3 * bump(a, y, (0, 257), (14, 8))
    # The holes, with his own eyes behind them.
    hole = np.hypot(a - EYES, y - EYE_HEIGHT) / EYE_HOLE
    out -= 3 * smooth(1.05, 0.88, hole)
    out += 2 * smooth(0.8, 0.0, hole)
    return out


def head(u, v):
    """As lamplighter.skin(): u round it from the nape (0.5 at the nose), v down it."""
    t = np.abs(2 * u - 1)
    side = np.where(u < 0.5, -1.0, 1.0)
    angle = np.pi * t ** 1.15
    low = along(JAW, np.degrees(angle))
    y = TOP + (low - TOP) * (0.4 * v + 0.6 * v ** 2)
    x, depth = ellipse(angle * side, crown(WIDTH, y, TOP), crown(FACE, y, TOP), crown(NAPE, y, TOP), 2.4)
    # Behind the mask's edge, his own cheek and jaw, nearer the bone.
    past = depth - along(RIM, y)
    x = x - side * np.minimum(SHELL, np.abs(x)) * smooth(0, 4, past) * smooth(150, 165, y)
    x = x * (1 - 0.18 * smooth(205, 232, y) * smooth(1.7, 2.6, angle))
    tuft = 1 + 0.07 * np.sin(y * 0.16 + depth * 0.1) + 0.05 * np.sin(y * 0.23 - depth * 0.13 + side)
    x = x + side * along(HAIR, y) * tuft * smooth(-3, 6, depth - along(HAIRLINE, y)) * np.sin(angle) ** 0.7
    facing = np.clip(np.cos(angle) * 2.5, 0, 1)
    return np.stack([x, y, depth - features(x, y) * facing], axis=-1)


def head_paint(p, n, front, profile, back):
    x, y, depth = p[..., 0], p[..., 1], p[..., 2]
    ahead, up = -n[..., 2], -n[..., 1]
    # The whole of each hole is the front's: from the side too, the same eyes.
    eyes = smooth(1.35, 1.1, np.hypot(np.abs(x) - EYES, y - EYE_HEIGHT) / EYE_HOLE) * (depth < 425)
    # And as much of the mask as faces ahead at all: its paint is one thing, and the
    # two pictures have the grin's corners and the cheeks at slightly other places.
    on_mask = smooth(2, -2, depth - along(RIM, y)) * smooth(122, 134, y)
    w_front = np.maximum(smooth(0.4 - 0.22 * on_mask, 0.6 - 0.22 * on_mask, ahead), eyes)
    # What is past the mask's edge is the profile's, even where it faces ahead.
    w_front = w_front * (1 - smooth(-2, 2, depth - along(RIM, y)) * smooth(122, 134, y))
    w_back = smooth(0.55, 0.8, -ahead)
    w_side = np.maximum(1 - w_front - w_back, 0)
    top = smooth(0.25, 0.75, up) * smooth(375, 400, depth)
    # At the temple the profile shows skin between the mask and the hair, which the
    # hair covers in the other two pictures.
    temple = (depth > along(RIM, y)) & (y > 112) & (y < 162)
    side = profile.paint(np.where(temple, np.maximum(depth, 436), depth), y + top * np.maximum(60 - np.abs(x), 0) * 0.6 + 3)
    # The scarf begins there in the back's picture.
    return (w_front[..., None] * front.paint(MIDDLE + x, np.maximum(y, 76)) + w_side[..., None] * side
            + w_back[..., None] * back.paint(MIDDLE - x, np.clip(y, 76, 221)))


def ear(r, a):
    """A point of the left ear's outer face: r from its middle, a round it."""
    s, t = r * np.cos(a), r * np.sin(a)
    dx, dy = EAR_SIZE[0] * s * (1 - 0.22 * t), EAR_SIZE[1] * t
    depth = EAR[0] + dx * np.cos(EAR_LEAN) - dy * np.sin(EAR_LEAN)
    y = EAR[1] + dy * np.cos(EAR_LEAN) + dx * np.sin(EAR_LEAN)
    out = 60 + 7 * s + 2 * np.exp(-((r - 0.82) / 0.16) ** 2) - 4 * np.exp(-(r / 0.45) ** 2)
    return np.stack([out, y, depth], axis=-1)


def add_head(fig, front, profile, back):
    u, v = np.meshgrid(np.linspace(0, 1, 105), np.linspace(0, 1, 85))
    grid = head(u, v)
    under = []
    for k in (0.93, 0.75, 0.45):
        ring = grid[-1].copy()
        ring[:, 0] *= k
        ring[:, 2] = 432 + (ring[:, 2] - 432) * k
        ring[:, 1] += (1 - k) * 5
        under.append(ring)
    grid = np.concatenate([grid, np.stack(under)])
    middle = np.array([0.0, 167.0, 432.0])
    fig.skin(smaller(grid), np.concatenate([u, u[:3]]), np.concatenate([v, np.ones((3, u.shape[1]))]), HEAD_RECT, {"head": 1.0}, smaller(middle))
    p = head(*texels(HEAD_RECT))
    x, y, depth = p[..., 0], p[..., 1], p[..., 2]
    paint = head_paint(p, man.normals(p, middle), front, profile, back)
    on_mask = smooth(2, -2, depth - along(RIM, y))[..., None]
    light = SKIN + (MASK - SKIN) * on_mask
    # The holes are the mask: their edge dark, and his face in shadow behind them. In
    # the pictures' own tones the game's few tones lost them, and it read as a face.
    ring = np.hypot(np.abs(x) - EYES, y - EYE_HEIGHT) / EYE_HOLE
    ahead = depth < 425
    edge = np.exp(-((ring - 1.0) / 0.13) ** 2) * ahead
    inside = smooth(1.0, 0.9, ring) * ahead
    light = light * (1 - 0.75 * edge - 0.2 * inside * (1 - edge))[..., None]
    fig.paint(HEAD_RECT, paint * light)

    # The lid drawn down across each eye inside its hole, in the tone of the skin
    # round the eye (see women.py, add_head). The lashes are a thick line with skin
    # under it: thin, at the hole's edge, they were lost, and the blink flashed two
    # blank ovals.
    t = (np.abs(x) - EYES) / 14
    high, foot = EYE_HEIGHT - 10 + 5 * t ** 2, EYE_HEIGHT + 9 - 4 * t ** 2
    share = smooth(1.0, 0.9, np.abs(t)) * smooth(-1, 0.3, y - high) * smooth(1, 0, y - foot) * ahead
    down = np.clip((y - high) / np.maximum(foot - high, 1), 0, 1)[..., None]
    skin = paint[(share < 0.05) & (ring < 0.78) & ahead].mean(axis=0)
    lash = smooth(0.46, 0.54, down) * smooth(0.86, 0.78, down)
    lid = skin * (0.94 + 0.12 * down) * (1 - 0.85 * lash)
    fig.shut = (paint + (lid - paint) * share[..., None]) * light

    a, q = np.meshgrid(np.linspace(0, 2 * np.pi, 25), np.linspace(0, 1, 7))
    face = ear(q, a)
    behind = face.copy()
    behind[..., 0] -= 4 * (1 - q ** 6) + 0.6
    eu, ev = 0.5 + 0.48 * q * np.cos(a), 0.5 + 0.48 * q * np.sin(a)
    for side in (1, -1):
        for part, away in ((face, 35.0), (behind, 95.0)):
            grid = part.copy()
            grid[..., 0] *= side
            fig.skin(smaller(grid), eu, ev, EAR_RECT, {"head": 1.0}, smaller(np.array([away * side, EAR[1], EAR[0]])))
    tu, tv = texels(EAR_RECT)
    s, t = (tu - 0.5) / 0.48, (tv - 0.5) / 0.48
    e = ear(np.minimum(np.hypot(s, t), 0.86), np.arctan2(t, s))
    fig.paint(EAR_RECT, profile.paint(e[..., 2], e[..., 1]), SKIN)

    def neck(u, v):
        a = 2 * np.pi * u
        return np.stack([32 * np.sin(a), 222 + 80 * v, 440 + 6 * v - 32 * np.cos(a)], axis=-1)
    u, v = np.meshgrid(np.linspace(0, 1, 25), np.linspace(0, 1, 7))
    fig.skin(units(neck(u, v)), u, v, NECK_RECT, {"neck": 1 - 0.6 * v, "chest": 0.6 * v}, units([0.0, 262.0, 443.0]))
    p = neck(*texels(NECK_RECT))
    fig.paint(NECK_RECT, profile.paint(np.clip(p[..., 2], 430, 455), 222 + (p[..., 1] - 222) * 0.4), SKIN * 0.85)


# --- Scarf ---


def scarf(u, v):
    """Its turns round the neck, closed: u from the nape, v from inside the top
    down over the outside and in again under it. Lower in front."""
    angle = 2 * np.pi * u - np.pi
    ahead = (1 + np.cos(angle)) / 2
    top, foot = 230 + 48 * ahead ** 2, 298 + 46 * ahead ** 2
    y = top + (foot - top) * (0.5 - 0.5 * np.cos(np.pi * v))
    out = np.sin(np.pi * v) ** 0.55
    out = out * (0.8 + 0.2 * smooth(0.15, 0.6, v)) * (1 + 0.05 * np.sin(v * 21 + 1.4 * np.sin(angle)))
    wide = 38 + 48 * out
    face, rear = 414 - 44 * out, 470 + 60 * out
    x, depth = ellipse(angle, wide, face, rear, 2.1)
    return np.stack([x, y, depth], axis=-1), angle


def add_scarf(fig, front, profile, back):
    u, v = np.meshgrid(np.linspace(0, 1, 57), np.linspace(0, 1, 25))
    p, _ = scarf(u, v)
    fig.skin(units(p), u, v, SCARF_RECT, {"chest": 0.7, "neck": 0.3}, units(np.stack([0 * v, p[..., 1], 0 * v + 443], axis=-1)))
    p, angle = scarf(*texels(SCARF_RECT))
    x, y, depth = p[..., 0], p[..., 1], p[..., 2]
    w_front, w_back = smooth(0.1, 0.5, np.cos(angle)), smooth(0.1, 0.5, -np.cos(angle))
    # Ahead of this stretch, or higher, the profile has his bare neck: the same wool,
    # folded over, goes all the way.
    flank = profile.paint(464 + np.abs((depth - 430) % 68 - 34), 279 + np.abs((y - 255) % 48 - 24))
    # In front the chin hides its upper turns: what shows of it, over the whole height.
    seen = np.clip((y - 276) / 66, 0, 1)
    high = 290 - np.minimum(np.abs(x), 70) * 0.55
    fig.paint(SCARF_RECT, front.paint(MIDDLE + x, high + (328 - high) * seen) * w_front[..., None]
              + back.paint(MIDDLE - x * 0.8, np.clip(y, 242, 292)) * w_back[..., None]
              + flank * (1 - w_front - w_back)[..., None], CLOTH)

    # The end that hangs on his left.
    def end(u, v):
        a = 2 * np.pi * u - np.pi
        half = along({0: 20, 0.2: 25, 0.7: 27, 1: 24}, v)
        y = 312 + 132 * v + 5 * smooth(0.85, 1, v) * np.sin(u * 60)
        depth = along(TORSO_FACE, y) - 4 + 8 * (1 - smooth(0, 0.15, v))
        thick = 6 * np.sqrt(np.clip(1 - smooth(0.9, 1.1, v), 0, 1))
        return np.stack([40 + half * np.sin(a) + 3 * v, y, depth - thick * np.cos(a)], axis=-1)
    u, v = np.meshgrid(np.linspace(0, 1, 21), np.linspace(0, 1, 17))
    p = end(u, v)
    fig.skin(units(p), u, v, SCARF_END_RECT, {"chest": 1.0}, units(np.stack([0 * v + 41, p[..., 1], along(TORSO_FACE, p[..., 1])], axis=-1)))
    p = end(*texels(SCARF_END_RECT))
    fig.paint(SCARF_END_RECT, front.paint(MIDDLE + np.clip(p[..., 0], 20, 60), np.minimum(p[..., 1], 432)), CLOTH)


# --- Coat ---

TORSO_WIDTH = {285: 56, 300: 84, 318: 106, 336: 116, 370: 119, 520: 119, 600: 126, 690: 132}
TORSO_FACE = {285: 402, 300: 390, 320: 379, 345: 373, 400: 371, 500: 373, 600: 373, 690: 376}
TORSO_BACK = {285: 490, 300: 502, 320: 514, 350: 522, 450: 522, 560: 514, 690: 518}
HEM = 868.0
SKIRT_WIDTH = {570: 125, 620: 138, 700: 144, 780: 151, 868: 159}
# The coat's edges over the shirt and the trousers, on his right and on his left.
EDGE_RIGHT, EDGE_LEFT = -58, 34


def torso(u, v):
    y = 285 + 405 * v
    angle = 2 * np.pi * u - np.pi
    x, depth = ellipse(angle, along(TORSO_WIDTH, y), along(TORSO_FACE, y), along(TORSO_BACK, y), 2.4)
    # The shirt lies under the coat's edges.
    inside = smooth(EDGE_RIGHT - 3, EDGE_RIGHT + 4, x) * smooth(EDGE_LEFT + 3, EDGE_LEFT - 4, x)
    return np.stack([x, y, depth + 7 * inside * smooth(350, 430, y) * (np.cos(angle) > 0)], axis=-1)


def skirt(u, v):
    """The coat below the waist: open in front, u from its right edge round the
    back to its left one."""
    # He sits on the back of it, which ends short of the bench's edge.
    round_it = np.abs(2 * u - 1)
    y = 570 + (HEM - 95 * smooth(0.55, 0.35, round_it) - 570) * v
    wide = along(SKIRT_WIDTH, y)
    face, rear = along({570: 368, 655: 376, 760: 390, 868: 397}, y), along({570: 520, 868: 530}, y)
    gap = along({570: 0.34, 868: 0.4}, y)
    angle = gap + (2 * np.pi - 2 * gap) * u
    x, depth = ellipse(-angle, wide, face, rear, 2.4)
    fold = 5 * v * np.sin(angle * 9 + 0.6)
    y = y + 6 * smooth(0.9, 1, v) * np.sin(angle * 13)
    return np.stack([x + fold * np.sin(-angle), y, depth - fold * np.cos(angle)], axis=-1)


def collar(u, v):
    """The coat's collar and lapels, turned over, from behind the neck."""
    angle = 0.5 + (2 * np.pi - 1.0) * u
    ahead = (1 + np.cos(angle)) / 2
    top = np.stack([-(62 + 6 * ahead) * np.sin(angle), 282 + 22 * ahead, 446 - np.where(np.cos(angle) > 0, 66, 52) * np.cos(angle)], axis=-1)
    low = np.stack([-(98 + 16 * ahead) * np.sin(angle), 318 + 62 * ahead ** 2, 446 - 82 * np.cos(angle)], axis=-1)
    return top + (low - top) * v[..., None] - np.sin(np.pi * v)[..., None] * np.array([0.0, 4.0, 0.0])


def add_coat(fig, front, back):
    u, v = np.meshgrid(np.linspace(0, 1, 65), np.linspace(0, 1, 41))
    p = torso(u, v)
    y = p[..., 1]
    chest, spine = 1 - smooth(430, 500, y), 1 - smooth(550, 620, y)
    fig.skin(units(p), u, v, TORSO_RECT, {"chest": chest, "spine": spine - chest + 1e-6, "hips": 1 - spine + 1e-6},
             units(np.stack([0 * y, y, 0 * y + AXIS], axis=-1)))
    p = torso(*texels(TORSO_RECT))
    edge = along(TORSO_WIDTH, p[..., 1]) - 12
    x = np.clip(p[..., 0], -edge, edge)
    ahead = smooth(-0.15, 0.15, (AXIS - p[..., 2]) / 80)[..., None]
    fig.paint(TORSO_RECT, front.paint(MIDDLE + x, np.maximum(p[..., 1], 305)) * ahead
              + back.paint(MIDDLE - x, np.maximum(p[..., 1], 306)) * (1 - ahead), CLOTH)

    u, v = np.meshgrid(np.linspace(0, 1, 73), np.linspace(0, 1, 27))
    p = units(skirt(u, v))
    knee = units(KNEE)[1]
    left = smooth(-45, 45, p[..., 0])
    leg, shin = smooth(HIPS[1] - 110, HIPS[1] + 70, p[..., 1]), smooth(knee - 110, knee + 30, p[..., 1])
    weights = {"hips": 1 - leg + 1e-6}
    for name, half in (("L", left), ("R", 1 - left)):
        weights[f"thigh.{name}"] = half * leg * (1 - shin)
        weights[f"shin.{name}"] = half * leg * shin
    fig.skin(p, u, v, SKIRT_RECT, weights, np.stack([0 * v, p[..., 1], 0 * v + HIPS[2]], axis=-1))
    p = skirt(*texels(SKIRT_RECT))
    x, row = p[..., 0], np.minimum(p[..., 1], 848)
    limit = along(SKIRT_WIDTH, p[..., 1]) - 10
    seen = np.clip(x, -limit, limit)
    ahead = smooth(-0.2, 0.2, (AXIS - p[..., 2]) / 80)[..., None]
    # Each front panel starts past its own edge.
    panel = np.where(x < 0, np.minimum(seen, EDGE_RIGHT - 6), np.maximum(seen, EDGE_LEFT + 16))
    fig.paint(SKIRT_RECT, front.paint(MIDDLE + panel, row) * ahead + back.paint(MIDDLE - seen, row) * (1 - ahead), CLOTH)

    u, v = np.meshgrid(np.linspace(0, 1, 41), np.linspace(0, 1, 7))
    fig.skin(units(collar(u, v)), u, v, COLLAR_RECT, {"chest": 1.0}, units([0.0, 370.0, AXIS]))
    p = collar(*texels(COLLAR_RECT))
    ahead = smooth(-0.1, 0.3, (AXIS - p[..., 2]) / 80)[..., None]
    x = np.sign(p[..., 0]) * np.clip(np.abs(p[..., 0]), 74, 108)
    fig.paint(COLLAR_RECT, front.paint(MIDDLE + x, np.clip(p[..., 1], 312, 390)) * ahead
              + back.paint(MIDDLE - p[..., 0], np.clip(p[..., 1], 306, 330)) * (1 - ahead), CLOTH)


# --- Limbs ---


def limb_paint(p, middle, front, back, high=None):
    """Front and back pictures over a limb, never reaching its outline. high: above
    it the coat hides the limb, and the cloth below is folded over."""
    x, y = (middle[..., k] + (p[..., k] - middle[..., k]) * 0.8 for k in (0, 1))
    if high is not None:
        y = np.where(y < high, high + np.abs((high - y + 75) % 150 - 75), y)
    ahead = smooth(-0.25, 0.25, (middle[..., 2] - p[..., 2]) / np.maximum(np.linalg.norm(p - middle, axis=-1), 1e-6))[..., None]
    return front.paint(MIDDLE + x, y) * ahead + back.paint(MIDDLE - x, y) * (1 - ahead)


def add_limbs(fig, front, profile, back):
    elbow, wrist = units(ELBOW), units(WRIST)
    for side, name in ((1, "L"), (-1, "R")):
        m = np.array([side, 1, 1])
        end = ELBOW + (WRIST - ELBOW) * 0.93
        at = tube(np.array([SHOULDER + [-40, -2, 0], SHOULDER, ELBOW, end, ELBOW + (WRIST - ELBOW) * 0.84]) * m,
                  {0: 3, 0.03: 12, 0.11: 23, 0.18: 29, 0.3: 34, 0.5: 34, 0.7: 33, 0.72: 40, 0.92: 41, 0.945: 37, 1: 22})
        u, v = np.meshgrid(np.linspace(0, 1, 21), np.unique(np.concatenate([np.linspace(0, 1, 25), [0.03, 0.7, 0.72, 0.92, 0.945]])))
        p, middle = at(u, v)
        rect = man.SLEEVE_RECTS[name]
        bent = smooth(0.42, 0.58, v)
        chest = 1 - smooth(0.04, 0.24, v)
        fig.skin(units(p), u, v, rect, {"chest": chest, f"upperarm.{name}": (1 - chest) * (1 - bent), f"forearm.{name}": bent}, units(middle))
        fig.paint(rect, limb_paint(*at(*texels(rect)), front, back), CLOTH)

        at = tube(np.array([THIGH + [0, -20, 0], KNEE, ANKLE + [0, 8, 0]]) * m, {0: 50, 0.3: 48, 0.5: 42, 0.75: 38, 0.92: 41, 1: 36})
        u, v = np.meshgrid(np.linspace(0, 1, 21), np.linspace(0, 1, 27))
        p, middle = at(u, v)
        rect = man.LEG_RECTS[name]
        bent = smooth(KNEE[1] - 32, KNEE[1] + 32, p[..., 1])
        fig.skin(units(p), u, v, rect, {f"thigh.{name}": 1 - bent, f"shin.{name}": bent}, units(middle))
        fig.paint(rect, limb_paint(*at(*texels(rect)), front, back, 900), CLOTH)

        man.add_shoe(fig, side, name, units(ANKLE), units([0.0, SOLE, 0.0])[1], SHOE)
        man.add_glove(fig, side, name, elbow, wrist, HAND)
    # One boot and one hand, painted once, from the near ones of the profile.
    u, v = texels(man.SHOE_RECT)
    fig.paint(man.SHOE_RECT, profile.paint(417 + 116 * u, 1120 - (1 - v) * along({0: 14, 0.1: 27, 0.25: 38, 0.4: 50, 0.5: 56, 1: 60}, u)), CLOTH)
    u, v = texels(man.GLOVE_RECT)
    fig.paint(man.GLOVE_RECT, profile.paint(506 + 34 * u, 650 + 50 * v), SKIN)


# --- How he sits ---


def arms(name, s, at, turns, head):
    """Both hands against the coat, at its edges, as at the door. Any further ahead
    they float before it: seen from the side, the gap shows."""
    wrist = Vector((s * 0.112, 0.084, 0.668))
    return wrist, Vector((s * 0.9, -0.3, -0.35)), (-s * 0.1, 0.3, 0.95), (Vector((-s * 0.95, -0.02, -0.3)), (0.0, 0.2, 0.97))


def joints():
    j = {"hips": [0, HIP, AXIS], "spine": [0, 560, AXIS], "chest": [0, 450, AXIS], "neck": [0, 292, 445], "pivot": [0, 238, 437],
         "shoulder": SHOULDER, "elbow": ELBOW, "wrist": WRIST, "thigh": THIGH, "knee": KNEE, "ankle": ANKLE}
    return {k: units(p) for k, p in j.items()} | {"sole": units([0.0, SOLE, 0.0])[1]}


def main():
    c.reset_scene()
    front, profile, back = views()
    fig = Figure()
    add_head(fig, front, profile, back)
    add_scarf(fig, front, profile, back)
    add_coat(fig, front, back)
    add_limbs(fig, front, profile, back)
    return man.export_figure(fig, "masked_boy", joints(), units([0.0, TOP, 0.0])[1], arms, None, 7)


if __name__ == "__main__":
    main()
