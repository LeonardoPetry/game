# The player's right hand, gloved and open, reaching for the door (card #121):
# next to the 3D fist that holds the lantern (card #120), the painted hand of
# card #83 had another line and another light. Like tools/blender/hand.py, this
# does not build the model: it reads the glove Matheus generated in Tripo
# (arte/mao/originais/luva_aberta_tripo.glb) and makes it fit.
#
# What it does: scales the glove to the fist's size, puts its origin in the
# middle of the hand, reduces the mesh and repaints the texture with the
# palette's base tones (common.repainted_material).
#
# The pose is the generator's own, and it already is the one the door needs: a
# right hand, the back toward the player, the fingers leaning up and forward. So
# there is no mirror and no turn here; the scene turns it.
#
# SCALE was taken from this one generation, on 21/12: a glove generated again
# must be measured again (arte/mao/LEIAME.md).
#
# Left out on purpose: the arm, as in the fist; a skeleton (the hand is one
# rigid piece); and the generator's normal and roughness maps.
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/open_hand.py [-- <output folder>]
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402

SOURCE = os.path.join(c.ROOT, "arte", "mao", "originais", "luva_aberta_tripo.glb")
# Metres per unit of the source: from the wrist to the middle finger's tip it is
# about 0.8 units, and comes out about 20 cm.
SCALE = 0.25
TRIANGLES = 8_000
TEXTURE = 512


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    folder = os.path.abspath(args[0]) if args else os.path.join(c.ROOT, "assets", "graphics", "player")
    os.makedirs(folder, exist_ok=True)
    c.reset_scene()
    glove = c.read_generated(SOURCE)
    points = np.empty(len(glove.data.vertices) * 3)
    glove.data.vertices.foreach_get("co", points)
    points = points.reshape(-1, 3)
    middle = (points.min(axis=0) + points.max(axis=0)) / 2
    glove.data.transform(Matrix.Scale(SCALE, 4) @ Matrix.Translation(-middle))

    before = c.reduce(glove, TRIANGLES)
    c.repainted_material(glove, c.base_tones(), TEXTURE, os.path.join(folder, "open_hand_albedo.png"), "open_glove", 0.7)
    glove.name = "OpenHand"

    path = os.path.join(folder, "open_hand.glb")
    # Without the image: the game's material (open_glove.tres) reads the PNG.
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_image_format="NONE")
    d = glove.dimensions
    print(f"MODEL {os.path.basename(path)} tris={before}->{sum(len(p.vertices) - 2 for p in glove.data.polygons)}"
          f" size={d.x:.3f}x{d.z:.3f}x{d.y:.3f} (x, y, z do jogo)")


main()
