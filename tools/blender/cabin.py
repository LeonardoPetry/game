# The cabin's walls, door and hatch with relief (card #117), in the measures of
# game/carriage/carriage.tscn: a 2.4 × 4.8 m cabin, 1.9 m tall (card #128; it was
# 2 × 2 m), the walls' inner faces at x = ±1.2, z = -1 (the door's) and z = 3.8,
# a window in each side wall, near the door (y 0.85 to 1.45,
# z -0.1 to 0.45) and the door's opening in the wall at z = -1 (x -0.35 to 0.35,
# up to y 1.6), after the planks and the iron straps of card #76's art.
#
# Writes three models, each with the origin the scene places it by:
# - walls.glb: the cabin's middle on the floor. Planks with gaps, each its own
#   tone and thickness, some cut short; rails at the sill (0.85 m) and over the
#   windows (1.47 m); skirting, cornice, posts in the corners ribs on
#   the side walls and on the back wall, beams across the roof between them; frames and sills on the windows; a casing round the door.
# - door.glb: the hinge, as the DoorHinge node (the leaf runs to +x and the inside
#   face is +z). Six planks, three straps, hinge knuckles, ring pull and bolt.
# - hatch.glb: its middle, as the Hatch node. A frame dropping from the roof, a
#   lid of planks, two straps hinged toward the back wall and a ring to pull.
#
# The relief keeps clear of what moves or is seen through: the door's opening,
# the windows, and the cloth over the right window (card #98), rolled 6.5 cm off
# the wall above the opening and unrolled down over it: over each window the
# head is a flat board, not the rail, so the roll sits in front of it.
# tests/game/test_cabin_models.gd checks it.
#
# Left out on purpose: the floor and the roof (still the scene's boxes), a
# texture on the nails, on the rivets and behind the planks (under a pixel, or black), the
# door's outer face, and the collision (the scene keeps its boxes).
#
# Run: see tools/blender/LEIAME.md.
import math
import os
import random
import sys

import bpy

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402
from common import G  # noqa: E402

# A generator of its own for each model, so a change to the walls' planks does
# not move the door's or the hatch's.
WALL_RNG, DOOR_RNG, HATCH_RNG = random.Random(7), random.Random(11), random.Random(13)

c.reset_scene()
# Half the cabin's width, and where its back wall stands (the door's is at -1).
HALF, BACK = 1.2, 3.8
PLANKS = [c.material("plank_a", "#2D1914", surface="wood"), c.material("plank_b", "#362720", surface="wood"),
          c.material("plank_c", "#211511", surface="wood"), c.material("plank_d", "#46322A", surface="wood")]
FRAME = c.material("frame", "#46322A", rough=0.7, surface="wood")
BEAM = c.material("beam", "#211511", rough=0.8, surface="wood")
BACKING = c.material("backing", "#0D0705", rough=1.0)
IRON = c.material("iron", "#180F0C", metallic=0.7, rough=0.55, surface="iron")
# The rivets are smaller than a pixel of the surface: wearing it, each would take
# one pixel at random and neighbours would differ.
RIVET = c.material("rivet", "#180F0C", metallic=0.7, rough=0.55)
NAIL = c.material("nail", "#362720", metallic=0.8, rough=0.45)

# --- Walls ------------------------------------------------------------------
# Each wall in its own terms: u runs along it, v is the height and d goes into
# the cabin from its inner face. NORMAL is the Blender axis the face looks along.
WALLS = {
    "left": lambda u, v, d: (-HALF + d, v, u),
    "right": lambda u, v, d: (HALF - d, v, u),
    "back": lambda u, v, d: (u, v, BACK - d),
    "door": lambda u, v, d: (u, v, -1 + d),
}
# Where the ribs stand: clear of the windows and the hatch
RIBS = (0.95, 1.85, 2.8)
NORMAL = {"left": 0, "right": 0, "back": 1, "door": 1}
walls = []


def wbox(wall, u0, u1, v0, v1, d0, d1, mat, bevel=0.0, segments=2):
    a, b = WALLS[wall](u0, v0, d0), WALLS[wall](u1, v1, d1)
    return c.gbox(walls, a[0], b[0], a[1], b[1], a[2], b[2], mat, bevel, segments)


def nail(wall, u, v, d):
    # Light: at 480×270 a nail is under a pixel, and there are hundreds
    c.stud(walls, G(*WALLS[wall](u, v, d)), 0.006, NAIL, flat_axis=NORMAL[wall], segments=6, rings=3)


def backing(wall, u0, u1, v0, v1):
    """The wall itself, behind the planks: what the gaps between them show."""
    wbox(wall, u0, u1, v0, v1, -0.05, 0.0, BACKING)


def planks(wall, u0, u1, v0, v1):
    """Upright planks with a gap between them, each of its own thickness and
    tone, some cut short, nailed near both ends."""
    u = u0
    while u1 - u > 0.02:
        w = min(WALL_RNG.uniform(0.10, 0.15), u1 - u)
        if u1 - (u + w) < 0.06:
            w = u1 - u
        top = v1 - (WALL_RNG.uniform(0.02, 0.06) if WALL_RNG.random() < 0.12 else 0)
        depth = 0.016 + WALL_RNG.uniform(-0.003, 0.003)
        wbox(wall, u + 0.0025, u + w - 0.0025, v0, top, 0, depth, WALL_RNG.choice(PLANKS), bevel=0.0025, segments=1)
        if top - v0 > 0.15:
            for v in (v0 + 0.05, top - 0.05):
                nail(wall, u + w / 2, v, depth)
        u += w


def rail(wall, u0, u1, v):
    """A rail of two steps across the wall."""
    wbox(wall, u0, u1, v - 0.025, v + 0.025, 0, 0.024, FRAME, bevel=0.004)
    wbox(wall, u0, u1, v - 0.0125, v + 0.0125, 0.024, 0.036, FRAME, bevel=0.004)


# Side walls: planks round the window, rails at the sill and over the window
WIN_U0, WIN_U1, WIN_V0, WIN_V1 = -0.1, 0.45, 0.85, 1.45
for side in ("left", "right"):
    backing(side, -1, BACK, 0, WIN_V0)
    backing(side, -1, BACK, WIN_V1, 1.9)
    backing(side, -1, WIN_U0, WIN_V0, WIN_V1)
    backing(side, WIN_U1, BACK, WIN_V0, WIN_V1)
    planks(side, -1, BACK, 0.12, WIN_V0)
    planks(side, -1, BACK, WIN_V1, 1.82)
    planks(side, -1, WIN_U0, WIN_V0, WIN_V1)
    planks(side, WIN_U1, BACK, WIN_V0, WIN_V1)
    # The window: lining inside the opening, a frame round it and a sill. Both
    # stay within 4.5 cm of the wall, behind the cloth of the right window.
    wbox(side, WIN_U0, WIN_U1, WIN_V0, WIN_V0 + 0.02, -0.05, 0.02, FRAME)
    wbox(side, WIN_U0, WIN_U1, WIN_V1 - 0.02, WIN_V1, -0.05, 0.02, FRAME)
    wbox(side, WIN_U0, WIN_U0 + 0.02, WIN_V0, WIN_V1, -0.05, 0.02, FRAME)
    wbox(side, WIN_U1 - 0.02, WIN_U1, WIN_V0, WIN_V1, -0.05, 0.02, FRAME)
    for u0, u1 in ((WIN_U0 - 0.07, WIN_U0), (WIN_U1, WIN_U1 + 0.07)):
        wbox(side, u0, u1, WIN_V0, WIN_V1, 0, 0.04, FRAME, bevel=0.005)
    wbox(side, WIN_U0 - 0.07, WIN_U1 + 0.07, WIN_V1, WIN_V1 + 0.05, 0, 0.022, FRAME, bevel=0.003)
    wbox(side, WIN_U0 - 0.1, WIN_U1 + 0.1, WIN_V0 - 0.04, WIN_V0 + 0.02, 0, 0.045, FRAME, bevel=0.006)
    for v in (0.85, 1.47):
        rail(side, -1, WIN_U0 - 0.1, v)
        rail(side, WIN_U1 + 0.1, BACK, v)

# Ribs up the side walls, each pair joined by a beam under the roof
for z in RIBS:
    for side in ("left", "right"):
        wbox(side, z - 0.035, z + 0.035, 0.12, 1.84, 0, 0.045, BEAM, bevel=0.007)
    c.gbox(walls, -HALF, HALF, 1.84, 1.9, z - 0.045, z + 0.045, BEAM, bevel=0.008)

# Back wall, behind the bench
backing("back", -HALF, HALF, 0, 1.9)
for v0, v1 in ((0.12, 0.85), (0.85, 1.45), (1.45, 1.82)):
    planks("back", -HALF, HALF, v0, v1)
rail("back", -HALF, HALF, 0.85)
rail("back", -HALF, HALF, 1.47)
for u in (-0.5, 0.5):
    wbox("back", u - 0.035, u + 0.035, 0.12, 1.8, 0, 0.045, BEAM, bevel=0.007)

# The door's wall: planks on both sides and over the opening, a casing round it
DOOR_U, DOOR_V = 0.35, 1.6
backing("door", -HALF, -DOOR_U, 0, 1.9)
backing("door", DOOR_U, HALF, 0, 1.9)
backing("door", -DOOR_U, DOOR_U, DOOR_V, 1.9)
for u0, u1 in ((-HALF, -DOOR_U), (DOOR_U, HALF)):
    for v0, v1 in ((0.12, 0.85), (0.85, 1.45), (1.45, 1.82)):
        planks("door", u0, u1, v0, v1)
planks("door", -DOOR_U, DOOR_U, DOOR_V, 1.82)
for u0, u1 in ((-HALF, -0.44), (0.44, HALF)):
    rail("door", u0, u1, 0.85)
    rail("door", u0, u1, 1.47)
for u0, u1 in ((-0.44, -DOOR_U), (DOOR_U, 0.44)):
    wbox("door", u0, u1, 0, 1.69, 0, 0.045, FRAME, bevel=0.006)
wbox("door", -0.47, 0.47, DOOR_V, 1.71, 0, 0.05, FRAME, bevel=0.006)
wbox("door", -0.5, 0.5, 1.71, 1.74, 0, 0.065, FRAME, bevel=0.005)

# Skirting and cornice all round, posts in the corners
for wall in WALLS:
    lo, hi = (-HALF, HALF) if wall in ("door", "back") else (-1, BACK)
    for u0, u1 in ([(lo, -0.44), (0.44, hi)] if wall == "door" else [(lo, hi)]):
        wbox(wall, u0, u1, 0, 0.12, 0, 0.03, FRAME, bevel=0.004)
        wbox(wall, u0, u1, 0.1, 0.125, 0.03, 0.04, FRAME, bevel=0.003)
    wbox(wall, lo, hi, 1.82, 1.9, 0, 0.04, FRAME, bevel=0.005)
    wbox(wall, lo, hi, 1.8, 1.83, 0.04, 0.055, FRAME, bevel=0.004)
for sx in (-1, 1):
    for sz, z in ((-1, -0.96), (1, BACK - 0.04)):
        x = sx * (HALF - 0.04)
        c.gbox(walls, x - 0.04, x + 0.04, 0, 1.9, z - 0.04, z + 0.04, BEAM, bevel=0.008)
        for y in (0.3, 0.6, 1.1, 1.65):
            c.stud(walls, G(x - 0.042 * sx, y, z), 0.007, NAIL, flat_axis=0, segments=6, rings=3)
            c.stud(walls, G(x, y, z - 0.042 * sz), 0.007, NAIL, flat_axis=1, segments=6, rings=3)

c.export(c.join("Walls", walls), c.output_path("walls.glb"))

# --- Door -------------------------------------------------------------------
# Laid out from the hinge: x 0 to 0.7, y 0 to 1.6, z -0.02 to 0.02, inside +z.
DW, DH, DT = 0.7, 1.6, 0.04
door = []
widths = [0.12, 0.11, 0.125, 0.115, 0.11, 0.12]
u = 0.0
for w in widths:
    w *= DW / sum(widths)
    face = DT / 2 + DOOR_RNG.uniform(-0.003, 0.002)
    c.gbox(door, u + 0.002, u + w - 0.002, 0.005, DH - 0.005, -DT / 2, face, DOOR_RNG.choice(PLANKS), bevel=0.003)
    u += w
c.gbox(door, 0.004, DW - 0.004, 0.01, DH - 0.01, -DT / 2, DT / 2 - 0.006, BACKING)
# The ironwork stays in front of the hinge's axis (x >= 0): behind it, the
# knuckles sank into the casing beside the opening.
for y in (0.22, 0.8, 1.38):
    c.gbox(door, 0.0, 0.63, y - 0.025, y + 0.025, DT / 2, DT / 2 + 0.006, IRON, bevel=0.002)
    # A diamond at the strap's loose end
    bpy.ops.mesh.primitive_cube_add(size=0.05, location=G(0.635, y, DT / 2 + 0.003))
    tip = bpy.context.active_object
    tip.scale = (1, 1, 0.12)
    tip.rotation_euler = (0, 45 * c.DEG, 0)
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    c.finish(tip, IRON, door)
    for x in (0.05, 0.17, 0.29, 0.41, 0.53):
        c.stud(door, G(x, y, DT / 2 + 0.006), 0.008, RIVET, flat_axis=1)
    bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.014, depth=0.09, location=G(0.016, y, DT / 2 + 0.004))
    c.finish(bpy.context.active_object, IRON, door, smooth=True)
# Ring pull and bolt, on the side that opens
c.gbox(door, 0.58, 0.66, 0.9, 1.02, DT / 2, DT / 2 + 0.006, IRON, bevel=0.002)
c.stud(door, G(0.62, 0.99, DT / 2 + 0.008), 0.012, RIVET, flat_axis=1)
bpy.ops.mesh.primitive_torus_add(major_radius=0.04, minor_radius=0.006, location=G(0.62, 0.95, DT / 2 + 0.016),
                                 rotation=(70 * c.DEG, 0, 0), major_segments=20, minor_segments=6)
c.finish(bpy.context.active_object, IRON, door, smooth=True)
c.gbox(door, 0.52, 0.66, 1.1, 1.14, DT / 2, DT / 2 + 0.008, IRON, bevel=0.002)
# The bar stops short of the leaf's edge: the door swings out, and past the
# edge it would cut through the frame as it opens
c.gbox(door, 0.5, 0.69, 1.113, 1.127, DT / 2 + 0.008, DT / 2 + 0.02, IRON, bevel=0.003)
c.export(c.join("Door", door), c.output_path("door.glb"))

# --- Hatch ------------------------------------------------------------------
# Built in place, round the Hatch node's middle, and moved to it at the end.
HX, HY, HZ = 0.55, 1.89, 0.2
HS = 0.225  # half the opening's side
hatch = []
for x0, x1, z0, z1 in ((-HS - 0.06, -HS, -HS - 0.06, HS + 0.06), (HS, HS + 0.06, -HS - 0.06, HS + 0.06),
                       (-HS, HS, -HS - 0.06, -HS), (-HS, HS, HS, HS + 0.06)):
    c.gbox(hatch, HX + x0, HX + x1, 1.855, 1.9, HZ + z0, HZ + z1, FRAME, bevel=0.005)
x = -HS
for w in (0.115, 0.11, 0.12, 0.105):
    w *= 2 * HS / 0.45
    c.gbox(hatch, HX + x + 0.002, HX + x + w - 0.002, 1.872 + HATCH_RNG.uniform(-0.002, 0.002), 1.9,
           HZ - HS + 0.004, HZ + HS - 0.004, HATCH_RNG.choice(PLANKS), bevel=0.0025)
    x += w
for xs in (-0.12, 0.12):
    c.gbox(hatch, HX + xs - 0.02, HX + xs + 0.02, 1.866, 1.872, HZ - HS + 0.03, HZ + HS + 0.03, IRON, bevel=0.002)
    for zs in (-0.15, -0.05, 0.05, 0.15):
        c.stud(hatch, G(HX + xs, 1.866, HZ + zs), 0.007, RIVET, flat_axis=2)
    bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.012, depth=0.07,
                                        location=G(HX + xs, 1.868, HZ + HS + 0.03), rotation=(0, 90 * c.DEG, 0))
    c.finish(bpy.context.active_object, IRON, hatch)
c.gbox(hatch, HX - 0.04, HX + 0.04, 1.866, 1.872, HZ - 0.04, HZ + 0.04, IRON, bevel=0.002)
bpy.ops.mesh.primitive_torus_add(major_radius=0.035, minor_radius=0.006, location=G(HX, 1.832, HZ),
                                 major_segments=20, minor_segments=6, rotation=(90 * c.DEG, 0, 90 * c.DEG))
c.finish(bpy.context.active_object, IRON, hatch, smooth=True)
hatch_model = c.join("Hatch", hatch)
c.move_origin(hatch_model, G(HX, HY, HZ))
c.export(hatch_model, c.output_path("hatch.glb"))
