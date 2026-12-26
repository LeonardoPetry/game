# The Feira's mask theatre: the booth Matheus generated in Tripo Pro on 26/12
# (card #220) and the mask of 22/12 (card #184), both in arte/cenarios/feira/
# originais/, dressed by stops.py; the mask the player takes there and the one lost
# by the road.
# The free plan's booth (teatro_casa_tripo.glb) stays there too, unused: its wood
# came out stained up close.
#
# The weeping mask is the grinning one bent (weeping()), not a second model. BAND,
# weeping()'s heights and HOUSE_SCALE were measured on these models; a new one must
# be measured again. Reading them is tripo.py's.
# Left as it came: the booth's back, which Tripo mirrored from the front. It reads as
# a second window, boarded up, and is hardly seen from the road.
#
# Run: blender --background --factory-startup --python tools/blender/theater.py
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(__file__))
import camp  # noqa: E402
import common as c  # noqa: E402
import finds  # noqa: E402
import stops  # noqa: E402
import tripo  # noqa: E402

# The mask is 1 tall; face_mask's is 0.28 at size 1. The band round the head goes.
MASK, BAND = 0.3, -0.08
SOURCE = "teatro_mascara_tripo.glb"
HOUSE = "teatro_casa_pro_tripo.glb"
# Metres per unit, x a little wider so that the curtain fills the mouth; then its
# front boards go to the wall the dressing stands before.
HOUSE_SCALE = np.array([6.8, 6.1, 6.25])
HOUSE_AT = np.array([0.0, 0.53, 0.0])


def mask(co):
    # As face_mask lies: up +Y, its face to +Z, its rim at z 0.
    return np.stack([co[:, 0], co[:, 2] - 0.5, BAND - co[:, 1]], axis=1) * MASK


def weeping(co):
    """The grin turned over: the mouth's corners down and its middle up, the brows
    up between the eyes and down at the temples. How far, by the distance from the
    middle of the face; the least steep that turns it, or the lips fold over."""
    x, z = np.abs(co[:, 0]), co[:, 2]
    mouth = np.interp(x, [0, 0.06, 0.13, 0.20, 0.27, 0.36], [0.085, 0.07, -0.02, -0.135, -0.09, 0])
    brow = np.interp(x, [0, 0.05, 0.12, 0.22, 0.31, 0.375], [0.03, 0.075, 0.03, -0.045, -0.07, -0.03])
    out = co.copy()
    out[:, 2] += mouth * np.exp(-((z - 0.27) / 0.135) ** 2) + brow * np.exp(-((z - 0.66) / 0.13) ** 2)
    return out


def carved(shape, triangles=3_000):
    face = tripo.read(SOURCE, triangles, "tripo_mask_dark", shape, size=512, cut=BAND)
    camp.occlude(face, face, 0.1, False, 0.4)
    return face


def house():
    """The booth, its counter, mouth and posts where the dressing expects them."""
    obj = tripo.read(HOUSE, 30_000, "tripo_booth", lambda co: co * HOUSE_SCALE + HOUSE_AT, size=2048)
    obj.name = "tripo_booth_0"
    bpy.context.view_layer.update()
    return obj


def surfaces(obj):
    """How far out the boards come behind a mask hung at x, z (the nearest of what
    its whole face covers, or a plank nailed across would run through it), and how
    high the counter is under the candle."""
    tree = BVHTree.FromPolygons([v.co for v in obj.data.vertices], [p.vertices for p in obj.data.polygons])

    def at(x, z):
        hits = (tree.ray_cast(Vector((x + dx, -9, z + dz)), Vector((0, 1, 0)))[0] for dx in (-0.12, 0, 0.12) for dz in (-0.2, 0, 0.2))
        return min(hit.y for hit in hits if hit)
    return at, tree.ray_cast(Vector((*stops.CANDLE, 2.5)), Vector((0, 0, -1)))[0].z


def copy_of(obj):
    twin = bpy.data.objects.new(obj.name + "_twin", obj.data.copy())
    bpy.context.scene.collection.objects.link(twin)
    return twin


def theater():
    grins, tears = [], []

    def hang(k, at, size, sad=False):
        dark = (len(grins) + len(tears)) % 4 == 2
        (tears if sad else grins).append((at @ Matrix.Scale(size, 4), "tripo_mask_dark" if dark else "tripo_mask_pale"))
    stops.face_mask = hang
    k = camp.Kit("mask_theater")
    booth = house()
    stops.theater_dressing(k, *surfaces(booth))
    pieces = [c.join("red_mask_theater", k.reds), c.join("mask_theater", k.parts), booth]
    # What shades them is all of it together: the bench its own legs, too.
    whole = c.join("whole", [copy_of(obj) for obj in pieces[1:]])
    for obj in pieces:
        camp.occlude(obj, whole, 1.1, True, 0.25)
    bpy.data.objects.remove(whole)
    grin = carved(mask)
    tripo.coat("tripo_mask_dark", "tripo_mask_pale", 2)
    # The one to take is the lightest: it hangs among the others.
    tripo.coat("tripo_mask_dark", "tripo_mask_light", 3)
    pieces += tripo.copies(grin, grins)
    pieces += tripo.copies(carved(lambda co: mask(weeping(co))), tears, first=len(grins))
    tripo.write("mask_theater", pieces)


def loose(name, ribbons, at, shape, coat):
    """A mask off the wall: `at` lays it from face_mask's place into the model's."""
    k = camp.Kit(os.path.basename(name))
    ribbons(k)
    # With nothing behind it, what is lit shows through the eyes and the mouth.
    ring = [(0.088 * math.cos(a), 0.118 * math.sin(a) - 0.01, 0.025) for a in (math.tau * i / 16 for i in range(16))]
    k.mesh(ring, [tuple(range(16))], k.black, at)
    body = c.join(os.path.basename(name), k.parts)
    camp.occlude(body, body, 0.25, False, 0.35)
    tripo.write(name, [body, *tripo.copies(carved(shape), [(at, coat)])])


camp.FOLDER = os.path.join(c.ROOT, "assets", "graphics", "stop", "models")
theater()
# The one the player takes, and the one lost by the road, which weeps.
loose(os.path.join("..", "..", "finds", "mask"), finds.ribbons, finds.LEAN @ finds.STAND @ Matrix.Scale(1.95, 4), mask, "tripo_mask_light")
loose("lost_mask", stops.lost_ribbons, finds.STAND @ Matrix.Scale(1.7, 4), lambda co: mask(weeping(co)), "tripo_mask_light")
