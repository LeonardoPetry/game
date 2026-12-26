# The two grafts of the carriage (card #165): the eye grown in the door's wall and the
# arm that hangs by the hatch. They stood in the cabin as spheres since #164.
# As hook.py, this builds little: it cuts, reduces and repaints what Matheus generated
# in Tripo Pro (arte/enxertos/originais/), and adds what makes each one move.
#
# eye.glb: four pieces. Socket has its origin on the wall, behind the middle of the
# opening. Ball, LidUpper and LidLower have theirs on the ball's middle: the ball turns
# to look, and each lid turns round X to close. The lids are laid shut.
# arm.glb: one skinned piece hanging straight, its origin on the ceiling. Its bones are
# Upper, Fore, Hand, and two for each finger (Index1, Index2...). The palm faces the
# game's -Z, the way the elbow bends.
#
# The measures below were taken from this one generation, on 26/12: a model generated
# again must be measured again.
# Left out on purpose: the back half of the socket, which Tripo mirrored from the front;
# its thin twigs, that go with it; the generator's normal and roughness maps, as in hand.py.
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python tools/blender/grafts.py [-- <output folder> [eye|arm]]
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402

ART = os.path.join(c.ROOT, "arte", "enxertos")
# Metres per unit of the sources.
EYE_SCALE = 0.56
ARM_SCALE = 0.7
# The socket ends here, against the wall; the front is -Y.
WALL_Y = -0.16
# The ball fills the hollow from behind the rim of the opening (y -0.35).
BALL = Vector((0.0, -0.11, 0.475))
BALL_RADIUS = 0.215
LID_RADIUS = 0.226
LID_THICK = 0.012
# How far round X a lid reaches from its edge, in degrees: open, its back stays hidden.
LID_REACH = 80
# The circle of the ball in globo.jpg, in pixels from the top left.
BALL_MIDDLE, BALL_PIXELS = (512, 512), 424
# The iris, as a share of the ball, and how much of its light the white around it keeps:
# as painted it was the brightest thing in the cabin, and the iris went unseen.
IRIS_SHARE, WHITE_LEFT = 0.56, 0.42
LID_LIGHT = 1.9
# The opening in orbita.jpg and how thick the painted lid is over it.
OPENING_MIDDLE, OPENING, LID_BAND = (500, 512), (205, 108), 62

ELBOW, WRIST, KNUCKLE, FINGER_JOINT = 0.64, 0.27, 0.125, 0.068
ARM_X = 0.02
# Where each finger is across the hand, and where it lies toward the palm.
FINGERS = {"Index": (-0.066, -0.013), "Middle": (-0.020, -0.027), "Ring": (0.025, -0.020), "Little": (0.074, -0.010)}
THUMB_FROM, THUMB_JOINT = Vector((-0.07, 0.02, 0.19)), Vector((-0.112, 0.045, 0.135))


def output_folder():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    return os.path.abspath(args[0]) if args else os.path.join(c.ROOT, "assets", "graphics", "grafts")


def triangles(obj):
    return sum(len(face.vertices) - 2 for face in obj.data.polygons)


def picture(name):
    """A reference as rows from the top, in 0..1."""
    return c.pixels(bpy.data.images.load(os.path.join(ART, "referencia", name)))[::-1] / 255


def save(rgb, path):
    """Writes rows from the top as a PNG."""
    h, w = rgb.shape[:2]
    image = bpy.data.images.new(os.path.basename(path), w, h)
    image.pixels.foreach_set(np.concatenate([rgb[::-1], np.ones((h, w, 1))], axis=-1).astype(np.float32).ravel())
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()


def shrunk(rgb, size):
    step = rgb.shape[0] // size
    return rgb[:step * size, :step * size].reshape(size, step, size, step, 3).mean(axis=(1, 3))


def grid(name, rows, columns, point, uv, inside_out):
    """A sheet of points, each cell a quad."""
    points = [point(i / rows, j / columns) for i in range(rows + 1) for j in range(columns + 1)]
    faces = []
    for i in range(rows):
        for j in range(columns):
            a = i * (columns + 1) + j
            face = (a, a + 1, a + columns + 2, a + columns + 1)
            faces.append(face[::-1] if inside_out else face)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], faces)
    layer = mesh.uv_layers.new()
    for loop in mesh.loops:
        i, j = divmod(loop.vertex_index, columns + 1)
        layer.data[loop.index].uv = uv(i / rows, j / columns)
    for face in mesh.polygons:
        face.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def ball(folder):
    """The front of a sphere, painted straight on from the front of globo.jpg."""
    reach = math.radians(115)

    def point(v, u):
        away, turn = v * reach, u * math.tau
        return BALL_RADIUS * Vector((math.sin(away) * math.cos(turn), -math.cos(away), math.sin(away) * math.sin(turn)))

    def uv(v, u):
        # Past the side of the sphere the picture has nothing more: its rim goes on.
        away, turn = min(v * reach, math.pi / 2), u * math.tau
        return (0.5 + 0.495 * math.sin(away) * math.cos(turn), 0.5 + 0.495 * math.sin(away) * math.sin(turn))

    x, y = BALL_MIDDLE
    rgb = picture("globo.jpg")[y - BALL_PIXELS:y + BALL_PIXELS, x - BALL_PIXELS:x + BALL_PIXELS]
    small = shrunk(rgb, 212)
    row, column = np.mgrid[0:212, 0:212]
    iris = (np.hypot(row - 105.5, column - 105.5) < IRIS_SHARE * 106)[..., None]
    save(np.where(iris, small, small * WHITE_LEFT), os.path.join(folder, "eye_ball.png"))
    # The flame of the lamp: only the iris gives light, and its dark lines less than it has.
    save(np.where(iris, np.clip(small * small * 2.2, 0, 1), 0), os.path.join(folder, "eye_glow.png"))
    return grid("Ball", 20, 32, point, uv, True)


def lids(folder):
    """The painted upper lid, unrolled: its edge on the first row."""
    rgb = picture("orbita.jpg")
    rows, columns = np.mgrid[0:64, 0:128]
    across = (columns / 127 * 2 - 1) * 0.93
    high = OPENING[1] * np.sqrt(1 - across ** 2) + 2 + rows / 63 * LID_BAND
    out = rgb[np.rint(OPENING_MIDDLE[1] - high).astype(int), np.rint(OPENING_MIDDLE[0] + across * OPENING[0]).astype(int)]
    # Lighter than painted, with the slit dark: shut, it looked like an empty hollow.
    out = np.clip(out * LID_LIGHT, 0, 1)
    out[:5] *= 0.15
    toned = c.retexture.retexture(np.rint(out * 255).astype(np.uint8), c.base_tones())
    save(toned / 255, os.path.join(folder, "eye_lid.png"))

    pieces = []
    for name, side in (("LidUpper", 1), ("LidLower", -1)):
        def point(v, u, side=side):
            # The poles are the corners of the eye.
            turn, along = side * v * math.radians(LID_REACH), u * math.pi
            ring = LID_RADIUS * math.sin(along)
            return Vector((-LID_RADIUS * math.cos(along), -ring * math.cos(turn), ring * math.sin(turn)))

        lid = grid(name, 12, 28, point, lambda v, u: (u, 1 - v), side < 0)
        thick = lid.modifiers.new("thick", "SOLIDIFY")
        thick.thickness, thick.offset = LID_THICK, 1.0
        bpy.context.view_layer.objects.active = lid
        bpy.ops.object.modifier_apply(modifier=thick.name)
        pieces.append(lid)
    return pieces


def eye(folder):
    c.reset_scene()
    socket = c.read_generated(os.path.join(ART, "originais", "orbita_tripo.glb"))
    before = triangles(socket)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.bisect(plane_co=(0, WALL_Y, 0), plane_no=(0, 1, 0), clear_outer=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    c.reduce(socket, 14_000)
    c.repainted_material(socket, c.base_tones(), 512, os.path.join(folder, "eye_socket.png"), "socket", 0.8)
    socket.name = "Socket"
    middle = Vector((BALL.x, WALL_Y, BALL.z))
    socket.data.transform(Matrix.Scale(EYE_SCALE, 4) @ Matrix.Translation(-middle))
    moving = [ball(folder), *lids(folder)]
    for piece in moving:
        piece.data.transform(Matrix.Scale(EYE_SCALE, 4))
        piece.location = (BALL - middle) * EYE_SCALE
    write([socket, *moving], os.path.join(folder, "eye.glb"), before)


def smooth(value, low, high):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def weights(co):
    """How much each bone holds each point, by where the point is: every joint blends
    over a band, wide at the elbow, where the wood must bend and not break."""
    x, z = co[:, 0], co[:, 2]
    fore = smooth(-z, -(ELBOW + 0.10), -(ELBOW - 0.10))
    hand = smooth(-z, -(WRIST + 0.04), -(WRIST - 0.04))
    out = {"Upper": 1 - fore, "Fore": fore * (1 - hand)}
    thumb = smooth(-x - 0.35 * (z - 0.15), 0.082, 0.100) * (z < 0.225)
    tip = smooth(-z, -(THUMB_JOINT.z + 0.015), -(THUMB_JOINT.z - 0.015))
    first = smooth(-z, -(KNUCKLE + 0.014), -(KNUCKLE - 0.014))
    second = smooth(-z, -(FINGER_JOINT + 0.012), -(FINGER_JOINT - 0.012))
    out["Hand"] = hand * (1 - first) * (1 - thumb)
    out["Thumb1"], out["Thumb2"] = hand * thumb * (1 - tip), hand * thumb * tip
    names = list(FINGERS)
    nearest = np.abs(x[:, None] - np.array([FINGERS[name][0] for name in names])).argmin(axis=1)
    for index, name in enumerate(names):
        mine = hand * (1 - thumb) * first * (nearest == index)
        out[name + "1"], out[name + "2"] = mine * (1 - second), mine * second
    return out


def arm(folder):
    c.reset_scene()
    wood = c.read_generated(os.path.join(ART, "originais", "braco_tripo.glb"))
    before = c.reduce(wood, 16_000)
    c.repainted_material(wood, c.base_tones(), 512, os.path.join(folder, "arm_albedo.png"), "arm", 0.8)
    wood.name = "Arm"
    co = np.empty(len(wood.data.vertices) * 3)
    wood.data.vertices.foreach_get("co", co)
    held = weights(co.reshape(-1, 3))
    assert np.allclose(sum(held.values()), 1), "um ponto do braço ficou sem osso"
    to_game = Matrix.Scale(ARM_SCALE, 4) @ Matrix.Translation(Vector((-ARM_X, 0, -1)))

    rig = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig"))
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")

    def bone(name, head, tail, parent=None):
        one = rig.data.edit_bones.new(name)
        one.head, one.tail = to_game @ Vector(head), to_game @ Vector(tail)
        if parent:
            one.parent = rig.data.edit_bones[parent]

    bone("Upper", (ARM_X, 0, 1), (ARM_X, 0, ELBOW))
    bone("Fore", (ARM_X, 0, ELBOW), (0, 0, WRIST), "Upper")
    bone("Hand", (0, 0, WRIST), (0, -0.01, KNUCKLE), "Fore")
    for name, (x, y) in FINGERS.items():
        bone(name + "1", (x, y, KNUCKLE), (x, y, FINGER_JOINT), "Hand")
        bone(name + "2", (x, y, FINGER_JOINT), (x, y, 0.0), name + "1")
    bone("Thumb1", THUMB_FROM, THUMB_JOINT, "Hand")
    bone("Thumb2", THUMB_JOINT, (-0.12, 0.055, 0.10), "Thumb1")
    bpy.ops.object.mode_set(mode="OBJECT")

    wood.data.transform(to_game)
    for name, values in held.items():
        group = wood.vertex_groups.new(name=name)
        for index in np.nonzero(values > 0.001)[0]:
            group.add([int(index)], float(values[index]), "REPLACE")
    wood.parent = rig
    wood.modifiers.new("rig", "ARMATURE").object = rig
    write([rig, wood], os.path.join(folder, "arm.glb"), before)


def write(objs, path, before):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objs:
        obj.select_set(True)
    # Without the images: the game's materials read the PNGs.
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_animations=False,
                              export_image_format="NONE")
    after = sum(triangles(obj) for obj in objs if obj.type == "MESH")
    print(f"MODEL {os.path.basename(path)} tris={before}->{after}")


out = output_folder()
os.makedirs(out, exist_ok=True)
only = sys.argv[sys.argv.index("--") + 2:] if "--" in sys.argv else []
for one in (eye, arm):
    if not only or one.__name__ in only:
        one(out)
