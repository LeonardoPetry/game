# The cabin's bench (card #117): a carriage bench with the measures of the box
# it replaces (1.6 m wide, seat at 0.45 m, 0.5 m deep), buttoned leather on the
# seat and the back, a chest of dark wood under the seat with two framed panels,
# cut-out side boards and a row of brass tacks.
#
# The buttoning is shape, not texture: each button sinks the leather around it
# and the folds run from button to button in diamonds, as on the leather of
# card #76 (arte/cabine/originais/cabine_banco_couro.jpg).
#
# Its origin is on the floor, under the middle of its footprint, and its front
# faces the game's -Z, as the bench stands against the back wall.
#
# Left out on purpose: the collision (the scene keeps its box) and a texture on
# the buttons and the tacks, which are about a pixel wide.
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
LEATHER = c.material("leather", "#362720", rough=0.5, coat=0.25, surface="leather")
BUTTON = c.material("button", "#211511", rough=0.45)
WOOD = c.material("chest", "#211511", rough=0.75, surface="wood")
WORN_WOOD = c.material("worn", "#46322A", rough=0.7, surface="wood")
BRASS = c.material("brass", "#8C6954", metallic=0.85, rough=0.45)
parts = []

# Built with the front toward Blender's -Y; turned round at the end so the front
# goes to +Y, which the glTF export takes to the game's -Z.
W, D = 1.6, 0.5
SIDE = 0.04
X_IN = W / 2 - SIDE
Y_FRONT, Y_BACK = -D / 2, D / 2


def smoothstep(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def cushion(size, center, radius, tuft_axis, tuft_sign, spacing, depth, fold, puff, step=0.01):
    """A buttoned leather cushion: a box with round edges whose front face sinks
    at each button of a diamond lattice, with the folds between the buttons."""
    half = Vector(size) / 2
    bm = bmesh.new()
    # Six grids of the same step, stitched: the same density all round
    for axis in range(3):
        u_ax, v_ax = [a for a in range(3) if a != axis]
        nu = max(2, round(size[u_ax] / step))
        nv = max(2, round(size[v_ax] / step))
        for sign in (-1, 1):
            grid = []
            for i in range(nu + 1):
                row = []
                for j in range(nv + 1):
                    p = [0.0, 0.0, 0.0]
                    p[axis] = sign * half[axis]
                    p[u_ax] = -half[u_ax] + size[u_ax] * i / nu
                    p[v_ax] = -half[v_ax] + size[v_ax] * j / nv
                    row.append(bm.verts.new(p))
                grid.append(row)
            for i in range(nu):
                for j in range(nv):
                    quad = [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
                    bm.faces.new(quad if sign > 0 else quad[::-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    u_ax, v_ax = [a for a in range(3) if a != tuft_axis]
    lu, lv = spacing
    inner = Vector([h - radius for h in half])
    margin = radius + 0.035
    k = math.sqrt(1 / lu ** 2 + 1 / lv ** 2)

    def tufting(u, v):
        """How far the leather moves along the face at (u, v): it puffs out,
        sinks at the buttons and the folds, and evens out near the edges."""
        edge = min(half[u_ax] - abs(u), half[v_ax] - abs(v))
        weight = smoothstep((edge - radius * 0.5) / margin)
        U, V = u / lu, v / lv
        i0, j0 = math.floor(U), math.floor(V)
        button = min(math.hypot((U - i) * lu, (V - j) * lv)
                     for i in (i0, i0 + 1) for j in (j0, j0 + 1) if (i + j) % 2 == 0)
        a, b = (U - V) / 2, (U + V) / 2
        crease = min(abs(a - round(a)), abs(b - round(b))) * 2 / k
        sink = depth * math.exp(-(button / (lu * 0.28)) ** 2) + fold * math.exp(-(crease / 0.006) ** 2)
        return weight * (puff - sink)

    for vert in bm.verts:
        p = vert.co.copy()
        # Round edges: the box pushed onto the rounded box
        clamped = Vector([max(-inner[a], min(inner[a], p[a])) for a in range(3)])
        out = p - clamped
        if out.length > 1e-9:
            p = clamped + out.normalized() * radius
        # The buttoning, on the front face only, fading near its edges
        if p[tuft_axis] * tuft_sign > half[tuft_axis] - radius * 0.5:
            p[tuft_axis] += tuft_sign * tufting(p[u_ax], p[v_ax])
        vert.co = p
    mesh = bpy.data.meshes.new("cushion")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("cushion", mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = center
    c.finish(obj, LEATHER, parts, smooth=True)
    # The flat stretches of the grid carry little: most of its triangles can go
    obj.modifiers.new("fewer_triangles", "DECIMATE").ratio = 0.2

    buttons = []
    for i in range(-40, 41):
        for j in range(-40, 41):
            if (i + j) % 2:
                continue
            u, v = i * lu, j * lv
            if abs(u) > half[u_ax] - margin * 0.9 or abs(v) > half[v_ax] - margin * 0.9:
                continue
            p = Vector((0, 0, 0))
            p[u_ax], p[v_ax] = u, v
            # On the leather where it sinks most, half its thickness showing
            p[tuft_axis] = tuft_sign * (half[tuft_axis] + tufting(u, v) + 0.002)
            buttons.append(c.stud(parts, Vector(center) + p, 0.009, BUTTON, flat_axis=tuft_axis, flat=0.45))
    return obj, buttons


# Side boards: a low arm at the front rising to the back's top rail
PROFILE = [(Y_FRONT, 0.0), (Y_BACK, 0.0), (Y_BACK, 1.04), (Y_BACK - 0.1, 1.04),
           (Y_FRONT + 0.2, 0.64), (Y_FRONT + 0.02, 0.62), (Y_FRONT, 0.58)]
for x in (-W / 2, X_IN):
    bm = bmesh.new()
    face = bm.faces.new([bm.verts.new((x, y, z)) for y, z in PROFILE])
    extruded = bmesh.ops.extrude_face_region(bm, geom=[face])
    for vert in [g for g in extruded["geom"] if isinstance(g, bmesh.types.BMVert)]:
        vert.co.x += SIDE
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new("side")
    bm.to_mesh(mesh)
    bm.free()
    side = bpy.data.objects.new("side", mesh)
    bpy.context.collection.objects.link(side)
    c.finish(side, WOOD, parts, bevel=0.008, segments=3)

# The chest under the seat: plinth, body, the frame of its two panels, the lid
c.box(parts, (-X_IN, Y_FRONT + 0.015, 0.0), (X_IN, Y_BACK, 0.05), WORN_WOOD, bevel=0.004)
c.box(parts, (-X_IN, Y_FRONT + 0.03, 0.05), (X_IN, Y_BACK, 0.29), WOOD, bevel=0.004)
for z in (0.07, 0.27):
    c.box(parts, (-X_IN + 0.04, Y_FRONT + 0.02, z - 0.008), (X_IN - 0.04, Y_FRONT + 0.032, z + 0.008),
          WORN_WOOD, bevel=0.003)
for x in (-X_IN + 0.04, -0.008, X_IN - 0.056):
    c.box(parts, (x, Y_FRONT + 0.02, 0.07), (x + 0.016, Y_FRONT + 0.032, 0.27), WORN_WOOD, bevel=0.003)
c.box(parts, (-X_IN, Y_FRONT + 0.01, 0.29), (X_IN, Y_BACK, 0.31), WORN_WOOD, bevel=0.004)

# Brass tacks along the lid's edge
x = -X_IN + 0.03
while x < X_IN - 0.02:
    c.stud(parts, (x, Y_FRONT + 0.009, 0.30), 0.006, BRASS, flat_axis=1)
    x += 0.045

# The wooden back behind the leather, and its top rail
c.box(parts, (-X_IN, Y_BACK - 0.025, 0.31), (X_IN, Y_BACK, 1.0), WOOD, bevel=0.004)
c.box(parts, (-W / 2, Y_BACK - 0.06, 1.0), (W / 2, Y_BACK, 1.04), WORN_WOOD, bevel=0.006)

# Seat and back of buttoned leather
SEAT_D = 0.44
cushion((2 * X_IN - 0.01, SEAT_D, 0.14), (0, Y_FRONT + 0.01 + SEAT_D / 2, 0.38),
        radius=0.035, tuft_axis=2, tuft_sign=1, spacing=(0.1, 0.09), depth=0.022, fold=0.006, puff=0.008)
back, back_buttons = cushion((2 * X_IN - 0.01, 0.11, 0.56), (0, 0, 0),
                             radius=0.035, tuft_axis=1, tuft_sign=-1, spacing=(0.1, 0.085),
                             depth=0.024, fold=0.006, puff=0.01)
# The back leans 8° back, its top against the wooden back: leaning from the
# wood at its foot, the top went 6 cm past the bench and into the cabin's wall.
# Its lower back corner (0, +0.055, -0.28 in its own space) sits on the seat.
LEAN = 8 * c.DEG
lean = Matrix.Rotation(-LEAN, 3, "X")
foot = Y_BACK - 0.028 - 0.56 * math.sin(LEAN)
anchor = Vector((0, foot, 0.45)) - lean @ Vector((0, 0.055, -0.28))
for obj in [back] + back_buttons:
    obj.location = anchor + lean @ obj.location
    obj.rotation_euler.x = -LEAN

bench = c.join("Bench", parts)
bench.data.transform(Matrix.Rotation(math.pi, 4, "Z"))
c.export(bench, c.output_path("bench.glb"))
