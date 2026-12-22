# PROTOTYPE (card #184), not for main: the Feira's mask theatre, the scripted booth
# of stops.py with the mask Matheus generated in Tripo on 22/12 (arte/cenarios/
# feira/originais/teatro_mascara_tripo.glb), the mask the player takes there and the
# one lost by the road.
# His choice, over Tripo's own booth, whose wood came out stained up close and
# whose mouth showed its back wall (its source stays there too, unused).
#
# The weeping mask is the grinning one bent (weeping()), not a second model. Each
# mask hangs where the scripted one did. BAND and weeping()'s heights were measured
# on this model; a new one must be measured again. Reading it is tripo.py's.
#
# Run: blender --background --factory-startup --python tools/blender/theater.py
import math
import os
import sys

import numpy as np
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(__file__))
import camp  # noqa: E402
import common as c  # noqa: E402
import finds  # noqa: E402
import stops  # noqa: E402
import tripo  # noqa: E402

# The mask is 1 tall; face_mask's is 0.28 at size 1. The band round the head goes.
MASK, BAND = 0.3, -0.08
SOURCE = "teatro_mascara_tripo.glb"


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


def theater():
    grins, tears = [], []

    def hang(k, at, size, sad=False):
        dark = (len(grins) + len(tears)) % 4 == 2
        (tears if sad else grins).append((at @ Matrix.Scale(size, 4), "tripo_mask_dark" if dark else "tripo_mask_pale"))
    stops.face_mask = hang
    k = tripo.held(stops, stops.mask_theater)
    pieces = [c.join("red_mask_theater", k.reds), c.join("mask_theater", k.parts)]
    for obj in pieces:
        camp.occlude(obj, pieces[-1], 1.1, True, 0.25)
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
