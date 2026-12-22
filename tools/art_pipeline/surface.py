# The surface of a material (card #123): a picture of plain wood, iron,
# leather or brass becomes a small greyscale multiplier the cabin's Blender models wear
# over their palette tones (tools/blender/common.py). Each plank keeps its own
# tone, and the texture only makes it lighter or darker along the grain.
#
# Colourless because the tone is the model's: a coloured texture would push
# every tone off the guide's palette, and the final shader picks the tone by the
# light anyway (docs/arquitetura.md, section 9). Iron loses its orange rust to it.
#
# The mean is always MEAN, in linear light: the models divide their tones by it,
# so a textured plank is as light, on average, as the flat one was.
#
# Plain numpy: Blender's own Python imports this (the measures and to_linear), and it
# ships numpy but not Pillow.
#
# Left out on purpose: dithering and the palette's steps. The final shader does
# both once, on the screen.
import numpy as np

# Pixels a side, and metres one repetition covers: the density of the cabin's
# floor and ceiling (the mold "texture" repeated every 2 m).
SIDE = 128
METRES = 2.0
MEAN = 0.4
# Spread over the mean. The picture's own differs between materials.
CONTRAST = 0.35
# Share of the picture crossfaded at an edge, so the repetition meets.
BLEND = 0.125
# What is wider than this, in pixels of the result, is the picture's lighting
# or a stain that would show as repeating, and is levelled.
LEVEL_SIGMA = 14.0


def to_linear(srgb):
    return np.where(srgb <= 0.04045, srgb / 12.92, ((srgb + 0.055) / 1.055) ** 2.4)


def to_srgb(linear):
    return np.where(linear <= 0.0031308, linear * 12.92, 1.055 * np.maximum(linear, 0) ** (1 / 2.4) - 0.055)


def _meet(a, axis):
    """Crossfades the end of the picture into what comes before its start, and
    cuts that start: the last row is then followed by the first."""
    a = np.moveaxis(a, axis, 0)
    n = int(a.shape[0] * BLEND)
    t = ((np.arange(n) + 0.5) / n)[:, None]
    out = a[n:].copy()
    out[-n:] = a[-n:] * (1 - t) + a[:n] * t
    return np.moveaxis(out, 0, axis)


def _low_pass(a, sigma):
    """A blur that wraps round the edges, as the repetition does."""
    fy, fx = np.fft.fftfreq(a.shape[0])[:, None], np.fft.fftfreq(a.shape[1])[None]
    return np.fft.ifft2(np.fft.fft2(a) * np.exp(-2 * (np.pi * sigma) ** 2 * (fy**2 + fx**2))).real


def _resample(a, side):
    """Shrinks by area: a pixel of the result is the mean of what it covers,
    also when its side does not divide the picture's (after _meet)."""
    for axis in (0, 1):
        n = a.shape[axis]
        edges = np.linspace(0, n, side + 1)
        total = np.concatenate([np.zeros_like(a.take([0], axis)), a.cumsum(axis)], axis)
        low = np.floor(edges).astype(int)
        part = np.expand_dims(edges - low, 1 - axis)
        at = total.take(low, axis) * (1 - part) + total.take(np.minimum(low + 1, n), axis) * part
        a = np.diff(at, axis=axis) * side / n
    return a


def multiplier(rgb, contrast=CONTRAST):
    """The material's multiplier, SIDE × SIDE, as uint8 sRGB grey."""
    light = to_linear(np.asarray(rgb, dtype=np.float64)[..., :3] / 255) @ (0.2126, 0.7152, 0.0722)
    small = _resample(_meet(_meet(light, 0), 1), SIDE)
    level = small / np.maximum(_low_pass(small, LEVEL_SIGMA), 1e-6) - 1
    if not 0 < contrast <= 0.5:
        raise ValueError("o contraste vai de 0 a 0,5: acima disso o corte dos extremos muda a média")
    level -= level.mean()
    spread = level.std()
    if spread > 1e-4:
        level *= contrast / spread
    out = MEAN * (1 + level)
    # Cutting the few extremes moves the mean a little: put it back.
    for _ in range(4):
        out = np.clip(out, 0.02, 1.0)
        out *= MEAN / out.mean()
    return np.rint(to_srgb(np.clip(out, 0, 1)) * 255).astype(np.uint8)
