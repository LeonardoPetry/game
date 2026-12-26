# What the visitors' bodies share (cards #126 and #213): the pictures they were made
# from, the pieces they carry, the skeleton the game moves by name, the seated pose
# and the export. tripo_body.py builds each body with it, and props.py and
# gravedigger.py what some of them bring.
#
# Pieces are measured in units of the pictures at 1659 px wide: x from the middle of
# the face, y down from the top, depth growing away from where the figure looks. In
# the game it looks at -Z, its left is -X, and the origin is on the floor, under its
# hips.
#
# Left out on purpose: the breath and the turn of the head, which the game does
# (game/carriage/seated_rider.gd moves the bones).
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402
from art_pipeline import retexture  # noqa: E402

SOURCES = os.path.join(c.ROOT, "arte", "visitantes", "originais")
PICTURE_WIDTH = 1659.0
MIDDLE = 830.0
# Metres per unit. The figure of the pictures has a big head for its body: at this
# size the head is between a real one's and the portrait's at the door, and seated
# he does not tower over the player, whose eyes are low (CabinWalker).
SCALE = 0.0007
# The bench's seat (tools/blender/bench.py), in metres.
SEAT = 0.45
TEXTURE = 1024


def along(table, at):
    """The table's smooth line (monotone cubic) at these places."""
    xs = np.array(sorted(table), dtype=float)
    ys = np.array([table[k] for k in sorted(table)], dtype=float)
    at = np.clip(np.asarray(at, dtype=float), xs[0], xs[-1])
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
        # Between the legs, or past the coat's slit, there is green inside the
        # outline: each pixel of it takes the figure's nearest one on its row.
        # The black outline goes with it.
        solid = ~retexture.grow(~figure, self.INSET)
        cols = np.arange(w)[None].repeat(h, 0)
        before = np.maximum.accumulate(np.where(solid, cols, -w), axis=1)
        after = np.minimum.accumulate(np.where(solid, cols, 2 * w)[:, ::-1], axis=1)[:, ::-1]
        near = np.where(cols - before <= after - cols, before, after)
        near = np.where(solid.any(axis=1, keepdims=True), np.clip(near, 0, w - 1), cols)
        self.rgb = np.take_along_axis(self.rgb, near[..., None], axis=1)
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


class Figure:
    """The mesh being built: skins (grids of points), each with its rectangle of
    the texture, its paint and the bones that carry it."""

    def __init__(self):
        self.verts, self.uvs, self.faces, self.weights = [], [], [], []
        self.canvas = np.zeros((TEXTURE, TEXTURE, 3))

    def skin(self, points, u, v, rect, weights, outward):
        """Adds a grid. u, v: its place in the rectangle (x, y, width, height, in
        texels, y down). weights: bone -> how much it carries each point.
        outward: a point the faces look away from, one for each row or one."""
        rows, cols = points.shape[:2]
        base = len(self.verts)
        self.verts.extend(points.reshape(-1, 3))
        x, y, w, h = rect
        # Half a texel in, so no neighbour's paint shows at the seams.
        tu = (x + 0.5 + np.clip(u, 0, 1) * (w - 1)) / TEXTURE
        tv = 1 - (y + 0.5 + np.clip(v, 0, 1) * (h - 1)) / TEXTURE
        self.uvs.extend(np.stack([tu, tv], axis=-1).reshape(-1, 2))
        total = sum(np.broadcast_to(k, (rows, cols)) for k in weights.values())
        for q in range(rows * cols):
            self.weights.append({bone: float(np.broadcast_to(k, (rows, cols)).flat[q] / total.flat[q])
                                 for bone, k in weights.items()})
        n = np.cross(np.gradient(points, axis=1), np.gradient(points, axis=0))
        away = points - outward
        turned = np.sum(n * away) < 0
        for i in range(rows - 1):
            for k in range(cols - 1):
                q = (base + i * cols + k, base + (i + 1) * cols + k, base + (i + 1) * cols + k + 1, base + i * cols + k + 1)
                # Units have y down: a mirror, which turns the faces round.
                self.faces.append(q if turned else q[::-1])

    def paint(self, rect, colours, exposure=1.0):
        x, y, w, h = rect
        self.canvas[y:y + h, x:x + w] = colours * exposure


def texels(rect):
    """u and v at the middle of each texel of a rectangle, matching skin()."""
    return np.meshgrid(np.linspace(0, 1, rect[2]), np.linspace(0, 1, rect[3]))


def tube(points, radii):
    """A sleeve round a line: the point for a (0 to 1 round it, 0 at his front)
    and v along it, and where its middle is."""
    points = np.asarray(points, dtype=float)
    length = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))])
    length /= length[-1]

    def at(a, v):
        middle = np.stack([np.interp(v, length, points[:, k]) for k in range(3)], axis=-1)
        r = along(radii, v)
        angle = 2 * np.pi * a
        line = points[-1] - points[0]
        across = np.array([line[1], -line[0], 0.0]) / np.hypot(line[0], line[1])
        return middle + r[..., None] * (np.sin(angle)[..., None] * across + np.cos(angle)[..., None] * np.array([0, 0, -1.0])), middle
    return at


# The hips: x, y, depth.
HIPS = np.array([0.0, 1190.0, 862.0])
# The picture's legs are short for the bench: longer by this, or the feet hang.
LEG = 1.2
SOLE = 1190 + 888 * LEG


def game(p, sole=SOLE):
    """A point in units to Blender's coordinates, in metres, the floor at the soles."""
    p = np.asarray(p, dtype=float)
    return c.G(*(np.array([-p[0], sole - p[1], p[2] - HIPS[2]]) * SCALE))


def bones(j):
    """Name -> parent, joint, end. j: the figure's joints, in units."""
    out = {"hips": (None, j["hips"], j["spine"]), "spine": ("hips", j["spine"], j["chest"]), "chest": ("spine", j["chest"], j["neck"]),
           "neck": ("chest", j["neck"], j["pivot"]), "head": ("neck", j["pivot"], np.array([0, 190, 832.0]))}
    for side, name in ((1, "L"), (-1, "R")):
        m = np.array([side, 1, 1])
        out[f"upperarm.{name}"] = ("chest", j["shoulder"] * m, j["elbow"] * m)
        out[f"forearm.{name}"] = (f"upperarm.{name}", j["elbow"] * m, j["wrist"] * m)
        out[f"hand.{name}"] = (f"forearm.{name}", j["wrist"] * m, (j["wrist"] + (j["wrist"] - j["elbow"]) * 0.4) * m)
        out[f"thigh.{name}"] = ("hips", j["thigh"] * m, j["knee"] * m)
        out[f"shin.{name}"] = (f"thigh.{name}", j["knee"] * m, j["ankle"] * m)
        out[f"foot.{name}"] = (f"shin.{name}", j["ankle"] * m, (j["ankle"] + [0, 60, -120]) * m)
    return out


def turn_to(rest, wanted):
    """The turn that takes two directions (the line, and one across it) to two others."""
    def frame(line, across):
        line = Vector(line).normalized()
        across = Vector(across)
        across = (across - line * across.dot(line)).normalized()
        return Matrix((line, across, line.cross(across))).transposed()
    return frame(*wanted) @ frame(*rest).transposed()


def sit(rig, arm, held=None, apart=9):
    """The seated pose, as the action "sit": hips on a bench of SEAT metres, feet on
    the floor, a little bent over himself. Directions are Blender's: +Y ahead of him,
    Z up, his left on -X.
    arm: where his hands go: for a side (L or R, and its sign) and where the joints are, the wrist, the way the elbow points, and the turn of
    the forearm and of the hand, each as the two directions of turn_to().
    held: the bone, if any, of a thing modelled as it is held, already seated; the
    one that carries it; and, if it moves on sitting, how far (x, y up, z back).
    apart: how far each thigh turns out, in degrees."""
    bpy.context.view_layer.objects.active = rig
    X = Vector((1, 0, 0))
    lean = {"hips": 6, "spine": -4, "chest": -13, "neck": -9, "head": -1}
    turns = {name: Matrix.Rotation(math.radians(a), 3, X) for name, a in lean.items()}
    head = {name: rig.data.bones[name].head_local.copy() for name in rig.data.bones.keys()}
    at = {"hips": Vector((0, 0, SEAT + 88 * SCALE))}

    def follow(name):
        parent = rig.data.bones[name].parent.name
        at[name] = at[parent] + turns[parent] @ (head[name] - head[parent])

    for name in ("spine", "chest", "neck", "head"):
        follow(name)
    for name, s in (("L", -1), ("R", 1)):
        thigh, shin, foot = (f"{k}.{name}" for k in ("thigh", "shin", "foot"))
        follow(thigh)
        rest = head[shin] - head[thigh]
        # The knee as low as the shin lets it, with the sole on the floor.
        knee_height = head[shin].z
        drop = at[thigh].z - knee_height
        flat = math.sqrt(max(rest.length ** 2 - drop ** 2, 0))
        splay = math.radians(apart)
        turns[thigh] = turn_to((rest, (1, 0, 0)), ((s * math.sin(splay) * flat, math.cos(splay) * flat, -drop), (1, 0, 0)))
        follow(shin)
        turns[shin] = Matrix.Rotation(-s * splay, 3, "Z")
        follow(foot)
        turns[foot] = turns[shin]

        upper, fore, hand = (f"{k}.{name}" for k in ("upperarm", "forearm", "hand"))
        follow(upper)
        a, b = (head[fore] - head[upper]).length, (head[hand] - head[fore]).length
        wrist, out, fore_across, hand_way = arm(name, s, at, turns, head)
        reach = wrist - at[upper]
        d = min(reach.length, (a + b) * 0.995)
        way = reach.normalized()
        out = (out - way * out.dot(way)).normalized()
        k = (a * a - b * b + d * d) / (2 * d)
        elbow = at[upper] + way * k + out * math.sqrt(max(a * a - k * k, 0))
        turns[upper] = turn_to((head[fore] - head[upper], (0, 1, 0)), (elbow - at[upper], (0, 1, 0.4)))
        follow(fore)
        turns[fore] = turn_to((head[hand] - head[fore], (0, 1, 0)), (wrist - at[fore], fore_across))
        follow(hand)
        turns[hand] = turn_to((head[hand] - head[fore], (0, 1, 0)), hand_way)

    if held is not None:
        # A piece of the standing figure may go somewhere else when it sits.
        name, _, *moved = held
        at[name] = head[name] + Vector(c.G(*moved[0]) if moved else (0, 0, 0))
        turns[name] = Matrix.Identity(3)

    action = bpy.data.actions.new("sit")
    rig.animation_data_create()
    rig.animation_data.action = action
    for bone in rig.data.bones:
        pose = rig.pose.bones[bone.name]
        pose.rotation_mode = "QUATERNION"
        pose.matrix = Matrix.Translation(at[bone.name]) @ (turns[bone.name] @ bone.matrix_local.to_3x3()).to_4x4()
        bpy.context.view_layer.update()
        pose.keyframe_insert("location", frame=1)
        pose.keyframe_insert("rotation_quaternion", frame=1)


def save(canvas, folder, name):
    high, wide = canvas.shape[:2]
    out = bpy.data.images.new(name, wide, high)
    rgba = np.concatenate([canvas[::-1] / 255, np.ones((high, wide, 1))], axis=-1).astype(np.float32)
    out.pixels.foreach_set(rgba.ravel())
    out.filepath_raw = os.path.join(folder, f"{name}.png")
    out.file_format = "PNG"
    out.save()
    return out


def export_figure(fig, name, joints, top, arm=None, held=None, apart=9, seated=True):
    """Writes the figure's model and its two paints (eyes open and shut), with its
    skeleton and seated. held: a bone more, and the one that carries it (see sit()).
    seated: False leaves the figure standing, for the game to move, and with no
    second paint: it has no eyes to shut."""
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    folder = os.path.abspath(args[0]) if args else os.path.join(c.ROOT, "assets", "graphics", "visitors")
    os.makedirs(folder, exist_ok=True)
    out = save(fig.canvas, folder, f"{name}_albedo")
    if seated:
        fig.shut_eyes()
        save(fig.canvas, folder, f"{name}_eyes_closed")

    mesh = bpy.data.meshes.new("Body")
    mesh.from_pydata([tuple(game(q, joints["sole"])) for q in fig.verts], [], fig.faces)
    layer = mesh.uv_layers.new(name="UVMap").data
    for loop in mesh.loops:
        layer[loop.index].uv = fig.uvs[loop.vertex_index]
    for poly in mesh.polygons:
        poly.use_smooth = True
    mesh.update()
    body = bpy.data.objects.new("Body", mesh)
    bpy.context.scene.collection.objects.link(body)
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    # The coat's skirt is a sheet, seen from inside where it opens.
    mat.use_backface_culling = False
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = out
    tex.interpolation = "Closest"
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.85
    mesh.materials.append(mat)

    rig = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig"))
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    skeleton = bones(joints)
    if held is not None:
        skeleton[held[0]] = (held[1], np.array([0.0, joints["sole"], HIPS[2]]), np.array([0.0, joints["sole"] - 100, HIPS[2]]))
    for bone_name, (parent, start, end) in skeleton.items():
        bone = rig.data.edit_bones.new(bone_name)
        bone.head, bone.tail = game(start, joints["sole"]), game(end, joints["sole"])
        if parent:
            bone.parent = rig.data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    groups = {key: body.vertex_groups.new(name=key) for key in rig.data.bones.keys()}
    for index, weights in enumerate(fig.weights):
        for key, weight in weights.items():
            if weight > 0.001:
                groups[key].add([index], weight, "REPLACE")
    body.parent = rig
    body.modifiers.new("rig", "ARMATURE").object = rig
    if seated:
        sit(rig, arm, held, apart)

    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    body.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(folder, f"{name}.glb"), export_format="GLB",
                              use_selection=True, export_image_format="NONE", export_animations=seated)
    print(f"MODEL {name}.glb tris={sum(len(q.vertices) - 2 for q in mesh.polygons)} height={(joints["sole"] - top) * SCALE:.3f}")
    return rig, body
