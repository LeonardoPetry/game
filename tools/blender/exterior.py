# The carriage seen from outside (card #118): the model Tripo generated from the
# Gemini sheets, made fit for the game. Unlike the cabin's scripts, this one
# does not build the model: it reads the generated mesh in
# arte/carruagem/originais/ and only reshapes, reduces and repaints it, because
# an organic carriage with roots comes out crude by script (docs/brainstorm.md,
# "Limitações").
#
# What it does, in order:
#   1. widens the body by bands, so a larger cabin fits inside (Proposta: about
#      3.0 x 4.8 x 2.4 m) without stretching what must keep its shape. Length
#      and height grow by one scale, so the wheels, in the Y-Z plane, stay round.
#      Across, the door band (door, frame, handles, periscope, hatch) stays as it
#      is, the bands between it and the side walls stretch (only the back and
#      front walls, roof, floor, axles and bench cross them), and everything
#      past the walls (sides, fangs, cloth, windows, wheels) only moves out;
#   2. turns it so its door faces the cabin's door (-Z in Godot, where DoorHinge
#      is) and puts its origin on the middle of the cabin's floor;
#   3. reduces the mesh: at 480x270 the 473k triangles of the generator are
#      wasted;
#   4. cuts the lantern's red glass out as its own piece, the only one the scene
#      marks as accent (docs/arquitetura.md, section 9);
#   5. repaints the rest with the palette's base tones (tools/art_pipeline/
#      retexture.py), filling the grey patches the generator left unpainted.
#
# The measures of the source (walls, door band, lantern) were taken from this
# one generation, on 19/12. A model generated again comes out different and
# must be measured again (arte/carruagem/LEIAME.md).
#
# Left out on purpose: the generator's normal and roughness maps (the reduced
# relief takes the lantern's light; the cabin's models have no maps either),
# the door as a piece of its own, and the faces inside the body.
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python tools/blender/exterior.py [-- <output folder>]
import math
import os
import sys

import bmesh
import bpy
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "art_pipeline"))
import palette  # noqa: E402
import retexture  # noqa: E402

SOURCE = os.path.join(ROOT, "arte", "carruagem", "originais", "carruagem_tripo.glb")
GUIDE = os.path.join(ROOT, "docs", "guia-prompts-arte.md")

# Measures of the source, in its own units (about a metre long): the side walls,
# the door wall (-Y, the side without roots), the front wall, the floor and the
# roof of the body; the half width kept from the middle (door, frame, handles)
# and where the rigid sides begin.
WALL_X = (-0.075, 0.225)
BACK_Y = -0.46
FRONT_Y = 0.11
BOTTOM_Z = 0.15
ROOF_Z = 0.45
DOOR_HALF = 0.10
RIGID_FROM = 0.14
# Length and height in metres per unit of the source: the body comes out 4.9 m
# long and 2.6 m tall, with the floor 1.35 m above the ground.
SCALE = 8.67

# Targets: the body's width, the cabin's floor over the body's bottom, and the
# door wall's inner face, at the cabin's door (DoorHinge is at z -1.025).
BODY_WIDTH = 3.2
FLOOR_THICKNESS = 0.05
DOOR_WALL = 1.05
TRIANGLES = 20_000
TEXTURE = 1024

# The lantern's glass: the red faces inside this box (Blender coordinates, after
# the steps above), past the body's side wall, on the door's end.
GLASS_MIN = (2.3, -0.7, 1.1)
GLASS_MAX = (3.6, 0.0, 2.6)


def output_folder():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    return os.path.abspath(args[0]) if args else os.path.join(ROOT, "assets", "graphics", "carriage")


def widen(mesh):
    co = np.empty(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    middle = sum(WALL_X) / 2
    shift = BODY_WIDTH / 2 / SCALE - (WALL_X[1] - WALL_X[0]) / 2
    stretch = (RIGID_FROM - DOOR_HALF + shift) / (RIGID_FROM - DOOR_HALF)
    u = co[:, 0] - middle
    a = np.abs(u)
    a = np.where(a < DOOR_HALF, a, np.where(a < RIGID_FROM, DOOR_HALF + (a - DOOR_HALF) * stretch, a + shift))
    co[:, 0] = middle + np.sign(u) * a
    mesh.vertices.foreach_set("co", co.ravel())
    # The normals the glTF brought belong to the old shape.
    if mesh.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    mesh.update()
    return middle, stretch


def place(obj, middle):
    # The glTF importer leaves the rotation as a quaternion: without switching
    # the mode, rotation_euler is ignored and the door ends up at the front.
    obj.rotation_mode = "XYZ"
    obj.rotation_euler = (0, 0, math.pi)
    obj.scale = (SCALE, SCALE, SCALE)
    obj.location = (middle * SCALE, DOOR_WALL + BACK_Y * SCALE, -(BOTTOM_Z * SCALE + FLOOR_THICKNESS))
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def reduce(obj):
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    mod = obj.modifiers.new("reduce", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = TRIANGLES / tris
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return tris


def albedo_node(obj):
    for node in obj.active_material.node_tree.nodes:
        if node.type == "TEX_IMAGE" and node.outputs["Color"].links and any(
                link.to_socket.name == "Base Color" for link in node.outputs["Color"].links):
            return node
    raise RuntimeError("o modelo não tem textura de cor ligada à Base Color")


def pixels(image):
    """The image as uint8 RGB. Blender keeps a byte image's values as they are
    in the file (sRGB), so no colour transform is needed either way."""
    w, h = image.size
    px = np.empty(w * h * 4, dtype=np.float32)
    image.pixels.foreach_get(px)
    return np.rint(px.reshape(h, w, 4)[..., :3] * 255).astype(np.uint8)


def glass_faces(obj, rgb):
    """Faces of the lantern's glass: red where their middle falls on the texture,
    inside the lantern's box."""
    mesh = obj.data
    h, w = rgb.shape[:2]
    uv = np.empty(len(mesh.loops) * 2)
    mesh.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    start = np.empty(len(mesh.polygons), dtype=int)
    mesh.polygons.foreach_get("loop_start", start)
    count = np.empty(len(mesh.polygons), dtype=int)
    mesh.polygons.foreach_get("loop_total", count)
    mid_uv = np.add.reduceat(uv, start) / count[:, None]
    texel = rgb[np.clip((mid_uv[:, 1] * h).astype(int), 0, h - 1), np.clip((mid_uv[:, 0] * w).astype(int), 0, w - 1)]
    centre = np.empty(len(mesh.polygons) * 3)
    mesh.polygons.foreach_get("center", centre)
    centre = centre.reshape(-1, 3)
    red = (texel[:, 0] > 1.6 * texel[:, 1].astype(int)) & (texel[:, 0] > 30)
    inside = np.all((centre >= GLASS_MIN) & (centre <= GLASS_MAX), axis=1)
    return red & inside


def split_glass(obj, faces, tone):
    if not faces.any():
        # The box and the red measured on the source found nothing: a model
        # generated again, or turned the wrong way (see place()).
        raise RuntimeError("nenhuma face do vidro da lanterna em GLASS_MIN/GLASS_MAX: meça o modelo de novo")
    # Selected in edit mode, from nothing: the import leaves every vertex
    # selected, and a face flag set in object mode loses to the vertices'.
    bpy.ops.object.mode_set(mode="EDIT")
    bm = bmesh.from_edit_mesh(obj.data)
    for elem in (*bm.verts, *bm.edges, *bm.faces):
        elem.select = False
    bm.faces.ensure_lookup_table()
    for i in np.flatnonzero(faces):
        bm.faces[int(i)].select_set(True)
    bmesh.update_edit_mesh(obj.data)
    bpy.ops.mesh.separate(type="SELECTED")
    bpy.ops.object.mode_set(mode="OBJECT")
    glass = next(o for o in bpy.context.selected_objects if o is not obj)
    mat = bpy.data.materials.new("lantern_glass")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    linear = [c / 255 / 12.92 if c / 255 <= 0.04045 else ((c / 255 + 0.055) / 1.055) ** 2.4 for c in tone]
    bsdf.inputs["Base Color"].default_value = (*linear, 1.0)
    bsdf.inputs["Emission Color"].default_value = (*linear, 1.0)
    bsdf.inputs["Emission Strength"].default_value = 1.0
    bsdf.inputs["Roughness"].default_value = 0.4
    glass.data.materials.clear()
    glass.data.materials.append(mat)
    glass.name = glass.data.name = "lantern_glass"
    return glass


def repaint(obj, base_tones, path):
    """The body's material: the repainted texture as its only map, written to
    `path`. The texture is a file of its own, next to the .glb, and not inside
    it: Godot owns the import settings of a texture it extracts from a .glb and
    gives it mipmaps on every reimport, which blend the palette's tones."""
    node = albedo_node(obj)
    image = node.image
    image.scale(TEXTURE, TEXTURE)
    rgb = retexture.retexture(pixels(image), base_tones)
    out = bpy.data.images.new("exterior_albedo", TEXTURE, TEXTURE)
    rgba = np.concatenate([rgb.astype(np.float32) / 255, np.ones((*rgb.shape[:2], 1), np.float32)], axis=-1)
    out.pixels.foreach_set(rgba.ravel())
    out.filepath_raw = path
    out.file_format = "PNG"
    out.save()
    mat = bpy.data.materials.new("carriage_body")
    mat.use_nodes = True
    tree = mat.node_tree
    bsdf = tree.nodes["Principled BSDF"]
    tex = tree.nodes.new("ShaderNodeTexImage")
    tex.image = out
    tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.85
    bsdf.inputs["Metallic"].default_value = 0.0
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def main():
    tones, red, shadow = palette.load_palette(GUIDE)
    base = [t for i, t in enumerate(tones) if i not in red | shadow]
    lit_reds = sorted((tones[i] for i in red), key=lambda t: retexture.luma(t))

    bpy.ops.wm.read_factory_settings(use_empty=True)
    # Merged: glTF splits a vertex at every UV seam, and the reduction would
    # collapse each side of a seam on its own and open cracks along it.
    bpy.ops.import_scene.gltf(filepath=SOURCE, merge_vertices=True)
    body = next(o for o in bpy.context.scene.objects if o.type == "MESH")
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.context.view_layer.objects.active = body

    middle, stretch = widen(body.data)
    place(body, middle)
    before = reduce(body)
    source_rgb = pixels(albedo_node(body).image)
    glass = split_glass(body, glass_faces(body, source_rgb), lit_reds[0])
    folder = output_folder()
    os.makedirs(folder, exist_ok=True)
    repaint(body, base, os.path.join(folder, "exterior_albedo.png"))
    body.name = body.data.name = "body"

    path = os.path.join(folder, "exterior.glb")
    bpy.ops.object.select_all(action="SELECT")
    # Without the image: the game's material (carriage_body.tres) reads the PNG.
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_image_format="NONE")

    co = np.array([body.matrix_world @ v.co for v in body.data.vertices])
    lo, hi = co.min(axis=0), co.max(axis=0)
    tris = sum(len(p.vertices) - 2 for p in body.data.polygons) + sum(len(p.vertices) - 2 for p in glass.data.polygons)
    print(f"BANDS stretch {stretch:.2f}x between the door and the walls")
    print(f"SIZE {hi[0] - lo[0]:.2f} x {hi[2] - lo[2]:.2f} x {hi[1] - lo[1]:.2f} m (x, y, z of the game); ground at y {lo[2]:.2f}")
    print(f"GLASS {len(glass.data.polygons)} faces")
    print(f"MODEL {os.path.basename(path)} tris={before}->{tris}")


main()
