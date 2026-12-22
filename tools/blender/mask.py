# The mask tied to the carousel of the trial stretch (card #153): it was a flat
# picture that always faced the player and touched nothing, so it floated.
# The painting of the find (arte/itens/originais/achado_mascara_mundo.jpg) is laid
# over a relief of its own: the face there looks a little aside, so each row of it is
# opened from its middle line, read by eye on the painting.
#
# mask.glb: three pieces on the pole, whose axis is the game's Y at the origin:
#   Mask, what the hook takes; its middle is at the origin's height;
#   Straps, from its temples round the pole, gone with it;
#   Knots, the rope wound on the pole over and under it, which stay there.
# mask_albedo.png: the face, and under it a band of rope and one of bare inside.
# Left out on purpose: the cords of the painting (the straps are them) and the eyes as
# holes, which on the turning mask would show the lit wood behind and not the dark.
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python tools/blender/mask.py [-- <output folder>]
import math
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402

SOURCE = os.path.join(c.ROOT, "arte", "itens", "originais", "achado_mascara_mundo.jpg")
# The measures of the painting below are in this many pixels to its side.
SIDE = 1932.0
TOP, FOOT = 152.0, 1782.0
# The middle line of the face (y, x), and where the cords hide the edge of it.
MIDDLE = [(152, 960), (500, 850), (850, 808), (1090, 770), (1380, 850), (1782, 890)]
CORDS = (740.0, 960.0)
# The find's height in metres, as content/finds/find_mask.tres has it.
HEIGHT = 0.5704
WIDTH = 0.43
DEPTH = 0.15
# From the pole's axis to the rim of the mask.
OFF_POLE = 0.045
POLE = 0.04
ROPE = 0.018
ACROSS, DOWN = 28, 40
# The texture, and the bands of it under the face.
TEXTURE = (128, 176)
FACE_ROWS = 160
ROPE_TONES = ((0.58, 0.45, 0.32), (0.27, 0.20, 0.14))
INSIDE = (0.09, 0.065, 0.045)


def read_painting():
    image = bpy.data.images.load(SOURCE)
    w, h = image.size
    px = np.empty(w * h * 4, dtype=np.float32)
    image.pixels.foreach_get(px)
    return px.reshape(h, w, 4)[::-1, :, :3]


def is_ground(rgb):
    """The flat green the painting is laid on, and its fringe."""
    return (rgb[..., 1] > rgb[..., 0] * 1.25) & (rgb[..., 1] > rgb[..., 2] * 1.25) & (rgb[..., 1] > 0.25)


def middle_of(y):
    return np.interp(y, [p[0] for p in MIDDLE], [p[1] for p in MIDDLE])


def edges(painting):
    """For each row of the grid, how far the face goes to each side."""
    scale = painting.shape[0] / SIDE
    empty = is_ground(painting)
    rows = np.linspace(TOP + 8, FOOT - 8, DOWN + 1)
    sides = []
    for y in rows:
        row = empty[int(y * scale)]
        at = int(middle_of(y) * scale)
        left = at - np.argmax(row[at::-1])
        right = at + np.argmax(row[at:])
        # Inside the painted outline.
        sides.append((left / scale + 10, right / scale - 10))
    sides = np.array(sides)
    free = (rows < CORDS[0]) | (rows > CORDS[1])
    for side in (0, 1):
        sides[:, side] = np.interp(rows, rows[free], sides[free, side])
    return rows, sides


def bump(x, y, at_x, at_y, wide, tall):
    return math.exp(-((x - at_x) / wide) ** 2 - ((y - at_y) / tall) ** 2)


def relief(x, v):
    """What stands out of the plain shell, in metres: x from -1 to 1 across the
    face and v from 0 at its top to 1 at its chin."""
    out = 0.030 * bump(x, v, 0.0, 0.50, 0.13, 0.12) + 0.045 * bump(x, v, 0.0, 0.59, 0.17, 0.06)
    for side in (-1, 1):
        out -= 0.030 * bump(x, v, 0.46 * side, 0.41, 0.22, 0.06)
        out += 0.012 * bump(x, v, 0.45 * side, 0.29, 0.30, 0.04)
        out += 0.018 * bump(x, v, 0.52 * side, 0.56, 0.20, 0.08)
    out += 0.012 * bump(x, v, 0.0, 0.76, 0.45, 0.06) + 0.020 * bump(x, v, 0.0, 0.94, 0.25, 0.06)
    return out


def mesh_of(name, verts, faces, uvs):
    """uvs has one for each vertex, with its origin at the texture's foot."""
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([c.G(*v) for v in verts], [], faces)
    layer = mesh.uv_layers.new(name="UV")
    for loop in mesh.loops:
        layer.data[loop.index].uv = uvs[loop.vertex_index]
    for face in mesh.polygons:
        face.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def band(row):
    """The texture's v at this pixel row, counted from its top."""
    return 1.0 - row / TEXTURE[1]


def face(rows, sides, box):
    verts, uvs, faces = [], [], []
    widest = max(right - left for left, right in sides)
    for row, (y, (left, right)) in enumerate(zip(rows, sides)):
        v = row / DOWN
        wide = (right - left) / widest
        # The chin and the brow go back toward the rim.
        curl = math.sqrt(max(1.0 - (abs(2 * v - 1) ** 2.6) * 0.75, 0.0))
        for column in range(ACROSS + 1):
            x = 2 * column / ACROSS - 1
            turn = x * math.radians(82)
            middle = middle_of(y)
            seen = middle + x * (right - middle if x > 0 else middle - left)
            verts.append((
                math.sin(turn) / math.sin(math.radians(82)) * WIDTH * 0.5 * wide,
                (0.5 - v) * HEIGHT,
                OFF_POLE + DEPTH * math.cos(turn) * curl + relief(x, v) * math.cos(turn)))
            uvs.append(((seen - box[0]) / (box[1] - box[0]), band((y - TOP) / (FOOT - TOP) * FACE_ROWS)))
    front = len(verts)
    for x, y, z in list(verts):
        verts.append((x * 0.95, y * 0.96, max(z - 0.022, OFF_POLE - 0.004)))
        uvs.append((0.5, band(FACE_ROWS + 12)))
    line = ACROSS + 1
    for row in range(DOWN):
        for column in range(ACROSS):
            a = row * line + column
            quad = (a, a + line, a + line + 1, a + 1)
            faces.append(quad)
            faces.append(tuple(front + i for i in reversed(quad)))
    rim = [i for i in range(line)] + [r * line + ACROSS for r in range(1, DOWN + 1)]
    rim += [DOWN * line + i for i in range(ACROSS - 1, -1, -1)] + [r * line for r in range(DOWN - 1, 0, -1)]
    for a, b in zip(rim, rim[1:] + rim[:1]):
        faces.append((a, b, front + b, front + a))
    return mesh_of("Mask", verts, faces, uvs)


def rope(paths):
    """Tubes along lists of points, with the band of rope twisted round them."""
    verts, uvs, faces = [], [], []
    around = 6
    for points in paths:
        points = np.array(points, dtype=float)
        first, gone = len(verts), 0.0
        for index, point in enumerate(points):
            ahead = points[min(index + 1, len(points) - 1)] - points[max(index - 1, 0)]
            ahead /= np.linalg.norm(ahead)
            side = np.cross(ahead, (0.0, 1.0, 0.0) if abs(ahead[1]) < 0.9 else (1.0, 0.0, 0.0))
            side /= np.linalg.norm(side)
            up = np.cross(side, ahead)
            gone += np.linalg.norm(point - points[max(index - 1, 0)])
            for step in range(around + 1):
                turn = math.tau * step / around
                verts.append(tuple(point + ROPE * (math.cos(turn) * side + math.sin(turn) * up)))
                uvs.append((gone * 4.0 + step / around * 0.125, band(FACE_ROWS + 1 + 6 * step / around)))
        for index in range(len(points) - 1):
            for step in range(around):
                a = first + index * (around + 1) + step
                faces.append((a, a + 1, a + around + 2, a + around + 1))
    return verts, faces, uvs


def wound(height, turns, start=0.0, rise=0.024):
    """Rope round the pole, from this height up."""
    points = []
    for step in range(int(turns * 14) + 1):
        turn = start + math.tau * step / 14
        points.append((math.sin(turn) * (POLE + ROPE), height + rise * step / 14, math.cos(turn) * (POLE + ROPE)))
    return points


def straps():
    paths = []
    for side in (-1, 1):
        temple = np.array((side * WIDTH * 0.47, 0.07, OFF_POLE + 0.03))
        behind = np.array((side * (POLE + ROPE), 0.05, -0.01))
        paths.append([temple + (behind - temple) * t for t in np.linspace(0, 1, 6)])
    # From the brow and from the chin to the knots: what is seen from the front.
    for brow in (-0.05, 0.05):
        start, end = np.array((brow, HEIGHT * 0.46, OFF_POLE + 0.08)), np.array((brow * 0.7, HEIGHT * 0.5 + 0.075, POLE + ROPE))
        paths.append([start + (end - start) * t for t in np.linspace(0, 1, 5)])
    paths.append(wound(0.03, 2.0, math.pi))
    return paths


def knots():
    paths = [wound(HEIGHT * 0.5 + 0.045, 4.0), wound(-HEIGHT * 0.5 - 0.10, 3.0)]
    # The ends of it, left hanging.
    for side, drop in ((-1, 0.20), (1, 0.13)):
        top = np.array((side * 0.045, -HEIGHT * 0.5 - 0.07, 0.03))
        paths.append([top + np.array((side * 0.035 * math.sin(t * 2.2), -drop * t, 0.02 * t)) for t in np.linspace(0, 1, 6)])
    return paths


def paint(painting, box, path):
    """The face reduced by the mean of each square, and the two bands under it."""
    scale = painting.shape[0] / SIDE
    wide, tall = TEXTURE
    out = np.zeros((tall, wide, 4), np.float32)
    out[..., 3] = 1.0
    ground = is_ground(painting)
    for row in range(FACE_ROWS):
        y0 = int((TOP + (FOOT - TOP) * row / FACE_ROWS) * scale)
        y1 = int((TOP + (FOOT - TOP) * (row + 1) / FACE_ROWS) * scale)
        for column in range(wide):
            x0 = int((box[0] + (box[1] - box[0]) * column / wide) * scale)
            x1 = int((box[0] + (box[1] - box[0]) * (column + 1) / wide) * scale)
            square, empty = painting[y0:y1, x0:x1].reshape(-1, 3), ground[y0:y1, x0:x1].ravel()
            out[row, column, :3] = square[~empty].mean(axis=0) if (~empty).any() else INSIDE
    for row in range(FACE_ROWS, FACE_ROWS + 8):
        for column in range(wide):
            out[row, column, :3] = ROPE_TONES[((column + row) // 4) % 2]
    out[FACE_ROWS + 8:, :, :3] = INSIDE
    image = bpy.data.images.new("mask_albedo", wide, tall)
    image.pixels.foreach_set(out[::-1].ravel())
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    folder = os.path.abspath(args[0]) if args else os.path.join(c.ROOT, "assets", "graphics", "trial")
    c.reset_scene()
    painting = read_painting()
    rows, sides = edges(painting)
    box = (sides[:, 0].min() - 12, sides[:, 1].max() + 12)
    paint(painting, box, os.path.join(folder, "mask_albedo.png"))
    pieces = [face(rows, sides, box), mesh_of("Straps", *rope(straps())), mesh_of("Knots", *rope(knots()))]
    c.export_pieces(pieces, os.path.join(folder, "mask.glb"))


main()
