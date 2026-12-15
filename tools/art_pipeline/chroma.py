# Chroma key of the flat green background (#00FF00) the guide asks for in every
# asset that is cut out (docs/guia-prompts-arte.md, rule 3).
#
# Why a ratio test and not "distance to #00FF00": the generators soften the edge,
# so the rim between figure and background is a darker, muddier green. The game's
# palette has no green at all (every tone has red > green > blue), so anything
# clearly greener than its red and blue is background or spill.
# The thresholds were calibrated on the #36 batch: with them the measure of the
# Feira layers and items matches the published numbers within 0.4.
#
# Left out on purpose: rembg / AI segmentation (plan B in docs/stack-tecnica.md).
import numpy as np
from PIL import Image, ImageFilter

MIN_GREEN = 90  # darker than this is shadow, not background
RATIO = 1.15  # how much greener than red and blue a background pixel is


def key_green(rgb, erode_px=1):
    """RGBA from an RGB image: the green background turns transparent, the green
    cast on the figure's edge is removed, and the rim is peeled by erode_px."""
    rgb = rgb.astype(np.int32)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    background = (g > MIN_GREEN) & (g > r * RATIO) & (g > b * RATIO)
    alpha = np.where(background, 0, 255).astype(np.uint8)
    if erode_px > 0:
        size = 2 * erode_px + 1
        alpha = np.asarray(Image.fromarray(alpha).filter(ImageFilter.MinFilter(size)))
    # Despill: no tone of the palette has green above both red and blue.
    g = np.minimum(g, np.maximum(r, b))
    out = np.stack([r, g, b, alpha.astype(np.int32)], axis=-1).astype(np.uint8)
    out[out[..., 3] == 0, :3] = 0
    return out


def no_key(rgb):
    """RGBA from an RGB image that has no green background (sky, map)."""
    alpha = np.full(rgb.shape[:2] + (1,), 255, dtype=np.uint8)
    return np.concatenate([rgb.astype(np.uint8), alpha], axis=-1)
