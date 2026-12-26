# The visitors' bodies made from the models Matheus generated in Tripo Pro (card
# #213), in place of the ones built from the pictures alone (lamplighter.py and the
# scripts after it), whose shoulders and shoes showed as pieces up close. Tripo gives
# one standing mesh and one paint; here it is reduced, given the skeleton the game
# moves by name (lamplighter.bones), sat on the bench and painted for the lantern.
#
# Left out on purpose: the generator's normal and metal maps, as the glove's, and
# Tripo's own skeleton, whose bones have other names.
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/tripo_body.py [-- <output folder>]
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402
import gravedigger  # noqa: E402
import lamplighter as man  # noqa: E402
from lamplighter import Figure, smooth  # noqa: E402

# The paint is Tripo's, this wide, and below it a strip for what the figure brings.
PAINT = 1024
STRIP = 256
STRIP_FROM = 640
JOINTS = ("hips", "spine", "chest", "neck", "pivot", "shoulder", "elbow", "wrist", "thigh", "knee", "ankle")



def gravedigger_arms(name, s, at, turns, head):
    """As in gravedigger.py, the left hand lower: this lap is flatter."""
    wrist, out, across, hand = gravedigger.arms(name, s, at, turns, head)
    return (wrist + Vector((0, 0.03, -0.035)) if name == "L" else wrist), out, across, hand


# Lengths in metres of the standing figure, measured on its mesh: x to her left,
# y up, z ahead. "skirt" is where the cloth over the legs starts and ends.
GRAVEDIGGER = {
    "name": "gravedigger", "source": "coveira_tripo.glb", "height": 1.452, "triangles": 16_000,
    "cloth": 0.8, "skin": 0.58,
    "hips": (0, 0.746, 0), "spine": (0, 0.872, 0), "chest": (0, 1.0, 0), "neck": (0, 1.18, -0.02), "pivot": (0, 1.262, 0.0),
    "shoulder": (0.122, 1.115, -0.01), "elbow": (0.232, 0.905, -0.01), "wrist": (0.30, 0.705, 0.0),
    "thigh": (0.078, 0.746, 0), "knee": (0.092, 0.423, 0), "ankle": (0.098, 0.103, -0.02),
    "skirt": (0.86, 0.19),
    # Each eye: its middle and half sizes, seen from the front.
    "eyes": ((0.0325, 1.324), (0.0175, 0.009)),
    # Bare skin outside the head: below this height on the arms.
    "bare": 0.91,
    "picture": ("coveira", 138.0, 1354.0), "bring": gravedigger.add_shovel, "arms": gravedigger_arms, "held": ("leant", "hips"),
    "apart": 6.0,
}


def read(w):
    """The mesh as arrays, standing on the floor, facing ahead: points, triangles,
    the UV of each corner, and the paint."""
    obj = c.read_generated(os.path.join(man.SOURCES, w["source"]))
    c.reduce(obj, w["triangles"])
    obj.data.validate()
    mesh = obj.data
    mesh.calc_loop_triangles()
    p = np.empty(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get("co", p)
    p = p.reshape(-1, 3)
    # Tripo's front is Blender's -Y: x stays her left, y goes up and z ahead.
    p = np.stack([p[:, 0], p[:, 2], -p[:, 1]], axis=-1)
    p *= w["height"] / np.ptp(p[:, 1])
    p[:, 1] -= p[:, 1].min()
    waist = p[np.abs(p[:, 1] - w["spine"][1]) < 0.04]
    waist = waist[np.abs(waist[:, 0]) < 0.1]
    p[:, 2] -= (waist[:, 2].min() + waist[:, 2].max()) / 2
    tris = np.array([t.vertices[:] for t in mesh.loop_triangles])
    loops = np.array([t.loops[:] for t in mesh.loop_triangles])
    uv = np.empty(len(mesh.loops) * 2)
    mesh.uv_layers.active.data.foreach_get("uv", uv)
    image = c.albedo_node(obj).image
    image.scale(PAINT, PAINT)
    rgb = c.pixels(image)[::-1].astype(np.float64)
    bpy.data.objects.remove(obj)
    return p, tris, uv.reshape(-1, 2)[loops], rgb


def nearest_on(p, a, b):
    """How far each point is from a segment, and how far along it (0 to 1)."""
    d = b - a
    t = np.clip((p - a) @ d / (d @ d), 0, 1)
    return np.linalg.norm(p - (a + t[:, None] * d), axis=1), t


def weights(w, p):
    """Which bones carry each point. By rule, not by Blender's heat: the skirt is
    one cloth over two legs, and heat tore it between them."""
    j = {k: np.array(w[k], dtype=float) for k in JOINTS}
    out = {}
    x, y = p[:, 0], p[:, 1]
    left = np.ones(len(p))
    for side, name in ((1, "L"), (-1, "R")):
        m = np.array([side, 1, 1])
        shoulder, elbow, wrist = (j[k] * m for k in ("shoulder", "elbow", "wrist"))
        # The line that parts the arm from the trunk, from the armpit out.
        out_x = x * side
        edge = np.interp(y, [wrist[1] - 0.15, wrist[1], elbow[1], shoulder[1] - 0.05, shoulder[1] + 0.06],
                         [abs(wrist[0]) - 0.07, abs(wrist[0]) - 0.06, abs(elbow[0]) - 0.055, abs(shoulder[0]) + 0.0, abs(shoulder[0]) - 0.02])
        soft = np.interp(y, [elbow[1], shoulder[1]], [0.006, 0.035])
        arm = smooth(-1, 1, (out_x - edge) / soft) * (y > wrist[1] - 0.2)
        along = (elbow - shoulder) / np.linalg.norm(elbow - shoulder)
        fore = smooth(-0.035, 0.035, (p - elbow) @ along)
        way = (wrist - elbow) / np.linalg.norm(wrist - elbow)
        hand = smooth(-0.02, 0.02, (p - wrist) @ way)
        out[f"upperarm.{name}"] = arm * (1 - fore)
        out[f"forearm.{name}"] = arm * fore * (1 - hand)
        out[f"hand.{name}"] = arm * fore * hand
        left = left * (1 - arm)
    # From the head down, each takes what the one above left.
    head = smooth(j["pivot"][1] - 0.045, j["pivot"][1] - 0.005, y) * left
    neck = smooth(j["neck"][1] - 0.02, j["neck"][1] + 0.02, y) * left - head
    chest = smooth(j["chest"][1] - 0.06, j["chest"][1] + 0.03, y) * left - head - neck
    spine = smooth(j["spine"][1] - 0.05, j["spine"][1] + 0.03, y) * left - head - neck - chest
    below = left - head - neck - chest - spine
    legs = below * (1 - smooth(j["hips"][1] - 0.05, j["hips"][1] + 0.07, y))
    shin = 1 - smooth(j["knee"][1] - 0.07, j["knee"][1] + 0.07, y)
    foot = 1 - smooth(j["ankle"][1] - 0.02, j["ankle"][1] + 0.02, y)
    out |= {"head": head, "neck": neck, "chest": chest, "spine": spine, "hips": below - legs}
    to_left = smooth(-0.09, 0.09, x)
    for name, share in (("L", to_left), ("R", 1 - to_left)):
        bare = np.where(y < w["skirt"][1], (x > 0) == (name == "L"), share)
        out[f"thigh.{name}"] = legs * (1 - shin) * bare
        out[f"shin.{name}"] = legs * shin * (1 - foot) * bare
        out[f"foot.{name}"] = legs * shin * foot * bare
    return out


def units(p):
    """Metres of the standing figure to the units the skeleton is made in."""
    p = np.asarray(p, dtype=float)
    return np.stack([p[..., 0] / man.SCALE, man.SOLE - p[..., 1] / man.SCALE, man.HIPS[2] - p[..., 2] / man.SCALE], axis=-1)


class Body(Figure):
    """The generated mesh as one of lamplighter's figures, for its skeleton, its
    seat and its export."""

    def __init__(self, w):
        super().__init__()
        p, tris, uv, rgb = read(w)
        self.w = w
        carried = weights(w, p)
        # One vertex for each point and place in the paint.
        corners = np.concatenate([tris.reshape(-1, 1), np.round(uv.reshape(-1, 2) * 65536).astype(int)], axis=1)
        _, first, which = np.unique(corners, axis=0, return_index=True, return_inverse=True)
        point = tris.reshape(-1)[first]
        self.verts = list(units(p[point]))
        self.uvs = list(uv.reshape(-1, 2)[first])
        self.faces = [tuple(int(k) for k in t) for t in which.reshape(-1, 3)]
        names = list(carried)
        table = np.stack([carried[k] for k in names], axis=1)
        table /= table.sum(axis=1, keepdims=True)
        self.weights = [{names[k]: float(row[k]) for k in np.flatnonzero(row > 0.001)} for row in table[point]]
        self.where, self.facing = self.spread(p, tris, uv)
        self.canvas = self.lit(rgb, table, names, p, tris, uv)

    @staticmethod
    def over(values, tris, uv):
        """What each texel of the paint gets from its triangle's corners; NaN off them."""
        out = np.full((PAINT, PAINT, values.shape[-1]), np.nan)
        spots = np.stack([uv[..., 0], 1 - uv[..., 1]], axis=-1) * PAINT - 0.5
        for spot, corner in zip(spots, values[tris]):
            lo = np.maximum(np.floor(spot.min(axis=0)).astype(int) - 1, 0)
            hi = np.minimum(np.ceil(spot.max(axis=0)).astype(int) + 2, PAINT)
            (ax, ay), (bx, by), (cx, cy) = spot
            area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
            if abs(area) < 1e-9 or (hi <= lo).any():
                continue
            y, x = np.mgrid[lo[1]:hi[1], lo[0]:hi[0]]
            k1 = ((x - ax) * (cy - ay) - (cx - ax) * (y - ay)) / area
            k2 = ((bx - ax) * (y - ay) - (x - ax) * (by - ay)) / area
            k = np.stack([1 - k1 - k2, k1, k2], axis=-1)
            inside = (k > -0.35).all(axis=-1)
            out[y[inside], x[inside]] = k[inside] @ corner
        return out

    def spread(self, p, tris, uv):
        n = np.zeros_like(p)
        flat = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
        for k in range(3):
            np.add.at(n, tris[:, k], flat)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
        both = self.over(np.concatenate([p, n], axis=1), tris, uv)
        return both[..., :3], both[..., 3:]

    def lit(self, rgb, table, names, p, tris, uv):
        """Tripo's paint mended and dimmed to the lantern's light, over the strip."""
        w = self.w
        x, y = self.where[..., 0], self.where[..., 1]
        # Tripo made the back up: it takes the picture's.
        picture, top, k = w["picture"]
        back = man.Picture(f"{picture}_costas.jpg")
        on = np.nan_to_num(smooth(0.3, 0.6, -self.facing[..., 2]))[..., None]
        seen = back.paint(np.nan_to_num(man.MIDDLE - x * k), np.nan_to_num(top + (w["height"] - y) * k))
        rgb = rgb * (1 - on) + seen * on
        hands = [i for i, name in enumerate(names) if name.startswith(("head", "neck", "hand"))]
        arms = [i for i, name in enumerate(names) if name.startswith("forearm")]
        bare = self.over(np.stack([table[:, hands].sum(axis=1), table[:, arms].sum(axis=1)], axis=1), tris, uv)
        skin = np.clip(bare[..., 0] + bare[..., 1] * (1 - smooth(w["bare"] - 0.02, w["bare"], y)), 0, 1)
        light = w["cloth"] + (w["skin"] - w["cloth"]) * np.nan_to_num(skin)
        return np.concatenate([rgb * light[..., None], np.zeros((STRIP, PAINT, 3))])

    def shut_eyes(self):
        (ex, ey), (wide, high) = self.w["eyes"]
        x, y = self.where[..., 0], self.where[..., 1]
        paint = self.canvas[:PAINT]
        front = self.facing[..., 2] > 0.2
        for side in (1, -1):
            u, v = (x - side * ex) / wide, (ey - y) / high
            cheek = np.median(paint[front & (np.abs(u) < 0.8) & (v > 1.8) & (v < 3.2)], axis=0)
            cover = np.nan_to_num(np.clip((1 - u ** 2 - v ** 2) * 4, 0, 1)) * front
            lash = np.nan_to_num(np.clip(1.6 - np.abs(v - 0.55 * (1 - u ** 2)) / 0.16, 0, 1))
            lid = cheek * (0.95 - 0.15 * np.nan_to_num(u ** 2))[..., None] * (1 - 0.8 * lash[..., None])
            # Never lighter than the open eye, or each blink flashes two pale ovals,
            # an impostor's sign (tests/content/test_catalog.gd).
            shut = cover > 0
            lid *= min(1.0, 0.94 * paint[shut].mean() / lid[shut].mean())
            paint += (lid - paint) * cover[..., None]

    def take(self, brought):
        """A piece made in lamplighter's own sheet, whose paint lies in its rows
        from STRIP_FROM on, moved to the strip."""
        base = len(self.verts)
        high = PAINT + STRIP
        self.uvs = [np.array([u, 1 - (1 - v) * PAINT / high]) for u, v in self.uvs]
        self.uvs += [np.array([u, 1 - ((1 - v) * man.TEXTURE - STRIP_FROM + PAINT) / high]) for u, v in brought.uvs]
        self.verts += list(brought.verts)
        self.faces += [tuple(base + k for k in face) for face in brought.faces]
        self.weights += brought.weights
        self.canvas[PAINT:] = brought.canvas[STRIP_FROM:STRIP_FROM + STRIP]


def build(w):
    c.reset_scene()
    fig = Body(w)
    brought = Figure()
    w["bring"](brought)
    fig.take(brought)
    joints = {k: units(w[k]) for k in JOINTS} | {"sole": man.SOLE}
    return man.export_figure(fig, w["name"], joints, man.SOLE - w["height"] / man.SCALE, w["arms"], w["held"], w["apart"])


def main():
    build(GRAVEDIGGER)


if __name__ == "__main__":
    main()
