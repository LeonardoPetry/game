# Palette of the game, read from the table "Paleta medida nas pranchas" of
# docs/guia-prompts-arte.md, and the measure of an image against it.
#
# Why read the guide instead of copying the tones here: the guide is the single
# source of truth for the style (CLAUDE.md), and a second copy would drift. The
# LUT script (card #39) can read the same table.
#
# Left out on purpose: no conversion of the image to the palette. Dithering and
# the palette are applied once, by the game's shader (docs/stack-tecnica.md,
# decided in card #31); the pipeline only reports how far an image is.
import re
from dataclasses import dataclass

import numpy as np

SECTION = "## Paleta medida nas pranchas"
RED_ROW = "vermelho"
# The shadow reds (card #40) have their own row: they join the shader's accent
# strip, but the measure of red counts only the lit accent, so the reports stay
# comparable with the batches measured before them.
SHADOW_WORD = "sombra"
HEX = re.compile(r"#([0-9A-Fa-f]{6})\b")

# A pixel farther than this from every tone counts as off-palette. Same threshold
# the batch reports in arte/*/LEIAME.md use, so the numbers stay comparable.
FAR = 32.0


def parse_palette(markdown):
    """Tones of the palette table, in order, the indexes of the lit red accent and
    the indexes of the shadow reds."""
    start = markdown.find(SECTION)
    if start < 0:
        raise ValueError(f"a seção '{SECTION}' não está no guia")
    tones, red, shadow = [], set(), set()
    for line in markdown[start + len(SECTION):].splitlines():
        if line.startswith("## "):
            break
        if not line.startswith("|"):
            continue
        cells = line.split("|")
        for match in HEX.finditer(cells[2] if len(cells) > 2 else ""):
            h = match.group(1)
            name = cells[1].lower()
            if RED_ROW in name:
                (shadow if SHADOW_WORD in name else red).add(len(tones))
            tones.append(tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)))
    if not tones:
        raise ValueError("a tabela da paleta não tem nenhum tom")
    return tones, red, shadow


def load_palette(guide_path):
    with open(guide_path, encoding="utf-8") as fh:
        return parse_palette(fh.read())


@dataclass
class Measure:
    pixels: int
    mean_distance: float
    far_fraction: float
    red_fraction: float
    figure_fraction: float


def measure(rgba, tones, red):
    """Measure the opaque pixels of an RGBA image against the palette."""
    opaque = rgba[..., 3] == 255
    px = rgba[opaque][:, :3].astype(np.float64)
    if len(px) == 0:
        raise ValueError("a imagem não tem nenhum pixel opaco para medir")
    pal = np.array(tones, dtype=np.float64)
    dist = np.sqrt(((px[:, None, :] - pal[None, :, :]) ** 2).sum(axis=2))
    nearest = dist.argmin(axis=1)
    best = dist[np.arange(len(px)), nearest]
    return Measure(
        pixels=len(px),
        mean_distance=float(best.mean()),
        far_fraction=float((best > FAR).mean()),
        red_fraction=float(np.isin(nearest, list(red)).mean()),
        figure_fraction=float(opaque.mean()),
    )
