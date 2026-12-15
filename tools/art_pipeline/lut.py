# Palette textures (LUT) the game's final shader reads (card #39), built from the
# table "Paleta medida nas pranchas" of docs/guia-prompts-arte.md.
#
# Two strips, one pixel high, each running from the darkest tone to the lightest:
#   palette.png         the base tones, which every pixel of the world can take;
#   palette_accent.png  the red accent, which the shader lets through only on the
#                       layer marked as accent (docs/arquitetura.md, section 9).
# Keeping red in its own strip means no pixel turns red just because red was its
# nearest tone. Dark to light lets the shader dither between neighbours.
#
# Why the strips are files in the repo and not built at run time: the shader
# samples a texture, and the game must not read the docs folder (it is out of the
# import). test_lut.py fails when the guide changes and the strips were not rebuilt.
#
# Left out on purpose: a 3D colour cube. docs/stack-tecnica.md asks for "uma
# textura pequena com os tons", and how the shader picks a tone belongs to #40.
import os

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT_DIR = os.path.join(REPO, "assets", "graphics", "palette")
BASE_NAME = "palette.png"
ACCENT_NAME = "palette_accent.png"
BASE_PATH = os.path.join(OUT_DIR, BASE_NAME)
ACCENT_PATH = os.path.join(OUT_DIR, ACCENT_NAME)


def luma(rgb):
    r, g, b = rgb
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def build_lut(tones, red, shadow=frozenset()):
    """Base and accent tones, each sorted from dark to light. The accent strip
    holds the lit reds and the shadow reds."""
    reds = set(red) | set(shadow)
    base = [t for i, t in enumerate(tones) if i not in reds]
    accent = [t for i, t in enumerate(tones) if i in reds]
    if not base:
        raise ValueError("a paleta não tem nenhum tom fora do vermelho")
    if not accent:
        raise ValueError("a paleta não tem o vermelho de destaque")
    return sorted(base, key=luma), sorted(accent, key=luma)


def write_lut(base, accent, out_dir):
    os.makedirs(out_dir, exist_ok=True)
    paths = []
    for name, tones in ((BASE_NAME, base), (ACCENT_NAME, accent)):
        path = os.path.join(out_dir, name)
        Image.fromarray(np.array([tones], dtype=np.uint8), "RGB").save(path)
        paths.append(path)
    return paths
