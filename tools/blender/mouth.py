# The mouth in the cabin's floor (card #218): what opens when the carriage asks for a
# meal. As grafts.py, it builds nothing: it cuts, deepens, reduces and repaints what
# Matheus generated in Tripo Pro (arte/boca/originais/boca_tripo.glb).
#
# Tripo gave a panel 13 cm deep, with the throat almost flat. Here the throat goes
# down, the outer fangs rise from the floor, and the painted boards are turned to run
# as the cabin's do and cut to an ellipse that ends level with them.
#
# One piece, lying on the game's floor with its origin on the middle of the opening.
# The mesh is the mouth wide open. Its second UVs say how to shut it, vertex by vertex,
# and game/carriage/hungry_mouth.gdshader does it: U, how far to go along the game's Z
# to the seam; V, how much of the picture shows over the cabin's own boards.
#
# The measures below were taken from this one generation, on 26/12: a model generated
# again must be measured again.
# Left out on purpose: the back and the loose board, which the cut takes; the reds of
# the flesh, that only the flame may have (docs/arquitetura.md, section 9).
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/mouth.py [-- <output folder>]
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402

SOURCE = os.path.join(c.ROOT, "arte", "boca", "originais", "boca_tripo.glb")
TRIANGLES = 16_000
# Metres per unit of the source: the first meal's mouth. The later ones are larger, by
# the scene (game/carriage/carriage.gd).
SCALE = 1.0
# How far the painted boards are from level, and the middle of the opening after the turn.
TURN = math.radians(-17)
MIDDLE = np.array((0.139, 0.414))
# The opening, from a map of the source's relief of 900 pixels a side.
OUTLINE = np.array([
    (110, 688), (160, 640), (188, 600), (190, 550), (225, 520), (222, 470), (250, 440), (255, 400), (270, 372),
    (320, 365), (380, 335), (440, 322), (470, 305), (510, 302), (580, 305), (660, 308), (720, 305), (800, 290),
    (755, 330), (740, 380), (710, 410), (705, 490), (690, 520), (650, 560), (645, 610), (600, 650), (540, 680),
    (480, 700), (420, 710), (390, 725), (330, 710), (270, 690), (200, 682)], float)
THROAT = (455, 515)
# The cut, in units from the middle: half its length and half its width. The game's
# floor is open under it (HOLE in hungry_floor.gdshader, a little smaller).
CUT = np.array((0.50, 0.31))
# The faces past this are the panel's back.
BACK_Y = 0.035
# How high the boards lie in the source, and a fang's sides and top over the throat.
BOARDS_Y, FANG = -0.036, (-0.012, -0.034)
# How deep the throat goes and how high the longest fang rises, in units. No deeper: the
# carriage's own belly is 24 cm under the floor, and showed through the larger mouth.
DEEP, RISE, BOTTOM = 0.155, 0.62, -0.16
# How much lighter the fangs and the flesh are than painted: in the lantern's light they
# were as dark as the boards.
BONE_LIGHT, FLESH_LIGHT = 1.7, 1.25


def smooth(value, low, high):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def turned(points):
    """From the source's front, X and Z, to the cabin's floor, on the middle."""
    cos, sin = math.cos(TURN), math.sin(TURN)
    return points @ np.array(((cos, sin), (-sin, cos))) - MIDDLE


def from_map(pixels):
    pixels = np.asarray(pixels, float)
    return turned(np.stack([pixels[..., 0] / 900 - 0.5, 1 - pixels[..., 1] / 900], axis=-1))


def to_outline(points, outline):
    """How far inside the outline each point is: negative, outside."""
    nearest = np.full(len(points), np.inf)
    inside = np.zeros(len(points), bool)
    for a, b in zip(outline, np.roll(outline, -1, axis=0)):
        along = np.clip(((points - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        nearest = np.minimum(nearest, np.linalg.norm(points - a - along[:, None] * (b - a), axis=1))
        crosses = (a[1] > points[:, 1]) != (b[1] > points[:, 1])
        if a[1] != b[1]:
            inside ^= crosses & (points[:, 0] < (b[0] - a[0]) * (points[:, 1] - a[1]) / (b[1] - a[1]) + a[0])
    return np.where(inside, nearest, -nearest)


def lips(x, outline):
    """The lower and the upper edge of the opening along the floor."""
    low, high = np.zeros(len(x)), np.zeros(len(x))
    first = True
    for a, b in zip(outline, np.roll(outline, -1, axis=0)):
        if a[0] == b[0]:
            continue
        on = (np.minimum(a[0], b[0]) <= x) & (x <= np.maximum(a[0], b[0]))
        y = a[1] + (x - a[0]) * (b[1] - a[1]) / (b[0] - a[0])
        low = np.where(on, np.minimum(low, y) if not first else y, low)
        high = np.where(on, np.maximum(high, y) if not first else y, high)
        first = False
    return low, high


def lighten(image):
    image.scale(1024, 1024)
    rgb = c.pixels(image) / 255
    bone = smooth(rgb.max(axis=-1), 0.42, 0.62)[..., None]
    rgb = np.clip(rgb * (FLESH_LIGHT + (BONE_LIGHT - FLESH_LIGHT) * bone), 0, 1)
    image.pixels.foreach_set(np.concatenate([rgb, np.ones((*rgb.shape[:2], 1))], axis=-1).astype(np.float32).ravel())


def build(path):
    c.reset_scene()
    mouth = c.read_generated(SOURCE)
    mesh = mouth.data
    before = sum(len(face.vertices) - 2 for face in mesh.polygons)
    co = np.empty(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    floor = turned(co[:, [0, 2]])
    outline = from_map(OUTLINE)
    round_cut = np.linalg.norm(floor / CUT, axis=1)

    inside = to_outline(floor, outline)
    from_throat = np.linalg.norm(floor - from_map(THROAT), axis=1)
    deep = smooth(np.maximum(inside, 0) / (np.maximum(inside, 0) + from_throat), 0.12, 0.92)
    fang = smooth(-co[:, 1], -FANG[0], -FANG[1]) * (inside > 0)
    height = (BOARDS_Y - co[:, 1]) - DEEP * deep * (1 - fang) + RISE * np.maximum(inside, 0) * fang
    height = np.maximum(height, BOTTOM)
    # Level with the cabin's boards at the cut.
    height = height * (1 - smooth(round_cut, 0.80, 0.97)) + 0.002

    # Shut, each side goes to the seam between the corners; the boards slide with it and
    # those at the cut stay.
    left, right = outline[outline[:, 0].argmin()], outline[outline[:, 0].argmax()]
    seam = np.interp(floor[:, 0], (left[0], right[0]), (left[1], right[1]))
    low, high = lips(floor[:, 0], outline)
    across = floor[:, 1] - seam
    gap = np.where(across > 0, np.maximum(high - seam, 0), np.maximum(seam - low, 0))
    shut = -np.sign(across) * np.minimum(np.abs(across), gap) * (1 - smooth(round_cut, 0.70, 1.0))
    # A shallow edge of painted, cracked boards round the flesh, then the cabin's own.
    paint = smooth(inside, -0.075, -0.030)

    flat = np.stack([floor[:, 0], floor[:, 1], height], axis=1) * SCALE
    mesh.vertices.foreach_set("co", flat.ravel())
    marks = mesh.uv_layers.new(name="Shut")
    loops = np.empty(len(mesh.loops), int)
    mesh.loops.foreach_get("vertex_index", loops)
    # Blender's +Y is the game's -Z, and the export turns V over.
    marks.data.foreach_set("uv", np.stack([-shut * SCALE, 1 - paint], axis=1)[loops].ravel())
    gone = (round_cut > 1) | (co[:, 1] > BACK_Y)
    mesh.vertices.foreach_set("hide", np.zeros(len(gone), bool))
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="DESELECT")
    bpy.ops.object.mode_set(mode="OBJECT")
    mesh.vertices.foreach_set("select", gone)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.delete(type="VERT")
    bpy.ops.object.mode_set(mode="OBJECT")
    c.reduce(mouth, TRIANGLES)
    lighten(c.albedo_node(mouth).image)
    c.repainted_material(mouth, c.base_tones(), 1024, os.path.join(os.path.dirname(path), "mouth_albedo.png"), "mouth", 0.8)
    mouth.name = "Mouth"
    for face in mesh.polygons:
        face.use_smooth = True
    bpy.ops.object.select_all(action="DESELECT")
    mouth.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_image_format="NONE")
    after = sum(len(face.vertices) - 2 for face in mesh.polygons)
    size = mouth.dimensions
    print(f"MODEL {os.path.basename(path)} tris={before}->{after} size={size.x:.3f}x{size.z:.3f}x{size.y:.3f}")


out = c.output_path("mouth.glb", "mouth")
os.makedirs(os.path.dirname(out), exist_ok=True)
build(out)
