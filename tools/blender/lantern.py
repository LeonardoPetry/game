# The cabin's lantern (card #117): a six-sided carriage lantern of tarnished
# brass, with frosted glass, a candle, a domed roof, a chimney and a ring, after
# the lantern of card #76 (arte/cabine/originais/cabine_lanterna.jpg).
#
# Its origin is the flame's middle: game/carriage/carriage.tscn puts the model
# where its LanternFlame burns, so the game's flame sits on the wick.
#
# Left out on purpose: the flame and its light. They are the game's (card #57:
# the flame is where the player reads the oil, and only the flame carries the
# red accent mark). The glass does not glow on its own either, or it would stay
# lit with the lantern out; it is two-sided, so the game's light inside shows on
# the far panes through the near ones.
#
# Run: see tools/blender/LEIAME.md.
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402

# The sprite stood about 0.28 m tall; the model is laid out at 0.34 m and scaled.
SCALE = 0.82

c.reset_scene()
BRASS = c.material("brass", "#8C6954", metallic=0.85, rough=0.5)
IRON = c.material("iron", "#2D1914", metallic=0.6, rough=0.75)
GLASS = c.material("glass", "#6F5244", rough=0.35, alpha=0.5, two_sided=True)
WAX = c.material("wax", "#B68F75", rough=0.8)
parts = []


def cylinder(radius, depth, z, verts=6, mat=BRASS, smooth=False, bevel=0.0, top_radius=None):
    if top_radius is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=(0, 0, z))
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=radius, radius2=top_radius, depth=depth,
                                        location=(0, 0, z))
    obj = bpy.context.active_object
    if verts == 6:  # a flat side toward the player, as on the sprite
        obj.rotation_euler.z = math.radians(30)
    return c.finish(obj, mat, parts, smooth=smooth, bevel=bevel)


# Round foot, oil font and the collar under the glass
cylinder(0.072, 0.012, 0.006, verts=32, smooth=True, bevel=0.003)
cylinder(0.064, 0.032, 0.028, verts=32, smooth=True, bevel=0.008, top_radius=0.058)
cylinder(0.066, 0.008, 0.048, mat=IRON, bevel=0.002)

# The six panes, the posts on their corners, the bar across them and the top frame
GLASS_Z0, GLASS_H = 0.052, 0.15
c.drop_caps(cylinder(0.058, GLASS_H, GLASS_Z0 + GLASS_H / 2, mat=GLASS))
for i in range(6):
    # On the corners: the turned hexagon has them at 0°, 60°, ... (at 30° + 60°·i
    # the posts stood in the middle of each pane)
    a = math.radians(60 * i)
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0.06 * math.cos(a), 0.06 * math.sin(a), GLASS_Z0 + GLASS_H / 2))
    post = bpy.context.active_object
    post.scale = (0.008, 0.008, GLASS_H)
    post.rotation_euler.z = a
    bpy.ops.object.transform_apply(scale=True)
    c.finish(post, BRASS, parts, bevel=0.0015)
bar = cylinder(0.0605, 0.005, GLASS_Z0 + GLASS_H * 0.62, mat=IRON)
c.drop_caps(bar)
bar.modifiers.new("thickness", "SOLIDIFY").thickness = 0.003
TOP = GLASS_Z0 + GLASS_H
cylinder(0.068, 0.012, TOP + 0.006, bevel=0.002)

# Roof, chimney, cap and the ring it hangs by
cylinder(0.07, 0.045, TOP + 0.034, bevel=0.003, top_radius=0.026)
cylinder(0.02, 0.022, TOP + 0.067, verts=16, mat=IRON, smooth=True)
cylinder(0.032, 0.012, TOP + 0.084, verts=16, smooth=True, top_radius=0.006)
bpy.ops.mesh.primitive_torus_add(major_radius=0.022, minor_radius=0.0035, location=(0, 0, TOP + 0.112),
                                 rotation=(math.radians(90), 0, 0), major_segments=24, minor_segments=8)
c.finish(bpy.context.active_object, IRON, parts, smooth=True)

# The candle; the game's flame burns on its wick
CANDLE_TOP = GLASS_Z0 + 0.05
cylinder(0.011, 0.05, GLASS_Z0 + 0.025, verts=12, mat=WAX, smooth=True)
FLAME_MIDDLE = CANDLE_TOP + 0.02

lantern = c.join("Lantern", parts)
lantern.data.transform(c.Matrix.Scale(SCALE, 4))
c.move_origin(lantern, (0, 0, FLAME_MIDDLE * SCALE))
c.export(lantern, c.output_path("lantern.glb"))
