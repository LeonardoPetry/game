# The pieces of the map the protagonist draws (card #137), out of the approved
# woodcut of the Feira (arte/mapas/originais/mapa_feira.jpg, card #59):
#   ink.png     only the ink of the drawing, as alpha, without its parchment;
#   sketch.png  the places alone as a pencil study, made from hearsay before
#               seeing them: the same drawing without its ground, as alpha;
#   places.png  whose each spot of the sheet is, one channel a place (carousel,
#               wheel, theater, camp; what is left is the gate's), so the game
#               uncovers them one by one;
#   paper.png   the empty parchment.
# The gate is not in the drawing, which only has the road leaving: it is drawn
# here, in the same line.
#
# Usage, from the repo's root:
#   python tools/art_pipeline/map_sheet.py [output folder]
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "arte" / "mapas" / "originais" / "mapa_feira.jpg"
# What of the source goes on the sheet: inside its stained rim.
CROP = (150, 110, 2170, 1600)
SIZE = (1040, 768)
PAPER = (1280, 800)
# What each study keeps, in the drawing's pixels: an oval (x, y, rx, ry) or the
# corners round it.
STUDIES = [
    [(278, 215, 124, 128)],
    [(722, 152, 130, 142)], [(690, 160), (750, 160), (815, 348), (612, 340)],
    [(60, 440), (90, 385), (150, 360), (262, 400), (262, 505), (110, 550), (62, 500)],
    [(110, 690, 92, 112)],
    [(700, 430), (860, 430), (985, 500), (1010, 640), (930, 745), (720, 745), (560, 660), (575, 575), (690, 600), (850, 600), (850, 540), (700, 500)],
]
# The middle of each place, in the drawing cropped to SIZE.
PLACES = {"carousel": (265, 245), "wheel": (690, 225), "theater": (150, 455), "camp": (760, 595), "gate": (110, 705)}


def blur(a, r):
    return np.asarray(Image.fromarray(np.clip(a, 0, 255).astype("uint8")).filter(ImageFilter.GaussianBlur(r)), float)


def noise(size, cell, seed):
    rng = np.random.default_rng(seed)
    small = rng.random((size[1] // cell + 3, size[0] // cell + 3)) * 255
    return np.asarray(Image.fromarray(small.astype("uint8")).resize(size, Image.BICUBIC), float) / 127.5 - 1


def ink_of(image):
    grey = image.convert("L")
    around = grey.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(28))
    ratio = np.asarray(grey, float) / np.maximum(np.asarray(around, float), 1)
    return np.clip((0.80 - ratio) / 0.38, 0, 1)


def gate():
    """The Feira's gate over the road: two posts, a board bent over them, a
    grinning mask in the middle and rags."""
    s = 4
    im = Image.new("L", (190 * s, 190 * s), 0)
    clear = Image.new("L", im.size, 0)
    d, k = ImageDraw.Draw(im), ImageDraw.Draw(clear)
    rng = np.random.default_rng(3)

    def line(points, width, on=d, fill=255):
        on.line([(x * s, y * s) for x, y in points], fill=fill, width=int(width * s), joint="curve")

    def shade(x0, x1, top, low, step):
        x = x0
        while x < x1:
            line([(x, top(x) + rng.uniform(0, 3)), (x + rng.uniform(-0.6, 0.6), low(x) - rng.uniform(0, 5))], 0.7)
            x += step * rng.uniform(0.7, 1.3)

    for x in (34, 138):
        box = [(x, 62), (x + 18, 60), (x + 19, 170), (x - 1, 172)]
        k.polygon([(a * s, b * s) for a, b in box], fill=255)
        line(box + [box[0]], 2.6)
        # Weathered timber: the side away from the light nearly black, the grain
        # on the other broken by knots and by two iron bands.
        shade(x + 10, x + 18, lambda _: 62, lambda _: 169, 1.15)
        shade(x + 2, x + 10, lambda _: 78, lambda _: 158, 2.4)
        for y in (92, 138):
            d.ellipse([(x + 4) * s, y * s, (x + 9) * s, (y + 8) * s], fill=0, outline=255, width=s)
        for y in (80, 122):
            line([(x - 1, y), (x + 19, y - 1)], 4.2)
            line([(x + 1, y), (x + 8, y)], 1.0, fill=0)
        for foot, lean in (((x + 18, 148), 20), ((x, 148), -18)):
            line([foot, (foot[0] + lean, 174)], 4.4)
            line([foot, (foot[0] + lean, 174)], 1.4, fill=0)
        # A dead lantern hanging inside each post.
        hang = x + 27 if x < 90 else x - 9
        line([(hang, 72), (hang, 88)], 1.2)
        lamp = [(hang - 5, 90), (hang + 5, 90), (hang + 6, 106), (hang - 6, 106)]
        k.polygon([(a * s, b * s) for a, b in lamp], fill=255)
        line(lamp + [lamp[0]], 1.8)
        line([(hang - 6, 89), (hang, 84), (hang + 6, 89)], 1.8)
        shade(hang, hang + 5, lambda _: 91, lambda _: 107, 1.3)
    arc = lambda x, lift: lift - 26 * math.sin(math.pi * (x - 22) / 148)
    top = [(x, arc(x, 48)) for x in range(22, 171, 4)]
    low = [(x, arc(x, 74)) for x in range(170, 21, -4)]
    k.polygon([(a * s, b * s) for a, b in top + low], fill=255)
    line(top + low + [top[0]], 2.8)
    for lift in (56.5, 65):
        line([(x, arc(x, lift) + rng.uniform(-0.5, 0.5)) for x in range(22, 171, 5)], 1.1)
    shade(24, 168, lambda x: arc(x, 65), lambda x: arc(x, 76), 1.35)
    shade(26, 166, lambda x: arc(x, 49), lambda x: arc(x, 58), 3.0)
    # The mask that smiles.
    k.ellipse([76 * s, 10 * s, 116 * s, 64 * s], fill=255)
    d.ellipse([76 * s, 10 * s, 116 * s, 64 * s], fill=0, outline=255, width=3 * s)
    for x in (88, 104):
        d.chord([(x - 5) * s, 28 * s, (x + 5) * s, 38 * s], 180, 360, fill=255)
    d.chord([84 * s, 36 * s, 108 * s, 56 * s], 10, 170, fill=255)
    shade(107, 114, lambda _: 24, lambda _: 54, 1.2)
    for i, x in enumerate(range(54, 138, 14)):
        y = arc(x, 74)
        rag = [(x, y), (x + 9, y), (x + 4.5, y + 13 + 3 * (i % 2))]
        k.polygon([(a * s, b * s) for a, b in rag], fill=255)
        d.polygon([(a * s, b * s) for a, b in rag], fill=170 if i % 2 else 0, outline=255, width=s)
    for _ in range(46):
        x, y = rng.uniform(12, 178), rng.uniform(170, 184)
        line([(x, y), (x + rng.uniform(-2, 2), y - rng.uniform(3, 8))], 0.8)
    small = (190, 190)
    return im.resize(small, Image.LANCZOS), clear.resize(small, Image.LANCZOS)


def study(ink):
    """The places alone, in pencil: the same hand and the same drawing, before
    the ground round them and the weight of the ink."""
    k = 2
    mask = Image.new("L", (SIZE[0] * k, SIZE[1] * k), 0)
    d = ImageDraw.Draw(mask)

    def shape(points):
        d.polygon([(x * k, y * k) for x, y in points], fill=255)

    def oval(x, y, rx, ry):
        d.ellipse([(x - rx) * k, (y - ry) * k, (x + rx) * k, (y + ry) * k], fill=255)

    for points in STUDIES:
        shape(points) if len(points) > 1 else oval(*points[0])
    soft = np.asarray(mask.resize(SIZE, Image.LANCZOS).filter(ImageFilter.GaussianBlur(5)), float) / 255
    grain = 0.84 + 0.16 * noise(SIZE, 2, 77)
    return ink * soft * grain


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "assets" / "graphics" / "map"
    out.mkdir(parents=True, exist_ok=True)
    source = Image.open(SOURCE)
    ink = Image.fromarray((ink_of(source) * 255).astype("uint8")).crop(CROP).resize(SIZE, Image.LANCZOS)
    # The stains of the source's rim are not ink: the drawing fades there.
    w, h = SIZE
    y, x = np.mgrid[0:h, 0:w]
    rim = np.minimum.reduce([x, w - 1 - x, y, h - 1 - y]) + 14 * noise(SIZE, 40, 5)
    a = np.asarray(ink, float) * np.clip((rim - 4) / 40, 0, 1)
    # A blot of the old sheet in the upper right corner is not ink either.
    a *= np.clip((np.hypot((x - 985) / 1.2, y - 15) - 45) / 25, 0, 1)
    ink = Image.fromarray(a.astype("uint8"))
    door, clear = gate()
    at = (PLACES["gate"][0] - 95, PLACES["gate"][1] - 135)
    hole = Image.new("L", SIZE, 0)
    hole.paste(clear, at)
    hole = hole.filter(ImageFilter.MaxFilter(5))
    ink = ImageChops.multiply(ink, ImageChops.invert(hole))
    # The ruts of the road stay light between the posts, or the gate drowns.
    way = Image.new("L", SIZE, 0)
    ImageDraw.Draw(way).rectangle([at[0] + 30, at[1] + 60, at[0] + 162, at[1] + 176], fill=165)
    ink = ImageChops.multiply(ink, ImageChops.invert(way.filter(ImageFilter.GaussianBlur(10))))
    drawn = Image.new("L", SIZE, 0)
    drawn.paste(door, at)
    ink = ImageChops.lighter(ink, drawn)
    a = np.asarray(ink, float)

    # Whose each spot is: the nearest place, with a ragged edge.
    far = {}
    for i, (name, (px, py)) in enumerate(PLACES.items()):
        reach = {"camp": 1.35, "wheel": 1.15, "gate": 0.8}.get(name, 1.0)
        far[name] = np.hypot(x - px, (y - py) * 1.15) / reach + 26 * noise(SIZE, 48, 20 + i) + 8 * noise(SIZE, 12, 40 + i)
    edge = 26.0
    weight = {n: np.exp(-f / edge) for n, f in far.items()}
    total = sum(weight.values()) + 1e-12
    channels = [Image.fromarray((weight[n] / total * 255).astype("uint8")) for n in ("carousel", "wheel", "theater", "camp")]
    Image.merge("RGBA", channels).save(out / "places.png")

    sketch = study(a)

    for name, alpha in (("ink", a), ("sketch", sketch)):
        full = Image.new("LA", SIZE, (255, 0))
        full.putalpha(Image.fromarray(alpha.astype("uint8")))
        full.save(out / f"{name}.png")

    # The empty sheet: stains and fibres over one tone; the game tints it.
    v = 0.86 + 0.07 * noise(PAPER, 160, 1) + 0.05 * noise(PAPER, 50, 2) + 0.03 * noise(PAPER, 4, 3)
    ph, pw = v.shape
    yy, xx = np.mgrid[0:ph, 0:pw]
    rim = np.minimum.reduce([xx, pw - 1 - xx, yy, ph - 1 - yy]) + 26 * noise(PAPER, 60, 4)
    v -= 0.34 * np.clip(1 - rim / 95, 0, 1) ** 1.6
    for fx in (0.25, 0.5, 0.75):
        v -= 0.10 * np.exp(-((xx - pw * fx) / 2.2) ** 2) - 0.05 * np.exp(-((xx - pw * fx - 6) / 5) ** 2)
    v -= 0.10 * np.exp(-((yy - ph * 0.5) / 2.2) ** 2) - 0.05 * np.exp(-((yy - ph * 0.5 - 6) / 5) ** 2)
    ring = np.hypot(xx - 1120, yy - 130)
    v -= 0.13 * np.exp(-((ring - 62 - 3 * noise(PAPER, 40, 8)) / 4) ** 2) * (0.6 + 0.4 * noise(PAPER, 30, 9))
    edge = np.minimum.reduce([xx, pw - 1 - xx, yy, ph - 1 - yy]) - 7 - 6 * noise(PAPER, 22, 6) - 3 * noise(PAPER, 7, 7)
    tone = np.clip(v, 0, 1)[..., None] * np.array([214, 176, 138])
    rgba = np.dstack([tone, np.clip(edge / 1.5, 0, 1) * 255]).astype("uint8")
    Image.fromarray(rgba).save(out / "paper.png")


if __name__ == "__main__":
    main()
