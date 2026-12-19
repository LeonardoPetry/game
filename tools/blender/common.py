# Shared helpers of the Blender model scripts (card #117): the palette, the
# materials, boxes laid out in the game's coordinates, and the export to .glb.
#
# The models are made by script, not by hand in Blender's window: the script is
# the source, kept in git and reviewed like code, and running it again gives the
# same model (the random parts draw from a fixed seed). See tools/blender/LEIAME.md.
#
# Every colour is a tone of the palette table of docs/guia-prompts-arte.md, read
# by the art pipeline's own reader: a tone that is not in the guide stops the
# build instead of drifting from it.
#
# Left out on purpose: textures and UVs. The models wear flat palette tones and
# take their grain from the game's final shader (the dithering, the light).
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from art_pipeline.palette import load_palette  # noqa: E402

GUIDE = os.path.join(ROOT, "docs", "guia-prompts-arte.md")
_tones, _red, _shadow = load_palette(GUIDE)
# The reds are left out: only the game's flame may be red (docs/arquitetura.md,
# section 9), and a model in red would bring it where nothing marks it.
_TONES = {"#%02X%02X%02X" % t for i, t in enumerate(_tones) if i not in _red | _shadow}


def output_path(name):
    """Where to write a .glb: in the folder after "--" on Blender's command line,
    or in assets/graphics/cabin/, where the game reads it."""
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    folder = os.path.abspath(args[0]) if args else os.path.join(ROOT, "assets", "graphics", "cabin")
    return os.path.join(folder, name)


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def G(x, y, z):
    """A point of the game (Godot: Y up, -Z forward) in Blender (Z up). The glTF
    export turns it back, so a model laid out here lands where the scene expects."""
    return Vector((x, -z, y))


def _linear(hex_tone):
    tone = hex_tone.upper()
    if tone not in _TONES:
        raise ValueError(f"{hex_tone} não é um tom de base da paleta de docs/guia-prompts-arte.md")
    srgb = [int(tone[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return (*[c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb], 1.0)


def material(name, tone, metallic=0.0, rough=0.75, alpha=1.0, coat=0.0, two_sided=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.use_backface_culling = not two_sided
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = _linear(tone)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = rough
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
    if coat:
        bsdf.inputs["Coat Weight"].default_value = coat
        bsdf.inputs["Coat Roughness"].default_value = 0.35
    return m


def finish(obj, mat, parts, smooth=False, bevel=0.0, segments=2):
    """Gives the object its material, smooth shading and a bevel, and keeps it
    for the join."""
    obj.data.materials.append(mat)
    if smooth:
        for poly in obj.data.polygons:
            poly.use_smooth = True
    if bevel:
        mod = obj.modifiers.new("bevel", "BEVEL")
        mod.width = bevel
        mod.segments = segments
        mod.limit_method = "ANGLE"
    parts.append(obj)
    return obj


def box(parts, lo, hi, mat, bevel=0.0):
    """A box between two corners, given in Blender coordinates."""
    lo, hi = Vector(lo), Vector(hi)
    lo, hi = Vector(map(min, lo, hi)), Vector(map(max, lo, hi))
    bpy.ops.mesh.primitive_cube_add(size=1, location=(lo + hi) / 2)
    obj = bpy.context.active_object
    obj.scale = hi - lo
    bpy.ops.object.transform_apply(scale=True)
    return finish(obj, mat, parts, bevel=bevel)


def gbox(parts, x0, x1, y0, y1, z0, z1, mat, bevel=0.0):
    """A box between two corners, given in the game's coordinates."""
    return box(parts, G(x0, y0, z0), G(x1, y1, z1), mat, bevel)


def stud(parts, location, radius, mat, flat_axis=None, flat=0.5, segments=8, rings=5):
    """A round head (nail, rivet, button), flattened along one Blender axis."""
    bpy.ops.mesh.primitive_uv_sphere_add(radius=radius, segments=segments, ring_count=rings, location=location)
    obj = bpy.context.active_object
    if flat_axis is not None:
        scale = [1.0, 1.0, 1.0]
        scale[flat_axis] = flat
        obj.scale = scale
        bpy.ops.object.transform_apply(scale=True)
    return finish(obj, mat, parts, smooth=True)


def drop_caps(obj):
    """Deletes the flat top and bottom of a cylinder, leaving its sides."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if abs(f.normal.z) > 0.9], context="FACES")
    bm.to_mesh(obj.data)
    bm.free()


def join(name, parts):
    """Applies every modifier and joins the parts into one object."""
    for obj in parts:
        bpy.context.view_layer.objects.active = obj
        for mod in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return obj


def move_origin(obj, point):
    """Makes a point of the mesh (Blender coordinates) its origin: the mesh is
    moved so that point lands on the world's origin, where the .glb's origin is,
    because the scene places the model by that point."""
    obj.data.transform(Matrix.Translation(-Vector(point)))
    obj.location = (0, 0, 0)


def export(obj, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_apply=True)
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    d = obj.dimensions
    print(f"MODEL {os.path.basename(path)} tris={tris} size={d.x:.3f}x{d.z:.3f}x{d.y:.3f} (x, y, z do jogo)")


DEG = math.pi / 180
