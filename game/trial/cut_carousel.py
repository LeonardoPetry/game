# Cuts the painted carousel (assets/graphics/stop/feira/carousel.png) into what
# turns and what does not (card #153): the painting with no horses and no poles,
# two horses and a pole. The places are in the painting's pixels, read by eye on
# it enlarged. What the horses hid of the column and of the floor is the wood
# beside it, mirrored. A prototype's cut: a carousel painted in parts is the art's.
# From the repo's root:  python game/trial/cut_carousel.py
import numpy as np
from PIL import Image, ImageDraw

SOURCE = "assets/graphics/stop/feira/carousel.png"
OUT = "assets/graphics/trial/"
POLES = [(203, 206), (212, 214), (225, 227), (249, 252), (254, 257), (261, 263), (269, 272), (315, 318), (355, 359),
         (367, 369), (386, 389), (397, 399), (415, 416), (421, 424), (427, 429)]
RAGS = [(188, 202), (215, 221), (405, 413)]
LAMPS = [(235, 248), (371, 385)]
WHITE = [(280, 186), (283, 181), (289, 180), (291, 178), (299, 177), (301, 175), (308, 178), (318, 176), (322, 172), (323, 165),
         (328, 160), (336, 158), (341, 158), (344, 165), (347, 172), (344, 175), (338, 173), (334, 177), (333, 183), (331, 188),
         (336, 192), (342, 192), (341, 196), (342, 202), (341, 209), (336, 211), (333, 209), (337, 203), (339, 200), (330, 198),
         (322, 197), (313, 198), (303, 198), (300, 203), (305, 212), (306, 218), (301, 217), (295, 208), (293, 201), (289, 205),
         (285, 212), (283, 219), (278, 220), (281, 211), (284, 202), (289, 194), (288, 188), (284, 190), (283, 195), (279, 197)]
BROWN = [(362, 180), (366, 175), (378, 171), (386, 172), (391, 168), (392, 162), (398, 156), (405, 155), (409, 165), (409, 169),
         (404, 168), (401, 167), (400, 175), (402, 185), (407, 187), (406, 190), (405, 200), (401, 202), (401, 195), (398, 190),
         (388, 189), (380, 190), (379, 196), (376, 202), (379, 208), (376, 211), (371, 205), (371, 196), (369, 192), (366, 198),
         (364, 207), (359, 213), (358, 208), (361, 200), (363, 190), (361, 186)]


def fold(k, period):
    """0, 1 .. period-1, period-1 .. 0, and again."""
    k = k % (2 * period)
    return k if k < period else 2 * period - 1 - k


def horse(image, outline, name):
    mask = Image.new("L", image.size, 0)
    ImageDraw.Draw(mask).polygon(outline, fill=255, outline=255)
    cut = np.asarray(image).copy()
    cut[..., 3] = np.minimum(cut[..., 3], np.asarray(mask))
    xs, ys = zip(*outline)
    # Its foot is the picture's: the game stands it on the floor.
    Image.fromarray(cut).crop((min(xs), min(ys), max(xs) + 1, max(ys) + 1)).save(OUT + name)


image = Image.open(SOURCE).convert("RGBA")
horse(image, WHITE, "horse_white.png")
horse(image, BROWN, "horse_brown.png")
old = np.asarray(image)
new = old.copy()

# The pole, from a stretch of one with the sky behind.
pole = np.stack([old[140 + fold(k, 24), 269:273] for k in range(116)])
pole[..., 3] = 255
Image.fromarray(pole).save(OUT + "pole.png")


def within(x, spans):
    return any(a <= x <= b for a, b in spans)


# Under the roof: each pole takes the pixels beside it.
for a, b in POLES:
    for x in range(a, b + 1):
        beside = a - 1 - (x - a)
        new[104:160, x] = new[104:160, beside]
# The planks of the column stand: one tone for each, a little uneven down it.
rng = np.random.default_rng(153)
grain = np.repeat(rng.uniform(0.82, 1.12, (22, 700)), 3, axis=0)
for x in range(184, 445):
    for y in range(136, 222):
        inside = 281 <= x <= 349 if y >= 150 else 272 + (y - 136) * 0.5 <= x <= 356 - (y - 136) * 0.45
        floor = 207 + 5 * ((x - 315) / 130) ** 2
        if y < 150 and (within(x, RAGS) or within(x, LAMPS)) and not within(x, POLES):
            continue
        if x >= 340 and y >= 212:
            continue
        if y >= floor and not (inside and y < 213):
            # The front planks, folded back over the floor.
            new[y, x] = old[223 + fold(221 - y, 7), min(x, 333) if x < 340 else x - 110]
            new[y, x, :3] = new[y, x, :3] * 0.8
        elif inside:
            if y >= 157:
                plank = new[153:157, min(max(x, 283), 346), :3].mean(axis=0)
                new[y, x, :3] = np.clip(plank * grain[y - 157, x] * (1.1 - 0.45 * (y - 157) / 56), 0, 255)
                new[y, x, 3] = 255
        else:
            new[y, x, 3] = 0
Image.fromarray(new).save(OUT + "carousel_bare.png")
