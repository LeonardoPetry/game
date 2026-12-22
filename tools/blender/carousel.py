# PROTOTYPE (card #184), not for main: the Feira's carousel, the scripted
# structure of stops.py with the horse Matheus generated in Tripo on 22/12
# (arte/cenarios/feira/originais/carrossel_cavalo_tripo.glb). His choice, over the
# scripted horse and over Tripo's own structure, which lost the planks and the
# cloth's stripes (its source stays there too, unused).
#
# Each horse stands where the scripted one did, so the finds and card #153's white
# horse keep their places. It is one mesh worn by every node: ten copies would
# weigh ten times. HORSE, SADDLE and HOOVES were measured on this model; a new one
# must be measured again. Reading it is tripo.py's.
#
# Run: blender --background --factory-startup --python tools/blender/carousel.py
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import camp  # noqa: E402
import common as c  # noqa: E402
import stops  # noqa: E402
import tripo  # noqa: E402

HORSE = 1.9
SADDLE = -0.07  # where the pole goes through, along the source
HOOVES = 0.44


def main():
    spots = []
    stops.horse = lambda k, at, mat, trim, gallop=0.0: spots.append((at, "tripo_horse_pale" if mat in (k.mask, k.pale, k.cut) else "tripo_horse_dark"))
    k = tripo.held(stops, stops.carousel)
    pieces = [c.join("red_carousel", k.reds), c.join("carousel", k.parts)]
    for obj in pieces:
        camp.occlude(obj, pieces[-1], 1.4, True, 0.28)
    horse = tripo.read("carrossel_cavalo_tripo.glb", 6_000, "tripo_horse_dark", lambda co: (co - [SADDLE, 0, 0]) * HORSE + [0, 0, HOOVES])
    tripo.coat("tripo_horse_dark", "tripo_horse_pale", 3)
    camp.occlude(horse, horse, 0.6, False, 0.35)
    tripo.write("carousel", pieces + tripo.copies(horse, spots))


main()
