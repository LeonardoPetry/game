# The cabin's periscope (card #124): a riveted iron flange on the roof, a slim
# tube of tarnished brass with two iron clamps, two leather grips on hinges, and
# an eyepiece with a leather cup, after arte/cabine/referencia/periscopio.jpg.
# It replaces the two boxes of card #42 and keeps their place: the eyepiece at
# the same height, its cup no nearer the eyes than the box's face was, and the
# bottom over the head of whoever walks under it.
#
# Its origin is on the roof, in the middle of the flange, and the eyepiece faces
# the game's +Z, where the scene's PeriscopeSpot puts the eyes.
#
# Changed from the reference on purpose: the tube is shorter for its width,
# because the cabin has only 0.48 m between the roof and the eyepiece; the grips
# are shorter, so that only their last centimetre is past where the sight finds
# the periscope; and of the four knobs one is left, since the others would be
# about a pixel wide.
# Left out: the collision. The player walks under it (the scene has none).
#
# Run: see tools/blender/LEIAME.md.
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402

c.reset_scene()
BRASS = c.material("tube", "#8C6954", metallic=0.6, rough=0.5, surface="brass")
IRON = c.material("iron", "#362720", metallic=0.6, rough=0.6, surface="iron")
LEATHER = c.material("grip", "#46322A", rough=0.6, surface="leather")
CUP = c.material("cup", "#2D1914", rough=0.6, two_sided=True, surface="leather")
# Pieces no bigger than two of the surfaces' pixels (1.6 cm) stay plain, like the
# door's rivets: each would take a pixel at random, and twins come out unlike.
SMALL_BRASS = c.material("small_brass", "#8C6954", metallic=0.6, rough=0.5)
SMALL_IRON = c.material("small_iron", "#362720", metallic=0.6, rough=0.6)
RIVET = c.material("rivet", "#6F5244", metallic=0.6, rough=0.45)
LENS = c.material("lens", "#070302", rough=0.15)
parts = []

TUBE = 0.029
# Height of the eyepiece's axis under the roof: the scene's PeriscopeSpot
# (1.46 m) under its ceiling (1.9 m).
EYE = -0.44


def turned(profile, mat, axis="Z", at=(0, 0, 0), sides=20):
    """A part turned on a lathe: (radius, height) points along an axis of the
    game: "Z" toward the player, "Y" up. The points run so the outside is on
    the left of the way up."""
    bm = bmesh.new()
    rings = []
    for radius, height in profile:
        rings.append([bm.verts.new((radius * math.cos(math.tau * i / sides), radius * math.sin(math.tau * i / sides), height))
                      for i in range(sides)])
    for low, high in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((low[i], low[j], high[j], high[i]))
    mesh = bpy.data.meshes.new("turned")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("turned", mesh)
    bpy.context.collection.objects.link(obj)
    if axis == "Z":
        obj.data.transform(Matrix.Rotation(math.pi / 2, 4, "X"))
    obj.location = c.G(*at)
    c.finish(obj, mat, parts, smooth=True)
    # Round walls smooth, rims sharp: without it a rim's shade spreads over the wall
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    return obj


def ring(radius, low, high, mat, axis="Y", at=(0, 0, 0), edge=0.0015):
    """A closed drum with its rims cut at an angle."""
    return turned([(0.0005, low), (radius - edge, low), (radius, low + edge), (radius, high - edge),
                   (radius - edge, high), (0.0005, high)], mat, axis, at)


# The flange on the roof, with its rivets, and the socket the tube goes into
ring(0.07, -0.011, 0.0, IRON, edge=0.003)
ring(0.038, -0.062, -0.011, IRON, edge=0.002)
ring(0.041, -0.066, -0.057, IRON)
for i in range(8):
    a = math.tau * (i + 0.5) / 8
    c.stud(parts, c.G(0.055 * math.cos(a), -0.011, 0.055 * math.sin(a)), 0.0055, RIVET, flat_axis=2)
for i in range(8):
    a = math.tau * i / 8
    c.stud(parts, c.G(0.038 * math.cos(a), -0.046, 0.038 * math.sin(a)), 0.0045, RIVET)

# The tube, and the two clamps with their ears at the sides
ring(TUBE, -0.41, -0.05, BRASS)
for y in (-0.15, -0.255):
    ring(TUBE + 0.005, y - 0.009, y + 0.009, IRON)
    for side in (-1, 1):
        c.gbox(parts, side * 0.03, side * 0.047, y - 0.007, y + 0.007, -0.005, 0.005, SMALL_IRON, bevel=0.0015)
        c.stud(parts, c.G(side * 0.041, y, 0.005), 0.004, RIVET, flat_axis=1)

# The collar of the grips, the hinges, and the grips folded down at the sides
HINGE = -0.33
ring(TUBE + 0.007, HINGE - 0.017, HINGE + 0.017, IRON, edge=0.002)
for side in (-1, 1):
    for z in (-0.007, 0.007):
        c.gbox(parts, side * 0.032, side * 0.054, HINGE - 0.009, HINGE + 0.009, z - 0.002, z + 0.002, SMALL_IRON, bevel=0.001)
    c.stud(parts, c.G(side * 0.048, HINGE, 0.009), 0.0045, RIVET, flat_axis=1)
    # Out and down from the hinge, along the grip's own axis
    down = math.radians(35)
    turn = Matrix.Rotation(side * (math.pi / 2 + down), 4, "Y")
    hinge = c.G(side * 0.048, HINGE, 0)
    for profile, mat in (
        ([(0.0005, 0.0), (0.005, 0.0), (0.005, 0.024), (0.0005, 0.024)], SMALL_IRON),
        ([(0.0005, 0.018), (0.0125, 0.018), (0.0125, 0.025), (0.0005, 0.025)], SMALL_BRASS),
        ([(0.0105, 0.024), (0.0125, 0.04), (0.0125, 0.062), (0.0105, 0.072)], LEATHER),
        ([(0.0005, 0.071), (0.013, 0.071), (0.013, 0.078), (0.008, 0.083), (0.0005, 0.084)], SMALL_BRASS),
    ):
        part = turned(profile, mat, axis="Y", sides=12)
        part.matrix_world = Matrix.Translation(hinge) @ turn

# The eyepiece: a collar, the prism's box with a screw at each corner of its
# sides, the round lid behind, the knob, and the barrel with its milled ring
ring(TUBE + 0.005, EYE + 0.032, EYE + 0.046, BRASS)
c.gbox(parts, -0.035, 0.035, EYE - 0.035, EYE + 0.035, -0.045, 0.02, BRASS, bevel=0.003)
for side in (-1, 1):
    for y in (-0.026, 0.026):
        for z in (-0.036, 0.011):
            c.stud(parts, c.G(side * 0.035, EYE + y, z), 0.0035, RIVET, flat_axis=0)
ring(0.026, -0.053, -0.044, BRASS, axis="Z", at=(0, EYE, 0))
knob = turned([(0.0005, 0.0), (0.005, 0.0), (0.005, 0.01), (0.014, 0.01), (0.014, 0.02), (0.0005, 0.02)], SMALL_BRASS,
              axis="Y", sides=12)
knob.matrix_world = Matrix.Translation(c.G(0.034, EYE - 0.004, -0.012)) @ Matrix.Rotation(math.pi / 2, 4, "Y")
ring(0.024, 0.018, 0.036, BRASS, axis="Z", at=(0, EYE, 0))
ring(0.029, 0.034, 0.043, BRASS, axis="Z", at=(0, EYE, 0))

# The lens in its brass rim, and the cup around it: leather that opens toward
# the face, uneven at the lip as if worn by it
ring(0.0165, 0.040, 0.047, LENS, axis="Z", at=(0, EYE, 0))
turned([(0.0205, 0.043), (0.0205, 0.049), (0.0165, 0.049), (0.0165, 0.043)], BRASS, axis="Z", at=(0, EYE, 0))
cup = turned([(0.026, 0.041), (0.027, 0.048), (0.031, 0.056), (0.039, 0.063), (0.041, 0.066), (0.038, 0.067),
              (0.031, 0.061), (0.026, 0.053), (0.0225, 0.045)], CUP, axis="Z", at=(0, EYE, 0), sides=24)
for vert in cup.data.vertices:
    out = Vector((vert.co.x, vert.co.z))
    flare = max(0.0, (out.length - 0.027) / 0.014)
    a = math.atan2(out.y, out.x)
    out *= 1 + flare * (0.05 * math.sin(3 * a + 0.6) + 0.04 * math.sin(2 * a - 0.9))
    vert.co.x, vert.co.z = out

c.export(c.join("Periscope", parts), c.output_path("periscope.glb"))
