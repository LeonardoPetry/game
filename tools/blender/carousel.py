# PROTOTYPE (card #184), not for main: the Feira's carousel, the scripted
# structure of stops.py with the horse Matheus generated in Tripo on 22/12
# (arte/cenarios/feira/originais/carrossel_cavalo_tripo.glb). His choice, over the
# scripted horse and over Tripo's own structure, which lost the planks and the
# cloth's stripes (its source stays there too, unused).
#
# Each horse stands where the scripted one did, so the finds and card #153's white
# horse keep their places. It is one mesh worn by every node: ten copies would
# weigh ten times. HORSE, SADDLE and HOOVES were measured on this model; a new one
# must be measured again. Left out on purpose: the generator's normal and
# roughness maps.
#
# Run: blender --background --factory-startup --python tools/blender/carousel.py
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import camp  # noqa: E402
import common as c  # noqa: E402
import stops  # noqa: E402
from common import retexture  # noqa: E402
from camp import Kit  # noqa: E402

SOURCE = os.path.join(c.ROOT, "arte", "cenarios", "feira", "originais", "carrossel_cavalo_tripo.glb")
HORSE = 1.9
SADDLE = -0.07  # where the pole goes through, along the source
HOOVES = 0.44
PALER = 3


def carved_horse():
    """Tripo's horse in metres, its pole at x 0, in its dark coat."""
    known = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=SOURCE, merge_vertices=True)
    horse = next(o for o in bpy.data.objects if o not in known and o.type == "MESH")
    bpy.ops.object.select_all(action="DESELECT")
    horse.select_set(True)
    bpy.context.view_layer.objects.active = horse
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if horse.data.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    c.reduce(horse, 6_000)
    horse.data.validate()
    c.repainted_material(horse, c.base_tones(), 1024, os.path.join(camp.FOLDER, "tripo_horse_dark.png"), "tripo_horse", 0.8)
    co = np.empty(len(horse.data.vertices) * 3)
    horse.data.vertices.foreach_get("co", co)
    co = (co.reshape(-1, 3) - [SADDLE, 0, 0]) * HORSE + [0, 0, HOOVES]
    horse.data.vertices.foreach_set("co", co.ravel())
    horse.data.update()
    return horse


def pale_coat(dark, pale):
    """A lighter horse: every tone goes PALER steps up the palette's ramp."""
    folder = camp.FOLDER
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


def main():
    k, spots = scripted()
    bpy.context.view_layer.update()
    pieces = [c.join("red_carousel", k.reds), c.join("carousel", k.parts)]
    for obj in pieces:
        camp.occlude(obj, pieces[-1], 1.4, True, 0.28)
    horse = carved_horse()
    pale_coat("tripo_horse_dark", "tripo_horse_pale")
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
    bpy.ops.export_scene.gltf(filepath=os.path.join(camp.FOLDER, "carousel.glb"), export_format="GLB", use_selection=True,
                              export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print(f"MODEL carousel.glb tris={sum(len(p.vertices) - 2 for o in pieces for p in o.data.polygons)}")


main()
