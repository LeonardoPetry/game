# The lamplighter's head (card #126): the test of whether a visitor modelled by
# script holds up from close, before any body is made. No generator of models:
# the shape comes from the outlines of three pictures of him at the same height
# (arte/visitantes/originais/), and their paint is laid over it.
#
# How it is built:
#   1. the head is a skin round a vertical axis. At each height, the front's
#      picture gives how wide it is and the profile's how far the face and the
#      nape go; what is between them is a rounded section, which no picture shows;
#   2. the features (nose, sockets, brows, lips, cheekbones) are pushed out of or
#      into that skin, at the places measured on the pictures;
#   3. each texel of the skin knows its point and its normal, so it takes the
#      paint of the picture that faces it most, blended where two do.
#
# Everything is measured in units of the pictures at 1659 px wide: x from the
# middle of the face, y down from the top, depth as the profile's x (the face
# looks to smaller depths). In the game he looks at -Z, his left is -X, and the
# origin is where the neck meets the head, the point it turns on.
#
# Left out on purpose: the body, the skeleton, the closed eyes and the hair as
# strands: these wait for the head to be approved.
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/lamplighter.py [-- <output folder>]
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402
from art_pipeline import retexture  # noqa: E402

SOURCES = os.path.join(c.ROOT, "arte", "visitantes", "originais")
PICTURE_WIDTH = 1659.0
MIDDLE = 830.0
SCALE = 0.00085
# The pictures are lit already, and the lantern lights them again: at their own
# brightness the skin went whole to the palette's lightest tone beside it.
EXPOSURE = 0.58
PIVOT = (0.0, 440.0, 832.0)
COLUMNS, RINGS = 88, 72
TEXTURE = (512, 384)
# Share of the texture's height for the head; the rest is the ears and the neck.
HEAD_SHARE = 0.75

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
    x = x + side * along(HAIR, y) * tuft * smooth(-3, 9, depth - along(HAIRLINE, y)) * np.abs(np.sin(angle)) ** 0.7
    facing = np.clip(np.cos(angle) * 2.5, 0, 1)
    return np.stack([x, y, depth - features(x, y) * facing], axis=-1)


def normals(p):
    du = np.gradient(p, axis=1)
    dv = np.gradient(p, axis=0)
    n = np.cross(du, dv)
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)
    # Outward: away from the middle of the head.
    out = p - np.array([0.0, 340.0, 830.0])
    return n * np.where(np.sum(n * out, axis=(0, 1, 2)) < 0, -1.0, 1.0)


class Picture:
    """One of the pictures, its green cut away: a point asked for past the
    figure's edge gives the paint just inside it, clear of the black outline."""
    INSET = 7

    def __init__(self, name):
        image = bpy.data.images.load(os.path.join(SOURCES, name))
        self.rgb = c.pixels(image)[::-1].astype(np.float64)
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


def to_game(p):
    """Units of the pictures to metres of the game, from the pivot."""
    x, y, depth = p[..., 0], p[..., 1], p[..., 2]
    return np.stack([-(x - PIVOT[0]), PIVOT[1] - y, depth - PIVOT[2]], axis=-1) * SCALE


def sheet(points, uvs, faces, verts, uv_out, wrap_faces=False):
    """Adds a grid of points as quads, with its UVs."""
    rows, cols = points.shape[:2]
    base = len(verts)
    verts.extend(points.reshape(-1, 3))
    uv_out.extend(uvs.reshape(-1, 2))
    for i in range(rows - 1):
        for j in range(cols - 1):
            q = (base + i * cols + j, base + (i + 1) * cols + j, base + (i + 1) * cols + j + 1, base + i * cols + j + 1)
            faces.append(q[::-1] if wrap_faces else q)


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


def main():
    c.reset_scene()
    front, profile, back = (Picture(f"acendedor_{v}.jpg") for v in ("frente", "perfil", "costas"))
    verts, uvs, faces = [], [], []

    # The head, closed under the jaw toward the neck.
    u, v = np.meshgrid(np.linspace(0, 1, COLUMNS + 1), np.linspace(0, 1, RINGS + 1))
    head = skin(u, v)
    under = []
    for k in (0.93, 0.75, 0.45):
        ring = head[-1].copy()
        ring[:, 0] *= k
        ring[:, 2] = PIVOT[2] + (ring[:, 2] - PIVOT[2]) * k
        ring[:, 1] += (1 - k) * 8
        under.append(ring)
    grid = np.concatenate([head, np.stack(under)])
    gv = np.concatenate([v, np.ones((3, COLUMNS + 1)) * 0.995]) * HEAD_SHARE
    sheet(to_game(grid), np.stack([u[0][None].repeat(len(grid), 0), 1 - gv], axis=-1), faces, verts, uvs)

    # The neck, leaning forward as the profile's does.
    na, nh = np.meshgrid(np.linspace(0, 2 * np.pi, 25), np.linspace(0, 1, 6))
    middle = 838 + 12 * nh
    neck = np.stack([60 * np.sin(na), 430 + 130 * nh, middle - 60 * np.cos(na)], axis=-1)
    neck_uv = np.stack([0.5 + 0.48 * na / (2 * np.pi), (1 - HEAD_SHARE) * (0.95 - 0.9 * nh)], axis=-1)
    sheet(to_game(neck), neck_uv, faces, verts, uvs, True)

    # The ears, the right one mirrored, each with its back.
    ea, er = np.meshgrid(np.linspace(0, 2 * np.pi, 25), np.linspace(0, 1, 7))
    face = ear(er, ea)
    behind = face.copy()
    behind[..., 0] -= 7 * (1 - er ** 6) + 1
    ear_uv = np.stack([0.125 + 0.115 * er * np.cos(ea), (1 - HEAD_SHARE) * (0.5 - 0.47 * er * np.sin(ea))], axis=-1)
    for side in (1, -1):
        for part, turned in ((face, False), (behind, True)):
            q = part.copy()
            q[..., 0] *= side
            sheet(to_game(q), ear_uv, faces, verts, uvs, turned == (side == 1))

    # The texture, each texel painted from its own point.
    w, h = TEXTURE
    rows = int(h * HEAD_SHARE)
    tu, tv = np.meshgrid((np.arange(w) + 0.5) / w, (np.arange(rows) + 0.5) / rows)
    p = skin(tu, tv, 0.0)
    canvas = np.zeros((h, w, 3))
    canvas[:rows] = paint_of(p, normals(p), front, profile, back)
    low = h - rows
    ex, ey = np.meshgrid((np.arange(w // 4) + 0.5) / w, (np.arange(low) + 0.5) / low)
    s, t = (ex - 0.125) / 0.115, (ey - 0.5) / 0.47
    e = ear(np.minimum(np.hypot(s, t), 0.93), np.arctan2(t, s))
    canvas[rows:, :w // 4] = profile.paint(e[..., 2], along(PROFILE_HEIGHT, e[..., 1]))
    # The neck shows skin only between the collars: that strip's tones, all round.
    nx, ny = np.meshgrid(np.linspace(-14, 14, 29), np.linspace(506, 530, low))
    canvas[rows:, w // 2:] = front.paint(MIDDLE + nx, ny).mean(axis=1, keepdims=True)

    folder = c.sys.argv[c.sys.argv.index("--") + 1] if "--" in c.sys.argv else os.path.join(
        c.ROOT, "assets", "graphics", "visitors")
    os.makedirs(folder, exist_ok=True)
    out = bpy.data.images.new("lamplighter_albedo", w, h)
    rgba = np.concatenate([canvas[::-1] * EXPOSURE / 255, np.ones((h, w, 1))], axis=-1).astype(np.float32)
    out.pixels.foreach_set(rgba.ravel())
    out.filepath_raw = os.path.join(folder, "lamplighter_albedo.png")
    out.file_format = "PNG"
    out.save()

    mesh = bpy.data.meshes.new("Head")
    points = np.array(verts)
    mesh.from_pydata([tuple(c.G(*q)) for q in points], [], faces)
    layer = mesh.uv_layers.new(name="UVMap").data
    for loop in mesh.loops:
        layer[loop.index].uv = uvs[loop.vertex_index]
    for poly in mesh.polygons:
        poly.use_smooth = True
    mesh.update()
    obj = bpy.data.objects.new("Head", mesh)
    bpy.context.scene.collection.objects.link(obj)
    mat = bpy.data.materials.new("lamplighter")
    mat.use_nodes = True
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = out
    tex.interpolation = "Closest"
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.85
    mesh.materials.append(mat)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(folder, "lamplighter_head.glb"), export_format="GLB",
                              use_selection=True, export_image_format="NONE")
    print(f"MODEL lamplighter_head.glb tris={sum(len(q.vertices) - 2 for q in mesh.polygons)}")
    return obj


if __name__ == "__main__":
    main()
