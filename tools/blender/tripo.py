# PROTOTYPE (card #184), not for main: what the stops' models generated in Tripo
# share (carousel.py, theater.py): reading one, its coats, and writing the stop.
# hand.py and open_hand.py came before and keep their own way.
# Left out on purpose: the generator's normal and roughness maps, as the glove's.
import os

import bpy
import numpy as np

import camp
import common as c
from common import retexture

SOURCES = os.path.join(c.ROOT, "arte", "cenarios", "feira", "originais")


def read(source, triangles, coat, place, size=1024, cut=None):
    """The mesh of `source`, reduced, its texture repainted into <coat>.png and
    its points sent through `place`. `cut` drops what lies past that y."""
    known = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SOURCES, source), merge_vertices=True)
    obj = next(o for o in bpy.data.objects if o not in known and o.type == "MESH")
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if obj.data.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    if cut is not None:
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.bisect(plane_co=(0, cut, 0), plane_no=(0, 1, 0), clear_outer=True)
        bpy.ops.object.mode_set(mode="OBJECT")
    c.reduce(obj, triangles)
    obj.data.validate()
    c.repainted_material(obj, c.base_tones(), size, os.path.join(camp.FOLDER, coat + ".png"), "tripo", 0.8)
    co = np.empty(len(obj.data.vertices) * 3)
    obj.data.vertices.foreach_get("co", co)
    obj.data.vertices.foreach_set("co", place(co.reshape(-1, 3)).ravel())
    obj.data.update()
    return obj


def coat(source, name, steps):
    """<name>.png: <source>.png with every tone `steps` up the palette's ramp."""
    rgb = c.pixels(bpy.data.images.load(os.path.join(camp.FOLDER, source + ".png")))
    ramp = np.asarray(sorted(c.base_tones(), key=retexture.luma), dtype=np.float64)
    at = np.abs(retexture.luma(rgb)[..., None] - retexture.luma(ramp)).argmin(axis=-1)
    out = ramp[np.clip(at + steps, 0, len(ramp) - 1)] / 255
    image = bpy.data.images.new(name, *rgb.shape[1::-1])
    image.pixels.foreach_set(np.concatenate([out, np.ones((*out.shape[:2], 1))], axis=-1).astype(np.float32).ravel())
    image.filepath_raw = os.path.join(camp.FOLDER, name + ".png")
    image.file_format = "PNG"
    image.save()


def copies(obj, spots, first=0):
    """One node for each [matrix, coat], all wearing obj's one mesh. The game reads
    the coat's texture from the node's name, <coat>_<number>, the numbers from `first`."""
    out = []
    for i, (spot, name) in enumerate(spots):
        one = obj if i == 0 else bpy.data.objects.new(name, obj.data)
        if i:
            bpy.context.scene.collection.objects.link(one)
        one.name = f"{name}_{first + i}"
        one.matrix_world = spot
        out.append(one)
    return out


def held(stops, build):
    """The kit `build` fills, before it is written."""
    kept = []

    class Held(camp.Kit):
        def write(self, **_):
            kept.append(self)
    stops.Kit = Held
    build()
    bpy.context.view_layer.update()
    return kept[0]


def write(name, pieces):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in pieces:
        obj.select_set(True)
    # Without the images: stop_model.gd reads the PNGs, unfiltered (common.repainted_material).
    bpy.ops.export_scene.gltf(filepath=os.path.join(camp.FOLDER, name + ".glb"), export_format="GLB", use_selection=True,
                              export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print(f"MODEL {name}.glb tris={sum(len(p.vertices) - 2 for o in pieces for p in o.data.polygons)}")
