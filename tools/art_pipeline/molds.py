# Molds: the frame and final size of each kind of asset, read from moldes.toml.
#
# Why a mold per kind: the generators deliver each image at a different size and
# framing, but in the game every portrait sits in the same door gap and every
# layer in the same 480×270 world (docs/arquitetura.md, "Imagem em camadas").
# The mold is where that is made uniform, after the chroma key.
#
# Left out on purpose:
# - no palette or dithering: the shader does it once (decided in card #31);
# - alpha is binary (0 or 255) because the game scales with Nearest: a half
#   transparent rim would show as a light halo around every figure.
import tomllib
from dataclasses import dataclass, field

import numpy as np
from PIL import Image

FITS = ("height", "box")


@dataclass
class Molds:
    kinds: dict
    waist_overrides: dict = field(default_factory=dict)
    height_overrides: dict = field(default_factory=dict)

    def mold(self, kind):
        if kind not in self.kinds:
            raise KeyError(f"tipo de asset desconhecido: '{kind}' (tipos: {', '.join(sorted(self.kinds))})")
        return self.kinds[kind]

    def frame(self, kind, rgba, stem):
        """The (top, bottom, left, right) the waist cut keeps of this image, or
        None for a kind without a waist. A variant of a portrait is cut with the
        frame of its base, so both come out pixel for pixel aligned."""
        mold = self.mold(kind)
        if "waist" not in mold:
            return None
        # Trim first: the generator leaves a different green margin above and
        # beside each figure, and the waist is a fraction of the figure itself.
        top, bottom, left, right = _bounds(rgba)
        waist = self.waist_overrides.get(stem, mold["waist"])
        return top, top + max(1, round((bottom - top) * waist)), left, right

    def apply(self, kind, rgba, stem, frame=None):
        """Frame and scale an RGBA image (already keyed) with the mold of its kind.
        stem names the image, for the per-image waist and box overrides; frame, when
        given, replaces the image's own (see frame())."""
        mold = self.mold(kind)
        img = rgba
        if "waist" in mold:
            top, bottom, left, right = frame or self.frame(kind, rgba, stem)
            img = img[top:bottom, left:right]
        if mold["fit"] == "height":
            # Off unless asked: the scenery keeps the sky above its roofs.
            if mold.get("trim", False):
                img = _trim(img)
            # Only for a kind cut at the waist: the two go together, to show more
            # of one figure without making it smaller than the others.
            h = self.height_overrides.get(stem, mold["height"]) if "waist" in mold else mold["height"]
            w = max(1, round(img.shape[1] * h / img.shape[0]))
            return _resize(img, w, h)
        if mold.get("trim", True):
            img = _trim(img)
        # Of the kind, not of the image alone: the same original can be a find in
        # a painting and a loose item.
        side = mold.get("box_overrides", {}).get(stem)
        bw, bh = (side, side) if side else (mold["width"], mold["height"])
        scale = min(bw / img.shape[1], bh / img.shape[0])
        w, h = max(1, round(img.shape[1] * scale)), max(1, round(img.shape[0] * scale))
        canvas = np.zeros((bh, bw, 4), dtype=np.uint8)
        top, left = (bh - h) // 2, (bw - w) // 2
        canvas[top:top + h, left:left + w] = _resize(img, w, h)
        return canvas


def load_molds(path):
    with open(path, "rb") as fh:
        data = tomllib.load(fh)
    kinds = data.get("kinds", {})
    for name, mold in kinds.items():
        if mold.get("fit") not in FITS:
            raise ValueError(f"molde '{name}': fit precisa ser um de {FITS}, veio {mold.get('fit')!r}")
        needed = ("height",) if mold["fit"] == "height" else ("width", "height")
        for key in needed:
            if key not in mold:
                raise ValueError(f"molde '{name}': falta '{key}'")
    return Molds(kinds=kinds, waist_overrides=data.get("waist_overrides", {}), height_overrides=data.get("height_overrides", {}))


def _bounds(img):
    rows = np.where(img[..., 3].max(axis=1) > 0)[0]
    cols = np.where(img[..., 3].max(axis=0) > 0)[0]
    if len(rows) == 0:
        raise ValueError("a imagem ficou vazia depois do recorte do verde")
    return rows.min(), rows.max() + 1, cols.min(), cols.max() + 1


def _trim(img):
    top, bottom, left, right = _bounds(img)
    return img[top:bottom, left:right]


def _resize(img, w, h):
    # Premultiplied ("RGBa") so the transparent background, whatever its color,
    # does not bleed into the figure's edge while shrinking. BOX (area average)
    # and not LANCZOS: Lanczos rings at the cut-out edge and leaves a rim of
    # tones that are in neither the figure nor the palette.
    small = Image.fromarray(img, "RGBA").convert("RGBa").resize((w, h), Image.BOX)
    out = np.array(small.convert("RGBA"))
    out[..., 3] = np.where(out[..., 3] >= 128, 255, 0)
    out[out[..., 3] == 0, :3] = 0
    return out
