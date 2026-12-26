# The visitors' bodies made from the models Matheus generated in Tripo Pro (card
# #213), in place of the ones built by script from the pictures alone, whose shoulders and
# shoes showed as pieces up close. Tripo gives
# one standing mesh and one paint; here it is reduced, given the skeleton the game
# moves by name (figure.bones), sat on the bench and painted for the lantern.
#
# Left out on purpose: the generator's normal and metal maps, as the glove's, and
# Tripo's own skeleton, whose bones have other names.
#
# Usage, from the repo's root:
#   "$BLENDER" --background --factory-startup --python-exit-code 1 --python tools/blender/tripo_body.py [-- <output folder> [name...]]
import os
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree

sys.path.insert(0, os.path.dirname(__file__))
import common as c  # noqa: E402
import gravedigger  # noqa: E402
import figure as man  # noqa: E402
import props  # noqa: E402
from figure import Figure, smooth  # noqa: E402

# The paint is Tripo's, this wide, and below it a strip for what the figure brings.
PAINT = 1024
STRIP_FROM = 640
JOINTS = ("hips", "spine", "chest", "neck", "pivot", "shoulder", "elbow", "wrist", "thigh", "knee", "ankle")



def gravedigger_arms(name, s, at, turns, head):
    """As in gravedigger.py, the left hand lower: this lap is flatter."""
    wrist, out, across, hand = gravedigger.arms(name, s, at, turns, head)
    return (wrist + Vector((0, 0.03, -0.035)) if name == "L" else wrist), out, across, hand


def thigh_arms(name, s, at, turns, head):
    """A hand on each thigh, over the coat."""
    along = (at[f"shin.{name}"] - at[f"thigh.{name}"]).normalized()
    wrist = at[f"thigh.{name}"] + along * 0.2 + Vector((-s * 0.005, 0, 0.185))
    return wrist, Vector((s * 0.35, -0.9, -0.1)), (-s * 0.6, 0.4, 0.8), (along + Vector((-s * 0.25, 0, -0.12)), (-s, 0.25, 0))


def laid_hands(name, s, at, turns, head):
    """One hand laid over the other in his lap, as he stands at the door."""
    wrist = Vector((s * 0.105, 0.2, 0.7 if name == "L" else 0.68))
    return wrist, Vector((s * 0.6, -0.7, -0.4)), (-s * 0.2, 0.3, 0.93), (Vector((-s * 0.85, 0.45, -0.3)), (-s * 0.25, 0.3, 0.92))


def boy_arms(name, s, at, turns, head):
    """Both hands against the coat, at its edges, as at the door."""
    wrist = Vector((s * 0.112, 0.15, 0.668))
    return wrist, Vector((s * 0.9, -0.3, -0.35)), (-s * 0.1, 0.3, 0.95), (Vector((-s * 0.95, -0.02, -0.3)), (0.0, 0.2, 0.97))


def courier_arms(name, s, at, turns, head):
    """Both hands over the satchel, one on the other: nobody else touches it."""
    wrist = Vector((s * 0.115, 0.25, 0.765 if name == "R" else 0.755))
    return wrist, Vector((s * 0.45, -0.75, -0.45)), (-s * 0.2, 0.25, 0.95), (Vector((-s * 0.85, 0.35, -0.3)), (-s * 0.25, 0.3, 0.92))


def drawn_out(p):
    """The Apresentador's neck and arms made longer than a man's, and than Tripo's:
    almost a man is what makes him wrong."""
    p = p.copy()
    side = np.sign(p[:, 0])
    shoulder, wrist = np.array([0.24, 1.67, -0.07]), np.array([0.629, 1.128, 0.045])
    way = (wrist - shoulder) / np.linalg.norm(wrist - shoulder)
    mirrored = p * np.stack([side, np.ones(len(p)), np.ones(len(p))], axis=1)
    along = np.maximum((mirrored - shoulder) @ way, 0)
    edge = np.interp(p[:, 1], [0.9, 1.128, 1.402, 1.54, 1.67], [0.5, 0.5, 0.29, 0.205, 0.215])
    arm = smooth(-0.02, 0.02, np.abs(p[:, 0]) - edge) * (p[:, 1] > 0.8)
    mirrored += way * (0.2 * along * arm)[:, None]
    p = mirrored * np.stack([side, np.ones(len(p)), np.ones(len(p))], axis=1)
    p[:, 1] += 0.094 * smooth(1.82, 1.90, p[:, 1] + 0.35 * np.clip(p[:, 2] - 0.02, 0, 0.12))
    return p


def bride_brings(fig):
    props.add_veil(fig)
    props.add_bouquet(fig)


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
    "picture": "coveira", "bring": gravedigger.add_shovel, "arms": gravedigger_arms, "held": ("leant", "hips"),
    "apart": 6.0,
}
LAMPLIGHTER = {
    "name": "lamplighter", "source": "acendedor_tripo.glb", "height": 1.42, "triangles": 16_000,
    "cloth": 0.9, "skin": 0.58, "gloved": True, "legs_apart": 0.05, "chin": 0.35,
    "hips": (0, 0.746, 0), "spine": (0, 0.851, 0), "chest": (0, 0.99, 0), "neck": (0, 1.175, -0.03), "pivot": (0, 1.25, -0.01),
    "shoulder": (0.145, 1.10, -0.045), "elbow": (0.258, 0.86, -0.03), "wrist": (0.343, 0.705, 0.02),
    "thigh": (0.09, 0.746, 0), "knee": (0.108, 0.41, 0), "ankle": (0.115, 0.10, -0.03),
    "skirt": (0.86, 0.30), "eyes": ((0.034, 1.296), (0.018, 0.008)),
    # Horns of hair over his ears.
    "trim": lambda p: np.where((np.abs(p[:, 0]) > 0.086) & (p[:, 1] > 1.314) & (p[:, 1] < 1.36), np.sign(p[:, 0]) * 0.086, p[:, 0]),
    "picture": "acendedor", "arms": thigh_arms, "apart": 9.0,
}
TICKET_SELLER = {
    "name": "ticket_seller", "source": "velho_tripo.glb", "height": 1.42, "triangles": 16_000,
    "cloth": 0.9, "skin": 0.58, "legs_apart": 0.05, "chin": 0.35,
    "hips": (0, 0.746, 0), "spine": (0, 0.851, 0), "chest": (0, 0.99, 0), "neck": (0, 1.175, -0.03), "pivot": (0, 1.25, -0.01),
    "shoulder": (0.135, 1.11, -0.04), "elbow": (0.218, 0.88, -0.03), "wrist": (0.259, 0.69, 0.02),
    "thigh": (0.085, 0.746, 0), "knee": (0.092, 0.41, 0), "ankle": (0.10, 0.10, -0.03),
    "skirt": (0.86, 0.50), "eyes": ((0.032, 1.303), (0.019, 0.009)),
    # Only his front was ever drawn: the back stays as Tripo made it up.
    "arms": laid_hands, "apart": 6.0,
}
MASKED_BOY = {
    "name": "masked_boy", "source": "menino_tripo.glb", "height": 1.255, "triangles": 16_000,
    "cloth": 0.85, "skin": 0.6, "legs_apart": 0.05, "chin": 0.35,
    "hips": (0, 0.657, 0), "spine": (0, 0.753, 0), "chest": (0, 0.865, 0), "neck": (0, 1.0, -0.02), "pivot": (0, 1.065, 0.0),
    "shoulder": (0.115, 0.955, -0.03), "elbow": (0.187, 0.76, -0.02), "wrist": (0.241, 0.605, 0.02),
    "thigh": (0.066, 0.657, 0), "knee": (0.078, 0.375, 0), "ankle": (0.085, 0.09, -0.02),
    "skirt": (0.75, 0.29), "eyes": ((0.034, 1.119), (0.019, 0.0125)),
    "picture": "menino", "arms": boy_arms, "apart": 7.0,
}
MOTHER = {
    "name": "mother", "source": "mae_tripo.glb", "height": 1.457, "triangles": 16_000,
    "cloth": 0.68, "skin": 0.6, "chin": 0.35,
    "hips": (0, 0.746, 0), "spine": (0, 0.872, 0), "chest": (0, 1.0, 0), "neck": (0, 1.195, -0.03), "pivot": (0, 1.27, 0.0),
    "shoulder": (0.135, 1.13, -0.04), "elbow": (0.225, 0.90, -0.03), "wrist": (0.297, 0.76, 0.02),
    "thigh": (0.08, 0.746, 0), "knee": (0.092, 0.423, 0), "ankle": (0.095, 0.103, -0.02),
    "skirt": (0.86, 0.20), "eyes": ((0.0315, 1.327), (0.019, 0.009)),
    "picture": "mae", "bring": props.add_doll, "strip": 384, "arms": props.mother_arms, "held": ("held", "chest"), "apart": 2.0,
}
BRIDE = {
    "name": "bride", "source": "noiva_tripo.glb", "height": 1.449, "triangles": 16_000,
    "cloth": 0.66, "skin": 0.58, "chin": 0.35,
    "hips": (0, 0.746, 0), "spine": (0, 0.872, 0), "chest": (0, 1.0, 0), "neck": (0, 1.19, -0.02), "pivot": (0, 1.265, 0.0),
    "shoulder": (0.125, 1.12, -0.02), "elbow": (0.198, 0.90, -0.02), "wrist": (0.262, 0.76, 0.02),
    "thigh": (0.07, 0.746, 0), "knee": (0.072, 0.423, 0), "ankle": (0.075, 0.103, -0.02),
    "skirt": (0.86, 0.21), "eyes": ((0.033, 1.309), (0.018, 0.0085)),
    # Tripo lit her hard from her left and left the rest in the dark.
    "picture": "noiva", "relit": True,
    # The rose in her hair, out through the veil.
    "trim": lambda p: np.where((p[:, 0] < -0.085) & (p[:, 1] > 1.23), -0.085 + (p[:, 0] + 0.085) * 0.3, p[:, 0]),
    "bring": bride_brings, "strip": 384, "arms": props.bride_arms, "held": ("held", "hand.R"), "apart": 2.0,
}
COURIER = {
    "name": "courier", "source": "capuz_tripo.glb", "height": 1.445, "triangles": 20_000,
    # The locks over her forehead, thinned, tore an eyebrow in two.
    "spared": (0.085, 1.21, 1.41),
    "cloth": 0.8, "skin": 0.58, "legs_apart": 0.05, "chin": 0.35,
    # The satchel hangs on her right at the door and in the picture of her back, and on
    # her left in the front's: on the bench it would read as an impostor's sign. Her
    # face, with its scar, was on the right side already.
    "mirrored": True, "face": ((0.004, 1.297), (0.058, 0.075)),
    "hips": (0, 0.746, 0), "spine": (0, 0.872, 0), "chest": (0, 1.0, 0), "neck": (0, 1.185, -0.02), "pivot": (0, 1.265, 0.0),
    "shoulder": (0.135, 1.12, -0.03), "elbow": (0.217, 0.90, -0.02), "wrist": (0.297, 0.74, 0.02),
    "thigh": (0.085, 0.746, 0), "knee": (0.10, 0.41, 0), "ankle": (0.115, 0.103, -0.02),
    "skirt": (0.86, 0.36), "eyes": ((0.031, 1.317), (0.017, 0.008)),
    # The satchel, in the mesh, goes up from her hip to her lap when she sits: its
    # box, and how far.
    "satchel": ((-0.24, 0.655, 0.095), (-0.065, 0.845, 0.3)), "arms": courier_arms, "held": ("held", "hips", (-0.15, -0.095, -0.11)),
    "picture": "capuz", "apart": 6.0,
}
RINGMASTER = {
    # Tripo's height; drawn_out() takes him to 2.364, as the game expects.
    "name": "ringmaster", "source": "apresentador_tripo.glb", "height": 2.27, "triangles": 18_000,
    "cloth": 0.95, "skin": 0.72, "legs_apart": 0.05, "chin": 0.35, "shape": drawn_out,
    "hips": (0, 1.05, 0), "spine": (0, 1.266, 0), "chest": (0, 1.488, 0), "neck": (0, 1.83, -0.04), "pivot": (0, 1.99, -0.01),
    "shoulder": (0.24, 1.67, -0.07), "elbow": (0.436, 1.348, -0.03), "wrist": (0.707, 1.02, 0.07),
    "thigh": (0.10, 1.05, 0), "knee": (0.125, 0.65, 0), "ankle": (0.145, 0.115, -0.03),
    "skirt": (1.2, 0.84), "tails": (-0.105, -0.125, 0.62), "hand": 0.4,
    # Heights, and how far out the arm begins at each: his hang wide of the coat.
    "armpits": ([0.7, 1.0, 1.16, 1.345, 1.49, 1.62, 1.73], [0.45, 0.42, 0.37, 0.27, 0.222, 0.235, 0.22]),
    # The game moves him (game/carriage/ringmaster_figure.gd), and he has no eyes.
    "seated": False, "apart": 0.0,
}


def read(w):
    """The mesh as arrays, standing on the floor, facing ahead: points, triangles,
    the UV of each corner, and the paint."""
    obj = c.read_generated(os.path.join(man.SOURCES, w["source"]))
    spared = None
    if "spared" in w:
        full = np.empty(len(obj.data.vertices) * 3)
        obj.data.vertices.foreach_get("co", full)
        full = full.reshape(-1, 3) * w["height"] / np.ptp(full[2::3])
        (across, low, high) = w["spared"]
        up = full[:, 2] - full[:, 2].min()
        spared = np.flatnonzero((np.abs(full[:, 0]) < across) & (up > low) & (up < high) & (full[:, 1] < 0))
    c.reduce(obj, w["triangles"], spared)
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
    if w.get("mirrored"):
        p[:, 0] *= -1
    waist = p[np.abs(p[:, 1] - w["spine"][1]) < 0.04]
    waist = waist[np.abs(waist[:, 0]) < 0.1]
    p[:, 2] -= (waist[:, 2].min() + waist[:, 2].max()) / 2
    if "trim" in w:
        p[:, 0] = w["trim"](p)
    if "shape" in w:
        p = w["shape"](p)
    turn = slice(None, None, -1 if w.get("mirrored") else 1)
    tris = np.array([t.vertices[:] for t in mesh.loop_triangles])[:, turn]
    loops = np.array([t.loops[:] for t in mesh.loop_triangles])[:, turn]
    uv = np.empty(len(mesh.loops) * 2)
    mesh.uv_layers.active.data.foreach_get("uv", uv)
    image = c.albedo_node(obj).image
    image.scale(PAINT, PAINT)
    rgb = c.pixels(image)[::-1].astype(np.float64)
    rgb = ungreen(rgb)
    bpy.data.objects.remove(obj)
    return p, tris, uv.reshape(-1, 2)[loops], rgb


def ungreen(rgb):
    """The pictures' green ground, caught in the thin ends: dark, as what is round it."""
    most = np.maximum(rgb[..., 0], rgb[..., 2])
    dark = 1 - 0.6 * smooth(4, 24, rgb[..., 1] - most)
    return np.stack([rgb[..., 0], np.minimum(rgb[..., 1], most), rgb[..., 2]], axis=-1) * dark[..., None]


def around(where, values, share, size=0.016):
    """The mean of the values about each point, weighed by share, over some 4 cm."""
    lo = where.min(axis=0) - 3 * size
    spot = (where - lo) / size
    shape = tuple(np.ceil(spot.max(axis=0)).astype(int) + 4)
    grid = np.zeros(shape + (4,))
    cell = np.round(spot).astype(int)
    np.add.at(grid, tuple(cell.T), np.concatenate([values * share[:, None], share[:, None]], axis=1))
    for _ in range(2):
        for axis in range(3):
            grid = grid + np.roll(grid, 1, axis) + np.roll(grid, -1, axis)
    base = np.floor(spot).astype(int)
    part = spot - base
    out = np.zeros((len(where), 4))
    for corner in np.ndindex(2, 2, 2):
        weight = np.prod(np.where(corner, part, 1 - part), axis=1)
        out += grid[tuple((base + corner).T)] * weight[:, None]
    return out[:, :3] / np.maximum(out[:, 3:], 1e-9)


def joined(arm, hand, p, tris):
    """The arm without what is not one piece with its hand: the coat's side passes the
    line that parts them, and hung from the hand it crossed the lap as a blade."""
    _, spot = np.unique(np.round(p, 4), axis=0, return_inverse=True)
    spot = spot.reshape(-1)
    edges = np.concatenate([spot[tris[:, [0, 1]]], spot[tris[:, [1, 2]]], spot[tris[:, [2, 0]]]])
    inside = np.zeros(spot.max() + 1, dtype=bool)
    inside[spot[arm > 0.3]] = True
    own = np.zeros_like(inside)
    own[spot[np.argmin(np.linalg.norm(p - hand, axis=1))]] = True

    def reach(within):
        a, b = edges.T
        found = own.copy()
        found[b[own[a]]] = True
        found[a[own[b]]] = True
        return found & (within | own)
    while True:
        more = reach(inside)
        if (more == own).all():
            break
        own = more
    # And the few points round it where it fades into the trunk.
    for _ in range(4):
        own = reach(np.ones_like(own))
    return arm * own[spot]


def weights(w, p, tris):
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
        if "armpits" in w:
            edge = np.interp(y, *w["armpits"])
        soft = np.interp(y, [elbow[1], shoulder[1]], [0.006, 0.035])
        arm = smooth(-1, 1, (out_x - edge) / soft) * (y > wrist[1] - w.get("hand", 0.2))
        along = (elbow - shoulder) / np.linalg.norm(elbow - shoulder)
        fore = smooth(-0.035, 0.035, (p - elbow) @ along)
        way = (wrist - elbow) / np.linalg.norm(wrist - elbow)
        hand = smooth(-0.02, 0.02, (p - wrist) @ way)
        # Wide hair and ears hang over the shoulders and are not the arms'.
        arm = arm * (1 - smooth(j["neck"][1] + 0.01, j["neck"][1] + 0.05, y))
        arm = joined(arm, wrist, p, tris)
        out[f"upperarm.{name}"] = arm * (1 - fore)
        out[f"forearm.{name}"] = arm * fore * (1 - hand)
        out[f"hand.{name}"] = arm * fore * hand
        left = left * (1 - arm)
    # From the head down, each takes what the one above left.
    # The chin hangs lower than the nape and still is the head's.
    tilted = y + w.get("chin", 0.0) * np.clip(p[:, 2] - 0.02, 0, 0.12)
    head = smooth(j["pivot"][1] - 0.045, j["pivot"][1] - 0.005, tilted) * left
    neck = smooth(j["neck"][1] - 0.02, j["neck"][1] + 0.02, y) * left - head
    chest = smooth(j["chest"][1] - 0.06, j["chest"][1] + 0.03, y) * left - head - neck
    spine = smooth(j["spine"][1] - 0.05, j["spine"][1] + 0.03, y) * left - head - neck - chest
    below = left - head - neck - chest - spine
    legs = below * (1 - smooth(j["hips"][1] - 0.05, j["hips"][1] + 0.07, y))
    if "tails" in w:
        # Coat tails hang from the hips, whatever the legs do.
        legs = legs * (1 - smooth(-w["tails"][0], -w["tails"][1], -p[:, 2]) * (y > w["tails"][2]))
    shin = 1 - smooth(j["knee"][1] - 0.07, j["knee"][1] + 0.07, y)
    foot = 1 - smooth(j["ankle"][1] - 0.02, j["ankle"][1] + 0.02, y)
    out |= {"head": head, "neck": neck, "chest": chest, "spine": spine, "hips": below - legs}
    # A skirt goes from one leg to the other; trousers do not.
    blend = w.get("legs_apart", 0.09)
    to_left = smooth(-blend, blend, x)
    for name, share in (("L", to_left), ("R", 1 - to_left)):
        bare = np.where(y < w["skirt"][1], (x > 0) == (name == "L"), share)
        out[f"thigh.{name}"] = legs * (1 - shin) * bare
        out[f"shin.{name}"] = legs * shin * (1 - foot) * bare
        out[f"foot.{name}"] = legs * shin * foot * bare
    if "satchel" in w:
        lo, hi = (np.array(k) for k in w["satchel"])
        inside = np.min(np.minimum(p - lo, hi - p), axis=1)
        held = smooth(-0.004, 0.004, inside)
        out = {name: share * (1 - held) for name, share in out.items()} | {"held": held}
    return out


def units(p):
    """Metres of the standing figure to the units the skeleton is made in."""
    p = np.asarray(p, dtype=float)
    return np.stack([p[..., 0] / man.SCALE, man.SOLE - p[..., 1] / man.SCALE, man.HIPS[2] - p[..., 2] / man.SCALE], axis=-1)


class Body(Figure):
    """The generated mesh as one of the figures, for its skeleton, its
    seat and its export."""

    def __init__(self, w):
        super().__init__()
        p, tris, uv, rgb = read(w)
        self.w = w
        carried = weights(w, p, tris)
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
        hands = [i for i, name in enumerate(names) if name.startswith(("head", "neck") if w.get("gloved") else ("head", "neck", "hand"))]
        arms = [i for i, name in enumerate(names) if name.startswith("forearm")]
        bare = np.nan_to_num(self.over(np.stack([table[:, hands].sum(axis=1), table[:, arms].sum(axis=1)], axis=1), tris, uv))
        skin = bare[..., 0]
        if "bare" in w:
            skin = np.clip(skin + bare[..., 1] * (1 - smooth(w["bare"] - 0.02, w["bare"], y)), 0, 1)
        # Tripo made the back up: it takes the picture's.
        if "picture" in w:
            back = self.pictured("costas", -1)
            on = np.nan_to_num(smooth(0.3, 0.6, -self.facing[..., 2]))[..., None]
            if w.get("relit"):
                front = self.pictured("frente", 1)
                rgb = self.relight(rgb, front, back)
                ahead = np.nan_to_num(smooth(0.25, 0.55, self.facing[..., 2]))[..., None]
                rgb = rgb * (1 - ahead) + front * ahead
                # Not on her head: that picture has the flowers on the wrong side.
                on = on * (1 - np.nan_to_num(smooth(w["neck"][1], w["neck"][1] + 0.04, y)))[..., None]
            rgb = rgb * (1 - on) + back * on
        if "face" in w:
            # Turned over with the body, the face goes back to the side it was on.
            (mx, my), (wide, high) = w["face"]
            far = ((self.where[..., 0] - mx) / wide) ** 2 + ((y - my) / high) ** 2
            on = np.nan_to_num((1 - smooth(0.6, 1, far)) * smooth(0.1, 0.35, self.facing[..., 2]))[..., None]
            rgb = rgb * (1 - on) + self.turned_over(rgb, on[..., 0] > 0, mx) * on
        light = w["cloth"] + (w["skin"] - w["cloth"]) * np.nan_to_num(skin)
        return rgb * light[..., None]

    def pictured(self, view, way):
        """One of the pictures it was made from, laid over it from the front or from
        the back."""
        w = self.w
        picture = man.Picture(f"{w['picture']}_{view}.jpg")
        rows = np.flatnonzero(picture.right > 0) / picture.k
        k = (rows[-1] - rows[0]) / w["height"]
        across = self.where[..., 0] * way
        return ungreen(picture.paint(np.nan_to_num(man.MIDDLE + across * k), np.nan_to_num(rows[0] + (w["height"] - self.where[..., 1]) * k)))

    def turned_over(self, rgb, on, middle):
        """The paint there, each texel from the one across the middle of the face."""
        spots = np.argwhere(on)
        tree = KDTree(len(spots))
        for index, (row, col) in enumerate(spots):
            tree.insert(self.where[row, col], index)
        tree.balance()
        out = rgb.copy()
        for row, col in spots:
            x, y, z = self.where[row, col]
            out[row, col] = rgb[tuple(spots[tree.find((2 * middle - x, y, z))[1]])]
        return out

    def relight(self, rgb, front, back):
        """Tripo's detail under the pictures' colours: what is about each point is
        brought to what the pictures have there."""
        on = ~np.isnan(self.where[..., 0])
        where, ahead = self.where[on], self.facing[on][:, 2]
        seen = np.where((ahead > 0)[:, None], front[on], back[on])
        wanted = around(where, seen, np.abs(ahead) ** 2 + 1e-3)
        own = np.clip(rgb[on] / np.maximum(around(where, rgb[on], np.ones(len(where))), 12), 0.4, 1.6)
        out = rgb.copy()
        out[on] = np.minimum(wanted * (0.4 + 0.6 * own), 255)
        return out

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
        """A piece made in figure.py's own sheet, whose paint lies in its rows
        from STRIP_FROM on, moved to the strip."""
        base = len(self.verts)
        strip = self.w.get("strip", 256)
        high = PAINT + strip
        self.uvs = [np.array([u, 1 - (1 - v) * PAINT / high]) for u, v in self.uvs]
        self.uvs += [np.array([u, 1 - ((1 - v) * man.TEXTURE - STRIP_FROM + PAINT) / high]) for u, v in brought.uvs]
        self.verts += list(brought.verts)
        self.faces += [tuple(base + k for k in face) for face in brought.faces]
        self.weights += brought.weights
        self.canvas = np.concatenate([self.canvas, brought.canvas[STRIP_FROM:STRIP_FROM + strip]])


def build(w):
    c.reset_scene()
    fig = Body(w)
    if "bring" in w:
        brought = Figure()
        w["bring"](brought)
        fig.take(brought)
    joints = {k: units(w[k]) for k in JOINTS} | {"sole": man.SOLE}
    top = min(v[1] for v in fig.verts)
    return man.export_figure(fig, w["name"], joints, top, w.get("arms"), w.get("held"), w["apart"], w.get("seated", True))


VISITORS = (GRAVEDIGGER, LAMPLIGHTER, TICKET_SELLER, MASKED_BOY, MOTHER, BRIDE, COURIER, RINGMASTER)


def main():
    """All of them, or only the one named after the folder."""
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for w in VISITORS:
        if len(args) < 2 or w["name"] in args[1:]:
            build(w)


if __name__ == "__main__":
    main()
