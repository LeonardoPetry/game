# The props of the refuge's camp (card #97; docs/brainstorm.md, "O acampamento
# em 3D"): the fire's pit with its pot, the logs to sit on, the fence, the broken
# cart, barrels, crates and sacks, the merchant's empty stall, the lamp posts, the
# clothesline, the dead trees, the steps of the carriage and the Feira far off.
# They follow the refuge's painted layers (assets/graphics/stage/feira/near.png
# and middle.png), which drew this same camp flat.
#
# Worn on purpose: every plank is bent, chipped and split by noise, from fixed
# seeds, because a straight box is what made the first draft read as a draft.
# Each vertex carries how much of the sky it sees (occlude), so the joints and the
# undersides stay dark where the engine's own occlusion, at 480x270, is too
# coarse for them.
#
# Each .glb has its origin on the ground, under its middle, unless said below.
# What the game marks as red (rags, flags, the lamps' glass) is an object of its
# own whose name starts with "red_": the palette's reds stay out of the models
# (common.py), and the scene gives them their colour.
#
# Left out on purpose: the flames, the lights and the collisions, which are the
# scene's (game/refuge/camp.gd), and the carriage.
#
# Run: see tools/blender/LEIAME.md. After "--": the output folder, or none, and
# the names of the props to build, or none for all.
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402

FOLDER = os.path.join(c.ROOT, "assets", "graphics", "refuge")
RAYS = 28
UP = Vector((0, 0, 1))


class Kit:
    """One prop being built: its materials, its random draws and its parts."""

    def __init__(self, name):
        c.reset_scene()
        self.name = name
        self.rng = random.Random(name)
        self.parts = []
        self.reds = []
        m = c.material
        self.wood = m("wood", "#563C31", rough=0.85, surface="wood")
        self.pale = m("pale", "#6F5244", rough=0.85, surface="wood")
        self.dark = m("dark", "#362720", rough=0.85, surface="wood")
        self.cut = m("cut", "#8C6954", rough=0.9, surface="wood")
        self.bark = m("bark", "#46322A", rough=0.95, surface="bark")
        self.stone = m("stone", "#563C31", rough=0.8, surface="stone")
        self.char = m("char", "#180F0C", rough=0.7, surface="bark")
        self.ash = m("ash", "#6F5244", rough=1.0, surface="stone")
        self.iron = m("iron", "#362720", metallic=0.5, rough=0.5, surface="iron")
        self.cloth = m("cloth", "#8C6954", rough=1.0, two_sided=True, surface="cloth")
        self.cloth_dark = m("cloth_dark", "#563C31", rough=1.0, two_sided=True, surface="cloth")
        self.sack = m("sack", "#8C6954", rough=1.0, surface="cloth")
        self.rope = m("rope", "#8C6954", rough=1.0, surface="straw")
        self.straw = m("straw", "#8C6954", rough=1.0, two_sided=True, surface="straw")
        self.black = m("hollow", "#070302", rough=1.0)
        self.mask = m("mask", "#B68F75", rough=0.5)

    def r(self, a, b):
        return self.rng.uniform(a, b)

    def seed(self):
        return Vector((self.r(-90, 90), self.r(-90, 90), self.r(-90, 90)))

    # --- shapes. Each is made along its own Z and then placed, so the grain
    # (common.lay_surface) runs along it however it leans.

    def mesh(self, verts, faces, mat, at=None, smooth=False, into=None):
        data = bpy.data.meshes.new("part")
        data.from_pydata([tuple(v) for v in verts], [], faces)
        data.update()
        obj = bpy.data.objects.new("part", data)
        bpy.context.collection.objects.link(obj)
        if at is not None:
            obj.matrix_world = at
        return c.finish(obj, mat, self.parts if into is None else into, smooth=smooth)

    def plank(self, a, b, width, thick, mat, face=None, chip=0.05, bend=0.008, cells=4):
        """A worn board from a to b, its wide side turned to `face`: bent, with
        uneven edges and splintered ends."""
        a, b = Vector(a), Vector(b)
        at = along(a, b, face)
        length = (b - a).length
        rows = max(2, round(length / 0.16))
        s = self.seed()
        slope = [self.r(-chip, chip * 0.3) for _ in range(cells + 1)], [self.r(-chip, chip * 0.3) for _ in range(cells + 1)]
        verts = []
        for i in range(rows + 1):
            t = i / rows
            z = t * length
            sway = noise.noise(s + Vector((0, 0, z * 1.4))) * bend * 2
            lift = noise.noise(s + Vector((7, 0, z * 1.1))) * bend * 2
            for side in (-1, 1):
                for j in range(cells + 1):
                    u = j / cells * 2 - 1
                    edge = noise.noise(s + Vector((u * 3, side * 2, z * 5))) * width * 0.05 * abs(u)
                    x = u * width / 2 + edge + sway
                    y = side * thick / 2 * (1 - 0.25 * abs(u) ** 6) + lift
                    y += side * noise.noise(s + Vector((x * 22, side, z * 2.5))) * thick * 0.14
                    end = -slope[0][j] if i == 0 else (slope[1][j] if i == rows else 0)
                    verts.append((x, y, z + end))
        n = cells + 1
        ring = lambda i: [i * 2 * n + j for j in range(n)] + [i * 2 * n + n + j for j in reversed(range(n))]  # noqa: E731
        faces = []
        for i in range(rows):
            low, high = ring(i), ring(i + 1)
            for k in range(2 * n):
                q = (k + 1) % (2 * n)
                faces.append((low[k], low[q], high[q], high[k]))
        for i, flip in ((0, True), (rows, False)):
            for j in range(cells):
                quad = [i * 2 * n + j, i * 2 * n + j + 1, i * 2 * n + n + j + 1, i * 2 * n + n + j]
                faces.append(quad[::-1] if flip else quad)
        return self.mesh(verts, faces, mat, at)

    def tube(self, points, radii, mat, sides=7, rough=0.0, caps=None, smooth=True, into=None):
        """A round, uneven rod through the points; caps gives its ends a material."""
        points = [Vector(p) for p in points]
        origin = Matrix.Translation(points[0]) @ turn_to(points[-1] - points[0]).to_4x4()
        back = origin.inverted()
        local = [back @ p for p in points]
        s = self.seed()
        verts, faces = [], []
        axis = None
        for i, p in enumerate(local):
            ahead = (local[min(i + 1, len(local) - 1)] - local[max(i - 1, 0)]).normalized()
            if axis is None:
                axis = ahead.orthogonal().normalized()
            axis = (axis - ahead * axis.dot(ahead)).normalized()
            other = ahead.cross(axis)
            for k in range(sides):
                angle = 2 * math.pi * k / sides
                out = axis * math.cos(angle) + other * math.sin(angle)
                bump = 1 + rough * noise.noise(s + out * 1.7 + Vector((0, 0, p.z * 4))) * 2
                verts.append(p + out * radii[i] * bump)
        for i in range(len(local) - 1):
            for k in range(sides):
                q = (k + 1) % sides
                faces.append((i * sides + k, i * sides + q, (i + 1) * sides + q, (i + 1) * sides + k))
        last = (len(local) - 1) * sides
        if caps is None:
            faces += [tuple(reversed(range(sides))), tuple(range(last, last + sides))]
        obj = self.mesh(verts, faces, mat, origin, smooth=smooth, into=into)
        if caps is not None:
            for start, flip in ((0, True), (last, False)):
                ring = [Vector(v) for v in verts[start:start + sides]]
                middle = sum(ring, Vector()) / sides + Vector((0, 0, 0.012 if flip else -0.012))
                fan = [(k, (k + 1) % sides, sides) for k in range(sides)]
                self.mesh(ring + [middle], [f[::-1] if flip else f for f in fan], caps, origin)
        return obj

    def rock(self, at, size, mat, flat=0.7, detail=2):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detail, radius=1)
        obj = bpy.context.active_object
        s = self.seed()
        for v in obj.data.vertices:
            p = v.co.copy()
            # Broken planes, then small bumps: a pebble of noise alone is a potato.
            for _ in range(1):
                p *= 1 + 0.28 * noise.noise(s + p * 1.1) + 0.1 * noise.noise(s + p * 3.3)
            for k in range(5):
                n = Vector((noise.noise(s + Vector((k, 0, 0))), noise.noise(s + Vector((0, k, 9))),
                            noise.noise(s + Vector((4, 0, k)))))
                if n.length > 1e-3:
                    n.normalize()
                    over = p.dot(n) - 0.8
                    if over > 0:
                        p -= n * over
            v.co = Vector((p.x, p.y, p.z * flat)) * size
        obj.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(self.r(0, 6.3), 4, "Z")
        return c.finish(obj, mat, self.parts)

    def sheet(self, shape, nu, nv, mat, torn=0.0, ragged=0.0, into=None, at=None):
        """A cloth: shape(u, v) gives each point; torn drops patches of it by
        noise, and ragged eats its lower edge (v = 1)."""
        s = self.seed()
        verts = [shape(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)]
        faces = []
        for j in range(nv):
            for i in range(nu):
                u, v = (i + 0.5) / nu, (j + 0.5) / nv
                if noise.noise(s + Vector((u * 5, v * 5, 0))) > 1 - torn:
                    continue
                if v > 1 - ragged * (0.5 + noise.noise(s + Vector((u * 11, 40, 0)))):
                    continue
                k = j * (nu + 1) + i
                faces.append((k, k + 1, k + nu + 2, k + nu + 1))
        return self.mesh(verts, faces, mat, at, smooth=True, into=into)

    def rope_between(self, a, b, sag, radius=0.012, steps=8):
        points = hanging(a, b, sag, steps)
        self.tube(points, [radius] * len(points), self.rope, sides=5)
        return points

    def nail(self, at, radius=0.012):
        c.stud(self.parts, at, radius, self.iron, segments=5, rings=3)

    def wheel(self, at, radius, spokes=10, missing=()):
        """A cart's wheel in its own XZ plane, its axle along Y."""
        before = len(self.parts)
        n = 28
        wide, deep = 0.07, 0.065
        for mat, inner, outer, half in ((self.wood, radius - deep, radius, wide / 2), (self.iron, radius, radius + 0.012, wide / 2 + 0.003)):
            verts, faces = [], []
            for k in range(n):
                angle = 2 * math.pi * k / n
                for r, y in ((inner, -half), (outer, -half), (outer, half), (inner, half)):
                    jitter = 1 + self.r(-0.006, 0.006)
                    verts.append((math.cos(angle) * r * jitter, y, math.sin(angle) * r * jitter))
            for k in range(n):
                q = (k + 1) % n
                for e in range(4):
                    f = (e + 1) % 4
                    faces.append((k * 4 + e, k * 4 + f, q * 4 + f, q * 4 + e))
            self.mesh(verts, faces, mat)
        for k in range(spokes):
            if k in missing:
                continue
            angle = 2 * math.pi * k / spokes
            out = Vector((math.cos(angle), 0, math.sin(angle)))
            self.tube([out * 0.06, out * radius * 0.5, out * (radius - deep * 0.7)], [0.026, 0.019, 0.022], self.wood, sides=6, rough=0.1)
        self.tube([(0, -0.11, 0), (0, -0.05, 0), (0, 0.05, 0), (0, 0.11, 0)], [0.055, 0.085, 0.085, 0.055], self.dark, sides=10)
        self.tube([(0, -0.14, 0), (0, 0.14, 0)], [0.025, 0.025], self.iron, sides=8)
        for obj in self.parts[before:]:
            obj.matrix_world = at @ obj.matrix_world

    # --- writing it

    def write(self, reach=0.7, ground=True, floor=0.32):
        bpy.context.view_layer.update()
        red = c.join("red_" + self.name, self.reds) if self.reds else None
        body = c.join(self.name, self.parts)
        for obj in filter(None, (body, red)):
            occlude(obj, body, reach, ground, floor)
        args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
        folder = args[0] if args and os.path.isabs(args[0]) else FOLDER
        os.makedirs(folder, exist_ok=True)
        path = os.path.join(folder, self.name + ".glb")
        bpy.ops.object.select_all(action="DESELECT")
        body.select_set(True)
        if red:
            red.select_set(True)
        bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_apply=True,
                                  export_vertex_color="ACTIVE", export_all_vertex_colors=False)
        tris = sum(len(p.vertices) - 2 for o in (body, red) if o for p in o.data.polygons)
        d = body.dimensions
        print(f"MODEL {self.name}.glb tris={tris} size={d.x:.2f}x{d.z:.2f}x{d.y:.2f} (x, y, z do jogo)")


def turn_to(direction):
    return direction.to_track_quat("Z", "Y").to_matrix()


def along(a, b, face=None):
    """The place of a part made along Z, from a to b, its Y turned to `face`."""
    z = (b - a).normalized()
    y = Vector(face) if face is not None else (UP if abs(z.z) < 0.9 else Vector((0, 1, 0)))
    y = (y - z * y.dot(z)).normalized()
    x = y.cross(z)
    m = Matrix((x, y, z)).transposed().to_4x4()
    m.translation = a
    return m


def hanging(a, b, sag, steps):
    a, b = Vector(a), Vector(b)
    return [a.lerp(b, t / steps) - UP * sag * 4 * (t / steps) * (1 - t / steps) for t in range(steps + 1)]


def occlude(obj, blocker, reach, ground, floor):
    """Writes in each corner how open to the sky its side is, from `floor` to 1."""
    mesh = blocker.data
    tree = BVHTree.FromPolygons([v.co for v in mesh.vertices], [p.vertices for p in mesh.polygons])
    rng = random.Random(7)
    rays = []
    while len(rays) < RAYS:
        d = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
        if 0.1 < d.length <= 1:
            rays.append(d.normalized())
    data = obj.data
    colours = data.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    seen = {}
    for poly in data.polygons:
        n = poly.normal
        for loop in poly.loop_indices:
            v = data.loops[loop].vertex_index
            key = (v, round(n.x, 1), round(n.y, 1), round(n.z, 1))
            if key not in seen:
                start = data.vertices[v].co.lerp(poly.center, 0.12) + n * 0.006
                light = 0.0
                for ray in rays:
                    d = ray if ray.dot(n) > 0 else -ray
                    hit = tree.ray_cast(start, d, reach)[3]
                    if ground and d.z < 0:
                        # What is buried sees no sky, and not less than none.
                        down = max(start.z, 0.0) / -d.z
                        if down < reach:
                            hit = min(hit, down) if hit is not None else down
                    light += 1.0 if hit is None else hit / reach
                seen[key] = floor + (1 - floor) * (light / RAYS) ** 1.3
            shade = seen[key]
            colours.data[loop].color = (shade, shade, shade, 1.0)
    data.color_attributes.active_color = colours


# --- the props

def fire_pit():
    """The ring of stones, the ash and the charred wood, under an iron tripod
    with a pot. The fire burns at its middle, 0.15 to 1 m up."""
    k = Kit("fire_pit")
    for i in range(13):
        angle = 2 * math.pi * i / 13 + k.r(-0.09, 0.09)
        far = 0.62 + k.r(-0.03, 0.05)
        k.rock((math.cos(angle) * far, math.sin(angle) * far, 0.05), k.r(0.12, 0.18), k.stone, flat=k.r(0.65, 0.95))
    for i in range(7):
        angle = k.r(0, 6.3)
        k.rock((math.cos(angle) * k.r(0.9, 1.2), math.sin(angle) * k.r(0.9, 1.2), 0.01), k.r(0.03, 0.07), k.stone, detail=1)
    s = k.seed()
    rings, sides = 5, 18
    verts = [(0, 0, 0.1)]
    for i in range(1, rings + 1):
        for j in range(sides):
            angle = 2 * math.pi * j / sides
            far = 0.6 * i / rings
            p = Vector((math.cos(angle) * far, math.sin(angle) * far, 0))
            verts.append((p.x, p.y, 0.1 * (1 - (i / rings) ** 2) + 0.03 * noise.noise(s + p * 7)))
    faces = [(0, 1 + j, 1 + (j + 1) % sides) for j in range(sides)]
    for i in range(rings - 1):
        for j in range(sides):
            q = (j + 1) % sides
            a, b = 1 + i * sides, 1 + (i + 1) * sides
            faces.append((a + j, b + j, b + q, a + q))
    k.mesh(verts, faces, k.ash)
    for i in range(7):
        angle = 2 * math.pi * i / 7 + k.r(-0.2, 0.2)
        out = Vector((math.cos(angle), math.sin(angle), 0))
        foot, tip = out * k.r(0.4, 0.5) + UP * 0.07, -out * k.r(0.0, 0.1) + UP * k.r(0.32, 0.46)
        r = k.r(0.045, 0.065)
        k.tube([foot, foot.lerp(tip, 0.35) + UP * 0.02, foot.lerp(tip, 0.7), tip], [r, r * 1.05, r * 0.9, r * 0.55], k.char, sides=8, rough=0.16)
    top = Vector((0, 0, 1.75))
    for i in range(3):
        angle = 2 * math.pi * i / 3 + 0.5
        foot = Vector((math.cos(angle) * 0.92, math.sin(angle) * 0.92, 0))
        end = top + (top - foot).normalized() * 0.12
        k.tube([foot, foot.lerp(end, 0.5) + Vector((0.01, 0.012, 0)), end], [0.022, 0.02, 0.018], k.iron, sides=6, rough=0.08)
    for i in range(9):
        z = 1.72 - i * 0.052
        turn = Matrix.Rotation(math.pi / 2 * (i % 2), 3, "Z")
        link = [Vector((0, 0, z)) + turn @ Vector((math.cos(t) * 0.014, 0, math.sin(t) * 0.032)) for t in [2 * math.pi * j / 8 for j in range(9)]]
        k.tube(link, [0.0055] * 9, k.iron, sides=4)
    profile = [(0.02, 0.93), (0.13, 0.95), (0.2, 1.02), (0.215, 1.1), (0.185, 1.18), (0.17, 1.205), (0.195, 1.225), (0.17, 1.22), (0.155, 1.19), (0.0, 1.17)]
    sides = 16
    verts = [(math.cos(2 * math.pi * j / sides) * r, math.sin(2 * math.pi * j / sides) * r, z) for r, z in profile for j in range(sides)]
    faces = [(i * sides + j, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, (i + 1) * sides + j) for i in range(len(profile) - 1) for j in range(sides)]
    k.mesh(verts, faces, k.iron, smooth=True)
    arc = [Vector((math.cos(t) * 0.185, 0, 1.2 + math.sin(t) * 0.1)) for t in [math.pi * j / 10 for j in range(11)]]
    k.tube(arc, [0.008] * 11, k.iron, sides=5)
    k.write()


def log_seat(variant):
    """A fallen trunk to sit on, along X, 0.42 m high."""
    k = Kit(f"log_seat_{variant}")
    half = 0.62 + 0.06 * variant
    s = k.seed()
    points, radii = [], []
    for i in range(13):
        x = -half + 2 * half * i / 12
        points.append(Vector((x, 0.03 * noise.noise(s + Vector((x * 1.3, 0, 0))), 0.2 + 0.02 * noise.noise(s + Vector((x * 1.7, 5, 0))))))
        radii.append(0.205 + 0.02 * noise.noise(s + Vector((x * 2.2, 9, 0))) - 0.01 * x)
    k.tube(points, radii, k.bark, sides=16, rough=0.1, caps=k.cut)
    for i in range(3):
        x, turn = k.r(-half * 0.7, half * 0.7), k.r(0.5, 2.6)
        out = Vector((k.r(-0.3, 0.3), math.cos(turn), math.sin(turn))).normalized()
        foot = Vector((x, 0, 0.2)) + out * 0.15
        k.tube([foot, foot + out * 0.09, foot + out * k.r(0.13, 0.22)], [0.055, 0.04, 0.03], k.bark, sides=7, rough=0.15, caps=k.cut)
    for x in (-half * 0.6, half * 0.55):
        for side in (-1, 1):
            k.rock((x, side * 0.2, 0.03), k.r(0.06, 0.09), k.stone, detail=1)
    k.write()


def fence(variant):
    """A stretch of fence from its post, at the origin, 1.5 m along +X; the scene
    stretches it to the next post. 0 whole, 1 a rail down, 2 pickets, 3 broken."""
    k = Kit(f"fence_{variant}")
    span = 1.5
    tall = (1.3, 1.2, 1.35, 1.0)[variant]
    lean = Vector((k.r(-0.05, 0.05), k.r(-0.07, 0.07), 0))
    k.plank((0, 0, -0.3), Vector((0, 0, tall)) + lean, 0.12, 0.1, k.wood, face=(0, 1, 0), chip=0.09, bend=0.014)
    k.plank((0.02, 0.05, -0.1), (k.r(0.05, 0.2), 0.3, 0.0), 0.08, 0.05, k.dark)
    rails = {0: ((0.42, 0.45), (0.98, 0.94)), 1: ((0.45, 0.42), (0.98, 0.03)), 2: ((0.3, 0.32), (0.92, 0.9)), 3: ((0.4, 0.05),)}[variant]
    for low, high in rails:
        k.plank((-0.09, -0.065, low), (span + 0.09, -0.065, high), 0.11, 0.032, k.rng.choice((k.pale, k.wood)), face=(0, 1, 0), chip=0.1, bend=0.018)
        for dz in (-0.025, 0.025):
            k.nail((0.0, -0.085, low + dz))
    if variant == 2:
        for i in range(7):
            x = 0.16 + i * 0.19
            if i == 4:
                continue
            k.plank((x + k.r(-0.03, 0.03), -0.1, -0.05), (x + k.r(-0.09, 0.09), -0.1 + k.r(-0.03, 0.03), k.r(0.8, 1.2)), 0.1, 0.022, k.rng.choice((k.pale, k.wood, k.dark)), face=(0, 1, 0), chip=0.12, bend=0.012)
    if variant == 3:
        k.plank((0.0, -0.06, 0.8), (0.55, -0.1, 0.74), 0.1, 0.03, k.pale, face=(0, 1, 0), chip=0.2, bend=0.015)
        k.plank((0.7, -0.35, 0.03), (1.5, 0.1, 0.05), 0.11, 0.03, k.wood, chip=0.16)
    if variant in (0, 1):
        for i in range(4):
            z = 0.92 + i * 0.025
            loop = [Vector((math.cos(t) * 0.085, math.sin(t) * 0.075, z + 0.012 * math.sin(t))) for t in [2 * math.pi * j / 10 for j in range(11)]]
            k.tube(loop, [0.013] * 11, k.rope, sides=5)
        rope = k.rope_between((0.05, -0.08, 0.97), (span, -0.06, 1.0), 0.17)
        k.tube([(0.03, -0.085, 0.93), (0.05, -0.12, 0.75), (0.02, -0.1, 0.6)], [0.012, 0.012, 0.018], k.rope, sides=5)
        for t in ((0.25, 0.5, 0.78) if variant == 0 else (0.35, 0.7)):
            rag(k, rope, t, k.r(0.16, 0.24), k.r(0.24, 0.4))
    k.write()


def rag(k, rope, t, wide, tall):
    """A torn strip of cloth tied over a rope, in red."""
    where = t * (len(rope) - 1)
    i = min(int(where), len(rope) - 2)
    at = rope[i].lerp(rope[i + 1], where - i)
    s = k.seed()

    def shape(u, v):
        narrow = 0.35 + 0.65 * min(1, v * 2.5)
        x = (u - 0.5) * wide * narrow
        fold = 0.03 * math.sin(u * 9 + s.x) * v + 0.05 * noise.noise(s + Vector((u * 2, v * 2, 0))) * v
        return at + Vector((x + 0.03 * v * v, fold, 0.01 - tall * v * (1 - 0.25 * abs(u - 0.4))))
    k.sheet(shape, 7, 8, k.cloth, torn=0.12, ragged=0.5, into=k.reds)


def cart():
    """The broken cart: a bed tipped on its shafts, one wheel on, the other
    against its side. The front is +Y."""
    k = Kit("cart")
    tip = Matrix.Translation((0, 0, 0.52)) @ Matrix.Rotation(-0.24, 4, "X") @ Matrix.Rotation(0.1, 4, "Y")
    before = 0
    for i in range(6):
        x = -0.55 + i * 0.22
        if i == 3:
            k.plank((x, -1.0, 0.02), (x + 0.03, 0.2, 0.0), 0.2, 0.035, k.wood, face=(0, 0, 1), chip=0.25)
            continue
        k.plank((x, -1.05, k.r(0, 0.02)), (x + k.r(-0.01, 0.01), 1.05, k.r(0, 0.02)), 0.205, 0.035, k.rng.choice((k.wood, k.pale)), face=(0, 0, 1), chip=0.06)
    for y in (-0.8, 0.0, 0.8):
        k.plank((-0.66, y, -0.05), (0.66, y, -0.05), 0.09, 0.07, k.dark, face=(0, 0, 1))
    for side in (-1, 1):
        for i in range(3):
            z = 0.12 + i * 0.165
            end = 0.35 if (side == 1 and i == 2) else 1.08
            k.plank((side * 0.66, -1.08, z), (side * (0.69 + 0.03 * i), end, z + k.r(-0.01, 0.02)), 0.155, 0.03, k.rng.choice((k.wood, k.pale)), face=(side, 0, 0), chip=0.12 if end < 1 else 0.05)
        for y in (-0.95, -0.3, 0.35, 0.95):
            k.plank((side * 0.71, y, -0.08), (side * 0.76, y, 0.6 + k.r(-0.05, 0.06)), 0.07, 0.045, k.dark, face=(side, 0, 0))
            for z in (0.12, 0.28):
                k.nail((side * 0.745, y, z), 0.014)
    for i in range(2):
        k.plank((-0.62, -1.08, 0.13 + i * 0.17), (0.62, -1.08, 0.12 + i * 0.18), 0.15, 0.03, k.pale, face=(0, 1, 0), chip=0.07)
    for x in (-0.42, 0.42):
        k.tube([(x, 0.4, -0.08), (x, 1.2, -0.06), (x * 0.95, 2.0, 0.0), (x * 0.9, 2.55, 0.05)], [0.045, 0.042, 0.036, 0.028], k.wood, sides=8, rough=0.12, caps=k.cut)
    k.tube([(-0.95, -0.1, -0.13), (0.95, -0.1, -0.13)], [0.036, 0.036], k.iron, sides=8)
    k.sheet(lambda u, v: Vector((-0.6 + u * 0.85, -0.95 + v * 1.1, 0.13 + 0.17 * math.sin(u * 3.1) * math.sin(v * 3.1) + 0.05 * noise.noise(Vector((u * 5, v * 5, 3))))), 12, 12, k.cloth_dark, ragged=0.15)
    for obj in k.parts[before:]:
        obj.matrix_world = tip @ obj.matrix_world
    k.wheel(Matrix.Translation(tip @ Vector((0.86, -0.1, -0.13))) @ Matrix.Rotation(math.pi / 2 + 0.08, 4, "Z"), 0.6)
    k.wheel(Matrix.Translation((-1.02, 0.35, 0.56)) @ Matrix.Rotation(0.32, 4, "Y") @ Matrix.Rotation(math.pi / 2, 4, "Z"), 0.6, missing=(3, 4, 7))
    k.write()


def barrel(broken):
    """A barrel, standing; the broken one lies on its side with staves stove in."""
    k = Kit("barrel_broken" if broken else "barrel")
    tall, belly, mouth, n = 0.86, 0.33, 0.265, 16
    bulge = lambda t: mouth + (belly - mouth) * math.sin(math.pi * t) ** 0.8  # noqa: E731
    for i in range(n):
        if broken and i in (3, 4, 5):
            if i == 4:
                continue
            top = 0.45 if i == 3 else 0.3
        else:
            top = 1.0
        a0, a1 = 2 * math.pi * (i + 0.03) / n, 2 * math.pi * (i + 0.97) / n
        verts, rows = [], 8
        lift = k.r(-0.012, 0.012)
        for r in range(rows + 1):
            t = top * r / rows
            for a in (a0, a1):
                for inset in (0.0, 0.026):
                    far = bulge(t) - inset + k.r(-0.002, 0.002)
                    jag = k.r(-0.09, 0.02) if top < 1 and r == rows else 0
                    verts.append((math.cos(a) * far, math.sin(a) * far, t * tall + lift + jag))
        faces = []
        for r in range(rows):
            q, w = r * 4, r * 4 + 4
            faces += [(q, q + 2, w + 2, w), (q + 1, w + 1, w + 3, q + 3), (q, w, w + 1, q + 1), (q + 2, q + 3, w + 3, w + 2)]
        faces += [(0, 1, 3, 2), (rows * 4, rows * 4 + 2, rows * 4 + 3, rows * 4 + 1)]
        k.mesh(verts, faces, k.rng.choice((k.wood, k.wood, k.pale)))
    for t in (0.07, 0.3, 0.7, 0.93):
        verts, faces, m = [], [], 24
        for j in range(m):
            a = 2 * math.pi * j / m
            for dt, out in ((-0.022, 0.0), (-0.022, 0.009), (0.022, 0.009), (0.022, 0.0)):
                far = bulge(t + dt) + out
                verts.append((math.cos(a) * far, math.sin(a) * far, (t + dt) * tall))
        for j in range(m):
            q = (j + 1) % m
            for e in range(3):
                faces.append((j * 4 + e, q * 4 + e, q * 4 + e + 1, j * 4 + e + 1))
        k.mesh(verts, faces, k.iron)
    for z in ((0.05,) if broken else (0.05, tall - 0.05)):
        for i in range(4):
            x = -0.19 + i * 0.127
            half = math.sqrt(max(0.255 ** 2 - x ** 2, 0.004))
            k.plank((x, -half, z), (x, half, z), 0.124, 0.02, k.dark, face=(0, 0, 1), chip=0.004, bend=0.002)
    if broken:
        lay = Matrix.Translation((0, -0.4, 0.325)) @ Matrix.Rotation(-math.pi / 2, 4, "X") @ Matrix.Rotation(-0.6, 4, "Z")
        for obj in k.parts:
            obj.matrix_world = lay @ obj.matrix_world
        k.plank((0.35, 0.3, 0.02), (0.75, 0.75, 0.03), 0.1, 0.025, k.wood, chip=0.1)
        k.plank((-0.1, 0.75, 0.02), (0.1, 1.15, 0.04), 0.09, 0.025, k.pale, chip=0.12)
        straw_pile(k, (0.02, 0.62, 0), 0.34, 70)
    k.write()


def straw_pile(k, at, spread, count):
    for _ in range(count):
        a, far = k.r(0, 6.3), spread * k.rng.random() ** 0.7
        p = Vector(at) + Vector((math.cos(a) * far, math.sin(a) * far, 0.01 + 0.1 * k.rng.random() * (1 - far / spread)))
        d = Vector((k.r(-1, 1), k.r(-1, 1), k.r(-0.1, 0.35))).normalized() * k.r(0.1, 0.24)
        side = d.cross(UP).normalized() * 0.006
        k.mesh([p - side, p + side, p + d + side * 0.4, p + d - side * 0.4], [(0, 1, 2, 3)], k.straw)


def crate(is_open):
    k = Kit("crate_open" if is_open else "crate")
    w, d, h = (0.8, 0.55, 0.42) if is_open else (0.62, 0.62, 0.58)
    rows = 3
    for i in range(rows):
        z = h * (i + 0.5) / rows
        wide = h / rows - 0.012
        for side in (-1, 1):
            if is_open and side == 1 and i == rows - 1:
                k.plank((-w / 2, side * d / 2, z), (0.02, side * d / 2, z), wide, 0.02, k.wood, face=(0, 1, 0), chip=0.12)
            else:
                k.plank((-w / 2, side * d / 2, z), (w / 2, side * d / 2, z), wide, 0.02, k.rng.choice((k.wood, k.pale)), face=(0, 1, 0), chip=0.015)
            k.plank((side * w / 2, -d / 2, z), (side * w / 2, d / 2, z), wide, 0.02, k.rng.choice((k.wood, k.pale)), face=(1, 0, 0), chip=0.015)
    for x in (-1, 1):
        for y in (-1, 1):
            k.plank((x * (w / 2 - 0.035), y * (d / 2 + 0.018), 0), (x * (w / 2 - 0.035), y * (d / 2 + 0.018), h), 0.07, 0.02, k.dark, face=(0, 1, 0), chip=0.01)
            for i in range(rows):
                k.nail((x * (w / 2 - 0.035), y * (d / 2 + 0.03), h * (i + 0.5) / rows), 0.009)
    if not is_open:
        k.plank((-w / 2 + 0.08, d / 2 + 0.018, 0.05), (w / 2 - 0.08, d / 2 + 0.018, h - 0.05), 0.07, 0.02, k.dark, face=(0, 1, 0), chip=0.01)
        k.plank((w / 2 - 0.08, -d / 2 - 0.018, 0.05), (-w / 2 + 0.08, -d / 2 - 0.018, h - 0.05), 0.07, 0.02, k.dark, face=(0, 1, 0), chip=0.01)
    for i in range(4):
        x = -w / 2 + w * (i + 0.5) / 4
        k.plank((x, -d / 2, 0.02), (x, d / 2, 0.02), w / 4 - 0.01, 0.02, k.dark, face=(0, 0, 1), chip=0.01)
        if not is_open:
            k.plank((x, -d / 2 - 0.02, h + 0.01), (x + k.r(-0.01, 0.01), d / 2 + 0.02, h + 0.01 + k.r(0, 0.012)), w / 4 - 0.01, 0.022, k.rng.choice((k.wood, k.pale)), face=(0, 0, 1), chip=0.02)
    if is_open:
        straw_pile(k, (0, 0, 0.2), 0.25, 60)
        k.sheet(lambda u, v: Vector((-0.1 + u * 0.4, -d / 2 - 0.03 - 0.03 * math.sin(v * 3), h + 0.02 - v * 0.34 + 0.03 * math.sin(u * 8))), 7, 7, k.cloth, ragged=0.4)
    k.write()


def sack(k, at, wide, tall, slump, mat):
    """A tied sack: a bag sitting on its own weight, pleated under the knot."""
    s = k.seed()
    rings, sides = 14, 18
    verts = []
    for i in range(rings + 1):
        t = i / rings
        body = math.sin(min(t / 0.8, 1) * math.pi * 0.86 + 0.28) ** 0.75 if t < 0.8 else 0.0
        neck = 0.2 if 0.8 <= t < 0.9 else 0.3 + (t - 0.9) * 2.4
        r = wide * (body if t < 0.8 else neck)
        for j in range(sides):
            a = 2 * math.pi * j / sides
            pleat = 1 + 0.16 * math.sin(a * 7 + s.x) * max(0, t - 0.45)
            p = Vector((math.cos(a) * r * pleat, math.sin(a) * r * pleat, tall * t))
            p += Vector((noise.noise(s + p * 5), noise.noise(s + p * 5 + UP * 9), 0)) * wide * 0.16
            p.x += slump * t * t
            p.z = max(p.z - abs(slump) * 0.5 * t * t, 0.0)
            verts.append(p + Vector(at))
    faces = [(i * sides + j, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, (i + 1) * sides + j) for i in range(rings) for j in range(sides)]
    faces.append(tuple(reversed(range(sides))))
    k.mesh(verts, faces, mat, smooth=True)
    knot = verts[round(rings * 0.84) * sides:(round(rings * 0.84) + 1) * sides]
    middle = sum(knot, Vector()) / sides
    loop = [middle + (p - middle) * 1.25 for p in knot]
    k.tube(loop + loop[:1], [0.012] * (sides + 1), k.rope, sides=4)


def sacks():
    k = Kit("sacks")
    sack(k, (0, 0, 0), 0.27, 0.68, 0.05, k.sack)
    sack(k, (0.5, 0.12, 0), 0.25, 0.55, 0.2, k.cloth_dark)
    before = len(k.parts)
    sack(k, (0, 0, 0), 0.24, 0.66, 0.0, k.sack)
    lay = Matrix.Translation((0.2, -0.36, 0.17)) @ Matrix.Rotation(1.45, 4, "Y") @ Matrix.Scale(0.75, 4, (1, 0, 0))
    for obj in k.parts[before:]:
        obj.matrix_world = lay @ obj.matrix_world
    k.write()


def stall():
    """The merchant's stall, empty for now: a counter of planks under a torn
    awning on four crooked poles. Its counter faces -Y (the game's +Z)."""
    k = Kit("stall")
    w, d = 2.5, 1.5
    tops = {}
    for x in (-1, 1):
        for y in (-1, 1):
            foot = Vector((x * w / 2, y * d / 2, -0.1))
            head = Vector((x * w / 2 + k.r(-0.07, 0.07), y * d / 2 + k.r(-0.05, 0.05), 1.95 if y < 0 else 2.35))
            k.tube([foot, foot.lerp(head, 0.5) + Vector((k.r(-0.04, 0.04), k.r(-0.04, 0.04), 0)), head + UP * 0.12], [0.055, 0.048, 0.04], k.wood, sides=8, rough=0.13, caps=k.cut)
            tops[(x, y)] = head
    for y in (-1, 1):
        a, b = tops[(-1, y)], tops[(1, y)]
        k.tube([a - Vector((0.15, 0, 0)), a.lerp(b, 0.5) - UP * 0.05, b + Vector((0.15, 0, 0))], [0.035, 0.033, 0.035], k.dark, sides=7, rough=0.12, caps=k.cut)
    s = k.seed()

    def awning(u, v):
        back = tops[(-1, 1)].lerp(tops[(1, 1)], u)
        front = tops[(-1, -1)].lerp(tops[(1, -1)], u)
        v2 = v * 1.28
        p = back.lerp(front, min(v2, 1.0)) + Vector(((u - 0.5) * 0.3, 0, 0.045))
        inside = math.sin(math.pi * u) * math.sin(math.pi * min(v2, 1.0))
        p.z -= 0.2 * inside + 0.05 * abs(math.sin(u * math.pi * 3)) * min(v2, 1)
        if v2 > 1:
            p.z -= (v2 - 1) * 1.45
            p.y -= 0.05 + 0.05 * math.sin(u * 17)
        p.z += 0.05 * noise.noise(s + Vector((u * 6, v * 6, 0)))
        return p
    k.sheet(awning, 34, 24, k.cloth, torn=0.35, ragged=0.24)

    def back_cloth(u, v):
        p = tops[(-1, 1)].lerp(tops[(1, 1)], 0.02 + u * 0.96) + Vector((0, 0.03, -0.03))
        p.z -= v * 1.75 + 0.1 * math.sin(math.pi * u) * (1 - v)
        p.y += 0.05 * math.sin(u * 21 + 2 * v) * (0.3 + v) + 0.1 * v * noise.noise(s + Vector((u * 4, v * 2, 7)))
        return p
    k.sheet(back_cloth, 30, 14, k.cloth_dark, torn=0.28, ragged=0.3)
    n = 11
    for i in range(n):
        x = -w / 2 + 0.08 + (w - 0.16) * (i + 0.5) / n
        if i in (4,):
            k.plank((x, -d / 2 + 0.1, 0), (x + 0.02, -d / 2 + 0.1, 0.42), 0.19, 0.025, k.wood, face=(0, 1, 0), chip=0.22)
            continue
        k.plank((x, -d / 2 + 0.1, 0.0), (x + k.r(-0.015, 0.015), -d / 2 + 0.1, 0.9), 0.2, 0.026, k.rng.choice((k.wood, k.pale, k.dark)), face=(0, 1, 0), chip=0.03)
    k.plank((-w / 2 + 0.05, -d / 2 + 0.07, 0.2), (w / 2 - 0.05, -d / 2 + 0.07, 0.72), 0.1, 0.025, k.dark, face=(0, 1, 0))
    for i in range(3):
        y = -d / 2 + 0.02 + i * 0.17
        k.plank((-w / 2 - 0.05, y, 0.93), (w / 2 + 0.06, y, 0.92 + k.r(-0.01, 0.01)), 0.165, 0.035, k.rng.choice((k.pale, k.wood)), face=(0, 0, 1), chip=0.05)
    k.sheet(lambda u, v: Vector((0.3 + u * 0.6 + 0.03 * v, -d / 2 + 0.42 - v * 0.52 if v < 0.8 else -d / 2 - 0.075 - 0.02 * math.sin(u * 14), 0.965 if v < 0.8 else 0.965 - (v - 0.8) * 2.2)), 12, 15, k.cloth, ragged=0.16, into=k.reds)
    for x, r, h in ((-0.85, 0.055, 0.2), (-0.7, 0.04, 0.27), (-0.58, 0.05, 0.13)):
        z = 0.95
        k.tube([(x, -0.5, z), (x, -0.5, z + h * 0.6), (x, -0.5, z + h * 0.75), (x, -0.5, z + h)], [r, r, r * 0.45, r * 0.4], k.iron, sides=10)
    sack(k, (0.75, 0.25, 0), 0.24, 0.6, 0.08, k.sack)
    box_at = Vector((-0.6, 0.3, 0))
    for i in range(3):
        k.plank(box_at + Vector((-0.3, -0.2, 0.08 + i * 0.15)), box_at + Vector((0.3, -0.2, 0.08 + i * 0.15)), 0.14, 0.02, k.wood, face=(0, 1, 0), chip=0.02)
        k.plank(box_at + Vector((0.3, -0.2, 0.08 + i * 0.15)), box_at + Vector((0.3, 0.2, 0.08 + i * 0.15)), 0.14, 0.02, k.pale, face=(1, 0, 0), chip=0.02)
        k.plank(box_at + Vector((-0.3, -0.2, 0.08 + i * 0.15)), box_at + Vector((-0.3, 0.2, 0.08 + i * 0.15)), 0.14, 0.02, k.pale, face=(1, 0, 0), chip=0.02)
    k.write(reach=0.9)


def lamp_post():
    """A crooked pole with an arm toward +X and a lamp hanging from it; the glass
    is red_, its middle at (0.55, 0, 2.02) of the game's x, z and y."""
    k = Kit("lamp_post")
    k.tube([(0, 0, -0.3), (0.02, 0.01, 0.9), (-0.03, 0.02, 1.8), (0.0, 0, 2.6)], [0.085, 0.07, 0.062, 0.05], k.wood, sides=9, rough=0.13, caps=k.cut)
    k.plank((-0.2, 0, 2.38), (0.66, 0, 2.42), 0.08, 0.06, k.dark, face=(0, 1, 0))
    k.tube([(0.02, 0, 2.02), (0.33, 0, 2.38)], [0.024, 0.022], k.dark, sides=6, rough=0.1)
    for i in range(3):
        loop = [Vector((math.cos(t) * 0.075, math.sin(t) * 0.075, 2.32 + i * 0.03)) for t in [2 * math.pi * j / 9 for j in range(10)]]
        k.tube(loop, [0.013] * 10, k.rope, sides=5)
    x = 0.55
    k.tube([(x, 0, 2.38), (x, 0, 2.2)], [0.007, 0.007], k.iron, sides=5)
    lathe = lambda profile, mat, into=None: k.tube([(x, 0, z) for _, z in profile], [r for r, _ in profile], mat, sides=10, smooth=False, into=into)  # noqa: E731
    lathe([(0.02, 2.21), (0.045, 2.18), (0.1, 2.13), (0.105, 2.115)], k.iron)
    lathe([(0.085, 1.915), (0.095, 1.9), (0.095, 1.87), (0.07, 1.85)], k.iron)
    lathe([(0.058, 1.915), (0.078, 1.97), (0.078, 2.06), (0.055, 2.115)], k.cloth, into=k.reds)
    for i in range(4):
        a = math.pi / 4 + math.pi / 2 * i
        dx, dy = math.cos(a) * 0.088, math.sin(a) * 0.088
        k.tube([(x + dx, dy, 1.9), (x + dx, dy, 2.12)], [0.006, 0.006], k.iron, sides=4)
    for i in range(4):
        a = k.r(0, 6.3)
        k.rock((math.cos(a) * 0.14, math.sin(a) * 0.14, 0.02), k.r(0.07, 0.11), k.stone, detail=1)
    k.write()


def bunting():
    """A string of flags 6 m along +X, hung from its two ends at the origin's
    height; every third one is red_."""
    k = Kit("bunting")
    points = k.rope_between((0, 0, 0), (6, 0, 0), 0.55, radius=0.01, steps=24)
    for i in range(1, 24):
        if i in (7, 16):
            continue
        a, s = points[i], k.seed()
        wide, tall = k.r(0.15, 0.19), k.r(0.2, 0.27)

        def flag(u, v, a=a, s=s, wide=wide, tall=tall):
            half = (1 - v * 0.92) * wide / 2
            return a + Vector(((u - 0.5) * 2 * half, 0.05 * math.sin(v * 3 + s.x) * v + 0.02 * math.sin(u * 5 + s.y), -v * tall))
        k.sheet(flag, 3, 5, k.rng.choice((k.cloth, k.cloth, k.cloth_dark)), torn=0.1, into=k.reds if i % 3 == 0 else None)
    k.write(ground=False)


def clothesline():
    """Two poles 4 m apart along X with washing left out: shirts and sheets."""
    k = Kit("clothesline")
    for x, lean in ((0, -0.12), (4, 0.15)):
        k.tube([(x, 0, -0.2), (x + lean * 0.4, 0.02, 1.0), (x + lean, 0, 1.95)], [0.05, 0.045, 0.035], k.wood, sides=8, rough=0.13, caps=k.cut)
        k.plank((x + lean - 0.18, 0, 1.8), (x + lean + 0.18, 0, 1.83), 0.06, 0.04, k.dark, face=(0, 1, 0))
    rope = k.rope_between((-0.1, 0, 1.85), (4.13, 0, 1.85), 0.12, steps=16)
    at = lambda x: next(a.lerp(b, (x - a.x) / (b.x - a.x)) for a, b in zip(rope, rope[1:]) if a.x <= x <= b.x)  # noqa: E731
    for x0, x1, tall, mat, torn in ((0.45, 1.35, 1.15, k.cloth, 0.22), (2.85, 3.6, 0.85, k.cloth_dark, 0.3)):
        s = k.seed()

        def hung(u, v, x0=x0, x1=x1, tall=tall, s=s):
            p = at(x0 + (x1 - x0) * u)
            blow = (0.10 * v + 0.05 * math.sin(u * 12 + s.x) * (0.3 + v)) * 1.0
            return p + Vector((0.03 * math.sin(v * 4 + s.y), blow, -v * tall + 0.03 * noise.noise(s + Vector((u * 4, v * 4, 0)))))
        k.sheet(hung, 18, 18, mat, torn=torn, ragged=0.12)
    middle, s = at(2.1), k.seed()

    def shirt(u, v):
        # A shirt pegged by its shoulders: the sleeves are the wide top.
        half = 0.52 if v < 0.24 else 0.27 + 0.05 * v
        droop = max(0, abs(u - 0.5) * 2 - 0.5) * 0.8 if v < 0.24 else 0
        return middle + Vector(((u - 0.5) * 2 * half, 0.06 * math.sin(u * 11) * v + 0.05 * v, 0.01 - v * 0.82 - droop * 0.55))
    k.sheet(shirt, 18, 17, k.cloth, torn=0.1, ragged=0.08)
    for x in (0.5, 1.3, 1.8, 2.4, 2.9, 3.55):
        p = at(x)
        k.plank(p - UP * 0.04, p + UP * 0.035, 0.02, 0.025, k.pale, face=(0, 1, 0), chip=0.003, cells=1)
    k.write()


def tree(variant, far=False):
    """A dead tree: a twisting trunk on bare roots, its limbs forking down to
    twigs. The far ones have fewer sides and no twigs."""
    k = Kit(f"tree_{'far_' if far else ''}{variant}")
    tall = (6.4, 7.6, 5.2)[variant]
    s = k.seed()

    def limb(start, heading, length, radius, level):
        steps = max(4, round(length / (0.3 if level == 0 else 0.22))) if not far else max(3, round(length / 0.6))
        p, d = Vector(start), heading.normalized()
        points, radii = [p.copy()], [radius]
        for i in range(steps):
            t = (i + 1) / steps
            wander = Vector((noise.noise(s + p * 0.9), noise.noise(s + p * 0.9 + Vector((31, 0, 0))), noise.noise(s + p * 0.9 + Vector((0, 57, 0)))))
            pull = UP * (0.10 if level == 0 else (0.16 if level == 1 else -0.03))
            d = (d + wander * (0.22 + 0.17 * level) + pull).normalized()
            p = p + d * length / steps
            points.append(p.copy())
            radii.append(max(radius * (1 - t) ** 0.8 * (1 - 0.1 * t) + 0.006, 0.006))
        if level == 0:
            radii[0] *= 1.7
            radii[1] *= 1.15
        sides = (11, 7, 5, 3)[level] if not far else (6, 4, 3, 3)[level]
        k.tube(points, radii, k.bark, sides=sides, rough=0.17 if level < 2 else 0.05)
        if level >= (2 if far else 3):
            return
        count = ((8, 5, 4) if not far else (6, 3, 0))[level]
        turn = k.r(0, 6.3)
        for j in range(count):
            t = (0.34 + 0.6 * (j + k.r(0.1, 0.9)) / count) if level == 0 else (0.25 + 0.7 * (j + k.r(0, 1)) / count)
            where = t * (len(points) - 1)
            i = min(int(where), len(points) - 2)
            base = points[i].lerp(points[i + 1], where - i)
            ahead = (points[i + 1] - points[i]).normalized()
            turn += 2.4 + k.r(-0.5, 0.5)
            side = Matrix.Rotation(turn, 3, ahead) @ ahead.orthogonal().normalized()
            spread = k.r(0.65, 1.15) if level == 0 else k.r(0.5, 0.95)
            limb(base, ahead * math.cos(spread) + side * math.sin(spread), length * (1 - t * 0.55) * k.r(0.36, 0.55), max(radii[i] * k.r(0.45, 0.62), 0.008), level + 1)

    limb((0, 0, -0.1), Vector((k.r(-0.15, 0.15), k.r(-0.15, 0.15), 1)), tall, 0.19 + 0.02 * variant, 0)
    if not far:
        for j in range(6):
            a = 2 * math.pi * j / 6 + k.r(-0.3, 0.3)
            out = Vector((math.cos(a), math.sin(a), 0))
            side = Vector((-out.y, out.x, 0)) * k.r(-0.2, 0.2)
            reach = k.r(0.7, 1.2)
            k.tube([out * 0.1 + UP * 0.32, out * 0.3 + UP * 0.12, out * reach * 0.65 + side + UP * 0.05, out * reach + side * 2 - UP * 0.08], [0.1, 0.085, 0.05, 0.02], k.bark, sides=7, rough=0.17)
        k.tube([(0, 0, tall * 0.33), (0.2, 0.1, tall * 0.33 + 0.1), (0.3, 0.16, tall * 0.33 + 0.13)], [0.08, 0.06, 0.045], k.bark, sides=7, rough=0.2, caps=k.cut)
    k.write(reach=0.8, floor=0.42)


def axe(k, edge, turn):
    """An axe with the middle of its edge at `edge`, bitten into what is there,
    its haft rising along +X turned by `turn`. The haft goes through the head's
    eye and shows past it, as it is wedged on a real one."""
    out = Vector((math.cos(turn), math.sin(turn), 0))
    haft = (out * math.cos(0.5) + UP * math.sin(0.5)).normalized()
    # From the haft down to the edge, square to it.
    down = (out * math.sin(0.5) - UP * math.cos(0.5)).normalized()
    side = haft.cross(down)
    eye = edge - down * 0.165
    # Along `down`: how far along the haft the head reaches back and ahead, and
    # half its thickness. Square poll, full at the eye, thin flaring blade.
    rings = [(-0.05, -0.03, 0.032, 0.021), (-0.042, -0.035, 0.036, 0.025), (0.0, -0.036, 0.037, 0.028), (0.028, -0.032, 0.034, 0.023),
             (0.06, -0.034, 0.037, 0.014), (0.105, -0.05, 0.046, 0.009), (0.145, -0.07, 0.056, 0.005), (0.165, -0.078, 0.06, 0.0012)]
    steps = 4
    verts, faces = [], []
    for far, back, ahead, half in rings:
        for way in (-1, 1):
            for j in range(steps + 1):
                t = j / steps * 2 - 1
                # The edge is an arc: its corners stay behind its middle.
                curve = 0.022 * t * t * max(0.0, far / 0.165)
                along_haft = back + (ahead - back) * (j / steps)
                verts.append(eye + down * (far - curve) + haft * along_haft + side * way * half * (1 - 0.12 * t * t))
    n = steps + 1
    loop = lambda i: [i * 2 * n + j for j in range(n)] + [i * 2 * n + n + j for j in reversed(range(n))]  # noqa: E731
    for i in range(len(rings) - 1):
        low, high = loop(i), loop(i + 1)
        for j in range(2 * n):
            q = (j + 1) % (2 * n)
            faces.append((low[j], low[q], high[q], high[j]))
    for i, flip in ((0, True), (len(rings) - 1, False)):
        for j in range(steps):
            quad = (i * 2 * n + j, i * 2 * n + j + 1, i * 2 * n + n + j + 1, i * 2 * n + n + j)
            faces.append(quad[::-1] if flip else quad)
    k.mesh(verts, faces, k.iron)
    # Bowed a little toward the edge and back, swelling into the knob.
    line = [(-0.052, 0.0, 0.017), (0.0, 0.0, 0.018), (0.12, 0.004, 0.0165), (0.28, 0.012, 0.0155), (0.44, 0.008, 0.0165), (0.56, -0.004, 0.019), (0.6, -0.002, 0.024), (0.63, 0.004, 0.021)]
    k.tube([eye + haft * a + down * b for a, b, _ in line], [r for _, _, r in line], k.pale, sides=9, rough=0.04, caps=k.cut)


def stump():
    k = Kit("stump")
    k.tube([(0, 0, -0.1), (0.01, 0, 0.12), (0, 0.01, 0.4)], [0.36, 0.27, 0.25], k.bark, sides=15, rough=0.13, caps=k.cut)
    for j in range(5):
        a = 2 * math.pi * j / 5 + k.r(-0.3, 0.3)
        out = Vector((math.cos(a), math.sin(a), 0))
        k.tube([out * 0.2 + UP * 0.2, out * 0.4 + UP * 0.06, out * k.r(0.6, 0.85) - UP * 0.05], [0.09, 0.065, 0.02], k.bark, sides=7, rough=0.17)
    axe(k, edge=Vector((-0.03, 0.02, 0.36)), turn=-0.35)
    k.write()


def debris():
    """What lies about in the mud: broken boards, a rope, straw and the mask."""
    k = Kit("debris")
    for _ in range(7):
        a, x, y = k.r(0, 6.3), k.r(-0.9, 0.9), k.r(-0.6, 0.6)
        d = Vector((math.cos(a), math.sin(a), k.r(-0.02, 0.12))) * k.r(0.35, 0.8)
        k.plank((x, y, 0.02), Vector((x, y, 0.03)) + d, k.r(0.08, 0.13), 0.025, k.rng.choice((k.wood, k.pale, k.dark)), chip=0.12)
    coil = [Vector((-0.5 + math.cos(t) * (0.2 - t * 0.004), 0.55 + math.sin(t) * (0.2 - t * 0.004), 0.015 + 0.002 * t)) for t in [j * 0.5 for j in range(38)]]
    k.tube(coil, [0.013] * 38, k.rope, sides=5)
    straw_pile(k, (0.3, 0.5, 0), 0.4, 50)
    rings, sides = 7, 14
    lean = Matrix.Translation((0.62, -0.5, 0.075)) @ Matrix.Rotation(-0.55, 4, "X") @ Matrix.Rotation(0.3, 4, "Y")
    verts = [(0, 0, 0.075)]
    for i in range(1, rings + 1):
        t = i / rings
        for j in range(sides):
            a = 2 * math.pi * j / sides
            verts.append((math.cos(a) * 0.1 * t, math.sin(a) * 0.14 * t, 0.075 * (1 - t ** 2.4)))
    faces = [(0, 1 + j, 1 + (j + 1) % sides) for j in range(sides)]
    faces += [(1 + i * sides + j, 1 + (i + 1) * sides + j, 1 + (i + 1) * sides + (j + 1) % sides, 1 + i * sides + (j + 1) % sides) for i in range(rings - 1) for j in range(sides)]
    k.mesh(verts, faces, k.mask, lean, smooth=True)
    for x in (-1, 1):
        k.mesh([(x * 0.018, 0.025, 0.078), (x * 0.062, 0.03, 0.062), (x * 0.05, 0.052, 0.06), (x * 0.025, 0.048, 0.072)], [(0, 1, 2, 3) if x > 0 else (3, 2, 1, 0)], k.black, lean)
    mouth = [(-0.05, -0.045, 0.066), (0, -0.07, 0.068), (0.05, -0.045, 0.066), (0.03, -0.08, 0.055), (0, -0.092, 0.055), (-0.03, -0.08, 0.055)]
    k.mesh(mouth, [(1, 0, 5, 4), (1, 4, 3, 2)], k.black, lean)
    k.write(reach=0.3)


def grass():
    """One tuft of dead grass, for the scene to scatter by the hundred."""
    k = Kit("grass")
    for _ in range(16):
        a, far = k.r(0, 6.3), k.r(0, 0.09)
        foot = Vector((math.cos(a) * far, math.sin(a) * far, -0.02))
        out = Vector((math.cos(a + k.r(-0.6, 0.6)), math.sin(a + k.r(-0.6, 0.6)), 0)) * k.r(0.04, 0.2)
        tall = k.r(0.14, 0.4)
        side = Vector((-out.y, out.x, 0)).normalized() * 0.008
        mid, tip = foot + out * 0.4 + UP * tall * 0.65, foot + out + UP * tall
        k.mesh([foot - side, foot + side, mid + side * 0.8, mid - side * 0.8, tip], [(0, 1, 2, 3), (3, 2, 4)], k.straw)
    k.write(reach=0.25)


def steps():
    """The carriage's steps: from the ground at the origin's height up to the
    sill, 0.9 m over it, at y = 0; they go down toward +Y (the game's -Z)."""
    k = Kit("steps")
    n, sill, tread = 4, 0.9, 0.32
    for x in (-0.44, 0.44):
        k.plank((x, -0.02, sill - 0.09), (x, n * tread + 0.08, -0.02), 0.2, 0.05, k.dark, face=(1, 0, 0), chip=0.02)
    for i in range(n):
        top = max(sill - sill / n * (i + 1), 0.05)
        y = tread * (i + 0.5)
        for j in range(2):
            k.plank((-0.47, y - 0.08 + j * 0.165, top), (0.47, y - 0.08 + j * 0.165, top - k.r(0, 0.008)), 0.158, 0.04, k.rng.choice((k.wood, k.pale)), face=(0, 0, 1), chip=0.02)
        for x in (-0.44, 0.44):
            k.nail((x, y - 0.06, top + 0.022))
    k.write()


def feira():
    """The Feira on its hill, 60 m across along X, facing -Y, its ground at 0 on
    the crest: big shapes only, seen from 90 m in silhouette."""
    k = Kit("feira")

    def crest(x, y=0.0):
        """How far the hill falls below the crest here. The hill is the ellipsoid
        that game/refuge/camp.gd (_feira) puts under the model, in its scale."""
        flat = 1 - (x * 1.35 / 60) ** 2 - ((2 - y * 1.35) / 32) ** 2
        return min((14 * math.sqrt(flat) - 13.6) / 1.35 - 0.1, 0.0)

    settled = 0

    def settle(x, y=0.0):
        """Everything built since the last call goes down onto the hill as one."""
        nonlocal settled
        for obj in k.parts[settled:]:
            for v in obj.data.vertices:
                v.co.z += crest(x, y)
        settled = len(k.parts)

    def tent(x, y, r, h, wall):
        n = 14
        verts = [(x, y, wall + h)]
        for ring, (far, z) in enumerate(((0.35, wall + h * 0.5), (0.7, wall + h * 0.2), (1.0, wall), (0.95, -0.5))):
            for j in range(n):
                a = 2 * math.pi * j / n
                dip = 0.94 if j % 2 and ring < 3 else 1.0
                verts.append((x + math.cos(a) * r * far * dip, y + math.sin(a) * r * far * dip, z))
        faces = [(0, 1 + j, 1 + (j + 1) % n) for j in range(n)]
        faces += [(1 + i * n + j, 1 + (i + 1) * n + j, 1 + (i + 1) * n + (j + 1) % n, 1 + i * n + (j + 1) % n) for i in range(3) for j in range(n)]
        k.mesh(verts, faces, k.cloth_dark)
        k.tube([(x, y, wall + h - 0.2), (x, y, wall + h + 1.1)], [0.06, 0.04], k.dark, sides=5)
        k.mesh([(x, y, wall + h + 1.1), (x, y, wall + h + 0.6), (x + 0.9, y, wall + h + 0.8)], [(0, 1, 2)], k.cloth_dark)

    def house(x, y, w, d, h, roof, turn=0.0, chimney=True):
        at = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(turn, 4, "Z")
        a, b = w / 2, d / 2
        verts = [(-a, -b, -1), (a, -b, -1), (a, b, -1), (-a, b, -1), (-a, -b, h), (a, -b, h), (a, b, h), (-a, b, h), (-a - 0.3, 0, h + roof), (a + 0.3, 0, h + roof)]
        k.mesh(verts, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 7, 8), (5, 9, 6)], k.wood, at)
        k.mesh([(-a - 0.3, -b - 0.35, h - 0.3), (a + 0.3, -b - 0.35, h - 0.3), (a + 0.3, 0, h + roof), (-a - 0.3, 0, h + roof), (-a - 0.3, b + 0.35, h - 0.3), (a + 0.3, b + 0.35, h - 0.3)],
               [(0, 1, 2, 3), (3, 2, 5, 4)], k.cloth_dark, at)
        if chimney:
            k.tube([at @ Vector((a * 0.5, 0.3, h)), at @ Vector((a * 0.5, 0.3, h + roof + 1.0))], [0.35, 0.3], k.stone, sides=4, smooth=False)

    # The church, its spire over everything.
    house(-13, 0, 8, 4.5, 3.4, 3.2, chimney=False)
    k.tube([(-8.4, 0, -1), (-8.4, 0, 7.2)], [1.75, 1.6], k.wood, sides=4, smooth=False)
    k.tube([(-8.4, 0, 7.1), (-8.4, 0, 7.6), (-8.4, 0, 14.0)], [2.0, 1.7, 0.03], k.dark, sides=4, smooth=False)
    k.tube([(-8.4, 0, 13.8), (-8.4, 0, 15.3)], [0.06, 0.06], k.iron, sides=4)
    k.tube([(-8.85, 0, 14.8), (-7.95, 0, 14.8)], [0.06, 0.06], k.iron, sides=4)
    settle(-13)
    # The Ferris wheel, with two of its cabins gone.
    hub, r, n = Vector((5, 0, 7.4)), 6.0, 14
    for y in (-0.6, 0.6):
        for far in (r, r * 0.6):
            ring = [hub + Vector((math.cos(2 * math.pi * j / 28) * far, y, math.sin(2 * math.pi * j / 28) * far)) for j in range(29)]
            k.tube(ring, [0.1 if far == r else 0.06] * 29, k.iron, sides=4)
        for j in range(n):
            a = 2 * math.pi * j / n
            k.tube([hub + Vector((0, y, 0)), hub + Vector((math.cos(a) * r, y, math.sin(a) * r))], [0.06, 0.05], k.iron, sides=4)
        for x in (-1, 1):
            k.tube([hub + Vector((0, y * 1.7, 0)), Vector((hub.x + x * 3.4, y * 3.2, -1))], [0.16, 0.2], k.dark, sides=5)
    for j in range(n):
        if j in (4, 9):
            continue
        a = 2 * math.pi * j / n
        p = hub + Vector((math.cos(a) * r, 0, math.sin(a) * r))
        lean = 0.35 if j == 6 else 0.0
        k.tube([p, p + Vector((lean, 0, -0.45))], [0.05, 0.05], k.iron, sides=4)
        k.tube([p + Vector((lean, 0, -0.45)), p + Vector((lean, 0, -0.6)), p + Vector((lean, 0, -1.25))], [0.65, 0.6, 0.45], k.wood, sides=6, smooth=False)
    settle(5)
    for x, y, r, h, wall in ((-22, -1, 3.4, 3.4, 1.9), (-18.2, -2.5, 2.4, 2.4, 1.6), (13.2, -2, 2.2, 2.0, 1.5), (-2.6, -2.5, 1.9, 1.8, 1.4)):
        tent(x, y, r, h, wall)
        settle(x, y)
    # The carousel, stopped.
    tent(-29, 0, 3.6, 2.0, 3.0)
    for obj in k.parts[-3:-2]:
        for v in obj.data.vertices:
            if v.co.z < 0:
                v.co.z = 2.5
    for j in range(10):
        a = 2 * math.pi * j / 10
        k.tube([(-29 + math.cos(a) * 3.0, math.sin(a) * 3.0, 0), (-29 + math.cos(a) * 3.0, math.sin(a) * 3.0, 3)], [0.07, 0.07], k.pale, sides=4)
    k.tube([(-29, 0, -0.5), (-29, 0, 0.4)], [3.7, 3.7], k.dark, sides=16, smooth=False)
    k.tube([(-29, 0, 0), (-29, 0, 3)], [0.8, 0.8], k.dark, sides=8, smooth=False)
    # By its outer edge, the lowest: it is wide, and stands where the hill falls.
    settle(-32.5)
    for x, y, w, d, h, roof, turn in ((17.5, 0, 4.5, 4, 3.0, 2.6, 0.2), (24, -1, 4.0, 3.6, 4.6, 2.4, -0.25), (30, 0.5, 5.0, 4.0, 2.8, 2.4, 0.1), (-16.5, 4, 4.0, 4.0, 3.2, 2.6, 0.4)):
        house(x, y, w, d, h, roof, turn)
        settle(x, y)
    for x in range(-33, 35, 2):
        if x % 7 == 3:
            continue
        k.tube([(x, -5, -1), (x + k.r(-0.2, 0.2), -5, k.r(0.7, 1.2))], [0.07, 0.06], k.dark, sides=4)
        settle(x, -5)
        k.tube([(x, -5, 0.6 + crest(x, -5)), (x + 2, -5, k.r(0.4, 0.75) + crest(x + 2, -5))], [0.05, 0.05], k.dark, sides=4)
        settled = len(k.parts)
    k.write(reach=2.0, floor=0.5)


PROPS = {
    "fire_pit": [fire_pit], "logs": [lambda: log_seat(0), lambda: log_seat(1)],
    "fence": [lambda v=v: fence(v) for v in range(4)], "cart": [cart],
    "barrels": [lambda: barrel(False), lambda: barrel(True)], "crates": [lambda: crate(False), lambda: crate(True)],
    "sacks": [sacks], "stall": [stall], "lamp_post": [lamp_post], "bunting": [bunting], "clothesline": [clothesline],
    "trees": [lambda v=v: tree(v) for v in range(3)], "far_trees": [lambda v=v: tree(v, far=True) for v in range(3)],
    "stump": [stump], "debris": [debris], "grass": [grass], "steps": [steps], "feira": [feira],
}

if __name__ == "__main__":
    named = [a for a in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) if not os.path.isabs(a)]
    for prop in named or PROPS:
        for build in PROPS[prop]:
            build()
