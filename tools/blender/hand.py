# The player's left hand, gloved, closed around the lantern's bail (card #120):
# the lantern used to float in front of the eyes, carried by no one. Like
# tools/blender/exterior.py, this does not build the model: it reads the fist
# Matheus generated in Tripo (arte/mao/originais/luva_fechada_tripo.glb),
# because a hand made by script came out crude (his verdict, 21/12), and makes
# it fit.
#
# What it does, in order:
#   1. finds the hand's axes: along it by its widest spread (PCA), from the cuff
#      to the knuckles; the palm's side is where the curled fingers face, -Y in
#      the source; across is what is left;
#   2. lays it in the game's coordinates as a left hand, around the channel the
#      curled fingers close (BAR): the channel along X with the thumb on +X, the
#      back of the hand up and the cuff toward +Z, back to the player. The
#      source is a right hand, so it is mirrored;
#   3. reduces the mesh and repaints the texture with the palette's base tones
#      (tools/art_pipeline/retexture.py), as the carriage's;
#   4. adds a sleeve from inside the cuff, long enough to leave the screen in
#      every pose of game/carriage/carriage.gd.
#
# Its origin is the middle of the channel, where the lantern's bail passes
# (LanternGrip in game/carriage/carriage.tscn): the bar goes into the fist
# between the thumb and the index finger and out under the little finger, and
# the lantern hangs from it. The bail (tools/blender/lantern.py) is wider than
# the fist.
#
# The measures (BAR, SCALE) were taken from this one generation, on 21/12, by a
# cut through the middle of the fist: a fist generated again must be measured
# again (arte/mao/LEIAME.md).
#
# Left out on purpose: a skeleton (the arm is one rigid piece, turned by the
# game), the generator's normal and roughness maps (as the carriage's), and the
# right hand at the door, which stays the painted one of card #83.
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python tools/blender/hand.py [-- <output folder>]
import math
import os
import sys

import bmesh
import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402

sys.path.insert(0, os.path.join(c.ROOT, "tools", "art_pipeline"))
import palette  # noqa: E402
import retexture  # noqa: E402

SOURCE = os.path.join(c.ROOT, "arte", "mao", "originais", "luva_fechada_tripo.glb")

# The channel's middle, from the hand's middle, in the source's units: toward
# the palm, across, along. In the cut, the curled fingers make a ring from the
# knuckles (along 0.57) over the middle joints (palm 0.18) to the fingertips on
# the palm (along 0.13 to 0.33); the bar goes through the ring.
BAR = (0.08, 0.0, 0.40)
# The source's side the thumb is on: +X, against its across axis.
THUMB = (1.0, 0.0, 0.0)
# Metres per unit of the source: the fist comes out about 10 cm across with the
# thumb, and the cuff 21 cm from the knuckles.
SCALE = 0.19
TRIANGLES = 8_000
TEXTURE = 512
# The sleeve: from inside the cuff back to SLEEVE_END metres behind the bar.
SLEEVE_END = 0.85


def output_folder():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    return os.path.abspath(args[0]) if args else os.path.join(c.ROOT, "assets", "graphics", "player")


def vertices(mesh):
    co = np.empty(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get("co", co)
    return co.reshape(-1, 3)


def place(mesh):
    """Lays the fist in the game's coordinates around the bar (see the header).
    Returns the points in the game's coordinates."""
    co = vertices(mesh)
    middle = co.mean(axis=0)
    _, axes = np.linalg.eigh(np.cov((co - middle).T))
    # The source stands with the cuff down.
    along = axes[:, 2] * np.sign(axes[2, 2])
    palm = np.array([0.0, -1.0, 0.0])
    palm -= along * (palm @ along)
    palm /= np.linalg.norm(palm)
    across = np.cross(palm, along)
    local = np.stack([(co - middle) @ palm, (co - middle) @ across, (co - middle) @ along], axis=1) - BAR
    thumb = np.sign(np.asarray(THUMB) @ across)
    # Across -> X with the thumb on +X; the palm down, so the back of the hand
    # is up; along -> -Z, so the cuff comes toward the player.
    to_game = np.array([[0.0, thumb, 0.0], [-1.0, 0.0, 0.0], [0.0, 0.0, -1.0]])
    game = local @ to_game.T * SCALE
    mesh.vertices.foreach_set("co", np.stack([game[:, 0], -game[:, 2], game[:, 1]], axis=1).ravel())
    # A mirror turns the faces inside out: the frame (palm, across, along) and
    # the turn into the game's together decide whether the hand was mirrored.
    if np.linalg.det(np.stack([palm, across, along], axis=1)) * np.linalg.det(to_game) < 0:
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
    if mesh.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    mesh.update()
    return game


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
    raise RuntimeError("a luva não tem textura de cor ligada à Base Color")


def repaint(obj, base_tones, path):
    """The glove's material: the repainted texture as its only map, written to
    `path`, beside the .glb and not inside it (see tools/blender/exterior.py:
    Godot would give a texture it extracts mipmaps, which blend the tones)."""
    image = albedo_node(obj).image
    image.scale(TEXTURE, TEXTURE)
    w, h = image.size
    px = np.empty(w * h * 4, dtype=np.float32)
    image.pixels.foreach_get(px)
    rgb = retexture.retexture(np.rint(px.reshape(h, w, 4)[..., :3] * 255).astype(np.uint8), base_tones)
    out = bpy.data.images.new("hand_albedo", TEXTURE, TEXTURE)
    rgba = np.concatenate([rgb.astype(np.float32) / 255, np.ones((*rgb.shape[:2], 1), np.float32)], axis=-1)
    out.pixels.foreach_set(rgba.ravel())
    out.filepath_raw = path
    out.file_format = "PNG"
    out.save()
    mat = bpy.data.materials.new("glove")
    mat.use_nodes = True
    tree = mat.node_tree
    bsdf = tree.nodes["Principled BSDF"]
    tex = tree.nodes.new("ShaderNodeTexImage")
    tex.image = out
    tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.7
    bsdf.inputs["Metallic"].default_value = 0.0
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def sleeve(game):
    """A tapered sleeve along +Z from inside the cuff, flattened from above as a
    forearm is."""
    cuff_end = game[:, 2].max()
    rim = game[game[:, 2] > cuff_end - 0.02]
    half = (np.ptp(rim[:, 0]) / 2, np.ptp(rim[:, 1]) / 2)
    start = cuff_end - 0.04
    bpy.ops.mesh.primitive_cone_add(vertices=20, radius1=min(half) * 0.95, radius2=min(half) * 1.35,
                                    depth=SLEEVE_END - start)
    obj = bpy.context.active_object
    obj.scale = (1.0, 0.85, 1.0)
    obj.rotation_euler.x = math.radians(90)  # its +Z end toward the player (+Z of the game)
    obj.location = c.G(rim[:, 0].mean(), rim[:, 1].mean(), (start + SLEEVE_END) / 2)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.data.materials.append(c.material("sleeve", "#362720", rough=0.9))
    for poly in obj.data.polygons:
        poly.use_smooth = True
    return obj


def main():
    tones, red, shadow = palette.load_palette(c.GUIDE)
    base = [t for i, t in enumerate(tones) if i not in red | shadow]

    c.reset_scene()
    # Merged: glTF splits a vertex at every UV seam, and the reduction would
    # open cracks along them (tools/blender/exterior.py).
    bpy.ops.import_scene.gltf(filepath=SOURCE, merge_vertices=True)
    glove = next(o for o in bpy.context.scene.objects if o.type == "MESH")
    bpy.ops.object.select_all(action="DESELECT")
    glove.select_set(True)
    bpy.context.view_layer.objects.active = glove
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    game = place(glove.data)
    before = reduce(glove)
    folder = output_folder()
    os.makedirs(folder, exist_ok=True)
    repaint(glove, base, os.path.join(folder, "hand_albedo.png"))
    arm = c.join("Arm", [glove, sleeve(game)])

    path = os.path.join(folder, "hand.glb")
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    # Without the image: the game's material (glove.tres) reads the PNG.
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_image_format="NONE")
    print(f"FIST {np.ptp(game[:, 0]):.3f} m across with the thumb, {game[:, 2].max():.3f} m from the bar to the cuff's end")
    print(f"MODEL {os.path.basename(path)} tris={before}->{sum(len(p.vertices) - 2 for p in arm.data.polygons)}")


main()
