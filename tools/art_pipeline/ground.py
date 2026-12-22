# The ground of the stage (card #119): a square, tileable picture of earth seen
# from above becomes the grey texture that game/stage/stage_ground.gdshader
# repeats under the road and between the panels.
#
# Grey, and evened out to one mean: the shader gives the colour, the region's
# tone away from a stop and the stop's own earth beside its painting, so the
# texture only says where the earth is lighter or darker than its mean.
#
# Left out on purpose: making a picture tile. The generator already delivers
# textures that do (arte/cabine/LEIAME.md); seam() measures it, and the command
# warns when one does not.
import numpy as np
from PIL import Image

# The side of the texture in pixels. It covers 8 m (repeat_size in the shader),
# about 3 cm a pixel, close to the stops' paintings.
SIDE = 256
# The mean of the texture in linear light (EARTH_MEAN in game/stage/stage.gd).
MEAN = 0.2
# How much the light and the dark are pushed apart around the mean: the night
# leaves the ground two or three tones of the palette, and at the picture's own
# contrast (1) the ruts, the roots and the bones melted into one of them.
CONTRAST = 1.8
# How much lighter than the mean a pixel may be: past it, a bone would shine
# more than the paper tones at night.
BRIGHTEST = 4.0
# seam() above this shows as a line on the ground: the cabin's textures, which
# show none, are between 1 and 3.
SEAM_LIMIT = 3.0


def to_linear(srgb):
    return np.where(srgb <= 0.04045, srgb / 12.92, ((srgb + 0.055) / 1.055) ** 2.4)


def to_srgb(linear):
    return np.where(linear <= 0.0031308, linear * 12.92, 1.055 * linear ** (1 / 2.4) - 0.055)


def build(rgb):
    """The ground texture, uint8 SIDE×SIDE, of a square uint8 RGB picture."""
    if rgb.shape[0] != rgb.shape[1]:
        raise ValueError(f"o chão precisa ser quadrado, e a imagem tem {rgb.shape[1]}×{rgb.shape[0]}")
    light = to_linear(rgb[..., :3] / 255.0) @ np.array([0.2126, 0.7152, 0.0722])
    # Reduced in linear light, as a surface seen from farther away.
    small = np.array(Image.fromarray(light.astype(np.float32), "F").resize((SIDE, SIDE), Image.BOX), dtype=float)
    if small.mean() <= 0.0:
        raise ValueError("a imagem do chão é toda preta")
    small = (small / small.mean()) ** CONTRAST
    # Cutting the lightest pixels lowers the mean, so it is set again a few times.
    for _ in range(20):
        small = np.minimum(small / small.mean(), BRIGHTEST)
    return np.round(to_srgb(small * MEAN) * 255).astype(np.uint8)


def seam(gray):
    """How much the edges differ from their opposites, over how much neighbours do."""
    g = gray.astype(float)
    across = np.abs(g[:, 0] - g[:, -1]).mean() / max(np.abs(np.diff(g, axis=1)).mean(), 1e-6)
    down = np.abs(g[0] - g[-1]).mean() / max(np.abs(np.diff(g, axis=0)).mean(), 1e-6)
    return max(across, down)


# The end of a stop's painting the window looks at: its share of the width, and
# the rows of the 270 px of the foot that hold only earth in every painting.
END_SHARE = 0.2
FOOT_SHARE = 48 / 270
# The last columns, where only earth stands in every painting.
EDGE_SHARE = 0.03


def end_of(rgba, height):
    """Tone (sRGB, 0 to 1) and height in metres of the painted earth at the right
    end of a stop's painting `height` metres tall: ground_color and earth_height."""
    rows, cols = rgba.shape[:2]
    foot = rgba[int(rows * (1 - FOOT_SHARE)) :, int(cols * (1 - END_SHARE)) :]
    solid = foot[..., 3] >= 128
    if not solid.any():
        raise ValueError("a pintura não tem terra na ponta direita")
    tone = to_srgb(to_linear(foot[solid][:, :3] / 255.0).mean(axis=0))
    edge = rgba[:, int(cols * (1 - EDGE_SHARE)) :, 3] >= 128
    tops = np.where(edge.any(axis=0), rows - edge.argmax(axis=0), 0)
    return tuple(round(float(c), 3) for c in tone), round(float(np.median(tops)) / rows * height, 2)
