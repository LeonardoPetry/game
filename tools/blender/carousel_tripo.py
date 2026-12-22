# PROTOTYPE (card #184), not for main: the Feira's carousel out of the two models
# Matheus generated in Tripo on 22/12 (arte/cenarios/feira/originais/), an empty
# structure and one horse, to be judged beside the scripted one (stops.py). Two
# models, which the game shows with CARROSSEL=<name> (game/stop/stop_model.gd):
#   tripo: everything Tripo's;   misto: the scripted structure, Tripo's horse.
#
# The poles, the lanterns and where each horse stands are the scripted one's, so
# the lights, the finds and card #153's white horse keep their places.
# The horse is one mesh worn by every node: ten copies would weigh ten times.
# Heights (FLOOR, EAVES...) were measured on these two models; new ones must be
# measured again. Left out on purpose: the generator's normal and roughness maps.
#
# Run: blender --background --factory-startup --python tools/blender/carousel_tripo.py
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(__file__))
import camp  # noqa: E402
import common as c  # noqa: E402
import stops  # noqa: E402
from common import retexture  # noqa: E402
from camp import UP, Kit  # noqa: E402

T, R = Matrix.Translation, Matrix.Rotation
SOURCES = os.path.join(c.ROOT, "arte", "cenarios", "feira", "originais", "carrossel_%s_tripo.glb")
WIDE = 8.2
# Source heights -> metres. The pedestal and most of the skirt sink in the mud,
# the gap under the roof stretches to let a horse in, the roof keeps its shape.
FLOOR, EAVES = 0.21, 0.49
HEIGHTS = ([0.0, FLOOR, EAVES, 1.0], [0.47 - FLOOR * WIDE, 0.47, 3.41, 3.41 + (1.0 - EAVES) * 7.2])
HORSE = 1.9
SADDLE = -0.07  # where the pole goes through, along the source
HOOVES = 0.44
PALER = 3


def generated(name, triangles, texture, material):
    known = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=SOURCES % name, merge_vertices=True)
    obj = next(o for o in bpy.data.objects if o not in known and o.type == "MESH")
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if obj.data.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    before = c.reduce(obj, triangles)
    obj.data.validate()
    c.repainted_material(obj, c.base_tones(), texture, os.path.join(stops.camp.FOLDER, material + ".png"), material, 0.8)
    print(f"REDUCED {name} {before}->{sum(len(p.vertices) - 2 for p in obj.data.polygons)}")
    return obj


def reshape(obj, turn):
    co = np.empty(len(obj.data.vertices) * 3)
    obj.data.vertices.foreach_get("co", co)
    obj.data.vertices.foreach_set("co", turn(co.reshape(-1, 3)).ravel())
    obj.data.update()


def pale_coat(horse, dark, pale):
    """A lighter horse: every tone goes PALER steps up the palette's ramp."""
    folder = stops.camp.FOLDER
    rgb = c.pixels(bpy.data.images.load(os.path.join(folder, dark + ".png")))
    ramp = np.asarray(sorted(c.base_tones(), key=retexture.luma), dtype=np.float64)
    step = np.abs(retexture.luma(rgb)[..., None] - retexture.luma(ramp)).argmin(axis=-1)
    out = ramp[np.minimum(step + PALER, len(ramp) - 1)] / 255
    image = bpy.data.images.new(pale, *rgb.shape[1::-1])
    image.pixels.foreach_set(np.concatenate([out, np.ones((*out.shape[:2], 1))], axis=-1).astype(np.float32).ravel())
    image.filepath_raw = os.path.join(folder, pale + ".png")
    image.file_format = "PNG"
    image.save()


def scripted():
    """The scripted carousel's kit, with the places of its horses and whether
    each one's coat is light, instead of the horses."""
    kept, spots = [], []

    class Held(Kit):
        def write(self, **_):
            kept.append(self)
    stops.Kit = Held
    stops.horse = lambda k, at, mat, trim, gallop=0.0: spots.append((at, mat in (k.mask, k.pale, k.cut)))
    stops.carousel()
    return kept[0], spots


def build(name):
    k, spots = scripted()
    if name == "carousel_tripo":
        k = Kit(name)
        for i in range(10):
            a = 2 * math.pi * (i + 0.27) / 10
            at = Vector((math.cos(a) * 3.15, math.sin(a) * 3.15, 0))
            k.tube([at + UP * 0.46, at + UP * 3.5], [0.032, 0.032], k.cut, sides=6)
        for a in (-2.2, -0.95):
            stops.lantern(k, (math.cos(a) * 3.55, math.sin(a) * 3.55, 3.4))
    bpy.context.view_layer.update()
    pieces = [c.join("red_" + name, k.reds), c.join(name, k.parts)]
    if name == "carousel_tripo":
        frame = generated("estrutura", 16_000, 1024, "tripo_carousel")
        frame.name = "tripo_carousel"
        reshape(frame, lambda co: np.stack([co[:, 0] * WIDE, co[:, 1] * WIDE, np.interp(co[:, 2], *HEIGHTS)], axis=1))
        pieces.append(frame)
    for obj in pieces:
        camp.occlude(obj, pieces[-1], 1.4, True, 0.28)
    horse = generated("cavalo", 6_000, 1024, "tripo_horse_dark")
    pale_coat(horse, "tripo_horse_dark", "tripo_horse_pale")
    reshape(horse, lambda co: (co - [SADDLE, 0, 0]) * HORSE + [0, 0, HOOVES])
    camp.occlude(horse, horse, 0.6, False, 0.35)
    for i, (spot, light) in enumerate(spots):
        one = horse if i == 0 else bpy.data.objects.new("horse", horse.data)
        if i:
            bpy.context.scene.collection.objects.link(one)
        one.name = f"tripo_horse_{'pale' if light else 'dark'}_{i}"
        one.matrix_world = spot
        pieces.append(one)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in pieces:
        obj.select_set(True)
    # Without the images: stop_model.gd reads the PNGs, unfiltered (common.repainted_material).
    bpy.ops.export_scene.gltf(filepath=os.path.join(stops.camp.FOLDER, name + ".glb"), export_format="GLB", use_selection=True,
                              export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print(f"MODEL {name}.glb tris={sum(len(p.vertices) - 2 for o in pieces for p in o.data.polygons)}")


for model in ("carousel_tripo", "carousel_misto"):
    build(model)
