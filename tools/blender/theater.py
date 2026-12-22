# PROTOTYPE (card #184), not for main: the Feira's mask theatre with the booth and
# the mask Matheus generated in Tripo on 22/12 (arte/cenarios/feira/originais/
# teatro_casa_tripo.glb and teatro_mascara_tripo.glb), to be judged beside the
# scripted one (stops.py). TEATRO=<name> shows them in the game (stop_model.gd):
#   tripo: his booth and masks;   misto: the scripted booth, his masks.
# The curtain, the candle, the bench and where each mask hangs stay the scripted
# ones: the red must be a piece of its own, and the finds keep their places.
#
# The measures below were taken on these two models; new ones must be measured again.
# Run: blender --background --factory-startup --python tools/blender/theater.py
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(__file__))
import camp  # noqa: E402
import common as c  # noqa: E402
import stops  # noqa: E402
import tripo  # noqa: E402

# The booth: source -> metres. Its counter (0.326) and the top of its mouth (0.64)
# land on the scripted booth's, and its front wall (-0.28) on y -0.9.
WIDE, DEEP, WALL, FRONT = 5.9, 3.2, -0.28, -0.9
HEIGHTS = ([0.0, 0.326, 0.64, 1.0], [-0.05, 1.66, 3.36, 4.95])
# His mouth is wider than ours by this much: the curtain stretches to it.
MOUTH = 1.14
# The mask is 1 tall; face_mask's is 0.28 at size 1. The band round the head goes.
MASK, BAND = 0.3, -0.08


def booth(co):
    return np.stack([co[:, 0] * WIDE, (co[:, 1] - WALL) * DEEP + FRONT, np.interp(co[:, 2], *HEIGHTS)], axis=1)


def mask(co):
    # As face_mask lies: up +Y, its face to +Z, its rim at z 0.
    return np.stack([co[:, 0], co[:, 2] - 0.5, BAND - co[:, 1]], axis=1) * MASK


def build(name):
    spots = []
    stops.face_mask = lambda k, at, size, sad=False: spots.append((at @ Matrix.Scale(size, 4), "tripo_mask_dark" if sad else "tripo_mask_pale"))
    own = name.endswith("tripo")
    if own:
        def dressing():
            k = stops.Kit("mask_theater")
            stops.theater_dressing(k)
            k.write()
        k = tripo.held(stops, dressing)
    else:
        k = tripo.held(stops, stops.mask_theater)
    red, body = c.join("red_mask_theater", k.reds), c.join("mask_theater", k.parts)
    pieces = [red, body]
    if own:
        red.matrix_world = Matrix.Diagonal((MOUTH, 1, 1, 1)) @ red.matrix_world
        house = tripo.read("teatro_casa_tripo.glb", 12_000, "tripo_booth", booth)
        house.name = "tripo_booth_0"
        pieces.append(house)
        # Each mask to the board behind it, whatever its depth there.
        tree = BVHTree.FromPolygons([v.co for v in house.data.vertices], [p.vertices for p in house.data.polygons])
        for spot, _ in spots:
            hit = tree.ray_cast(Vector((spot.translation.x, -5, spot.translation.z)), Vector((0, 1, 0)))[0]
            if hit and hit.y < 0:
                spot.translation.y = hit.y - 0.01
    bpy.context.view_layer.update()
    for obj in pieces:
        camp.occlude(obj, pieces[-1], 1.1, True, 0.25)
    face = tripo.read("teatro_mascara_tripo.glb", 2_500, "tripo_mask_dark", mask, size=512, cut=BAND)
    tripo.coat("tripo_mask_dark", "tripo_mask_pale", 2)
    camp.occlude(face, face, 0.1, False, 0.4)
    tripo.write(name, pieces + tripo.copies(face, spots))


for model in ("mask_theater_tripo", "mask_theater_misto"):
    build(model)
