# Command line of the art pipeline (card #41). Run from the repo root:
#
#   python tools/art_pipeline process <tipo> <original> <saida.png>
#   python tools/art_pipeline report  <tipo> <original> [<original> ...]
#   python tools/art_pipeline lut     [--out <pasta>]
#
# process: chroma key, mold of the kind (moldes.toml), reduction to the game size.
# report:  the same processing in memory, then one line per image with its
#          distance to the guide's palette, in the format of the arte/*/LEIAME.md
#          tables, so a new batch can be compared with the earlier ones.
# lut:     the palette strips the game's shader reads (lut.py, card #39), written
#          to assets/graphics/palette/ unless --out names another folder.
#
# Left out on purpose: writing into assets/graphics/ by itself. Which original
# becomes a game asset is a decision of the two (arte/registro.csv, "situacao"),
# so the output path of process is always given by whoever runs it. lut is the
# exception: its strips come from the guide, not from an original anyone chooses.
import argparse
import os
import sys

import numpy as np
from PIL import Image

import chroma
import lut
import molds
import palette

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
MOLDS = os.path.join(HERE, "moldes.toml")
GUIDE = os.path.join(REPO, "docs", "guia-prompts-arte.md")


def stem(path):
    # Downloads come as "nome.jpg.jpeg": the name is everything before the first dot.
    return os.path.basename(path).split(".")[0]


def process(config, kind, path):
    mold = config.mold(kind)
    with Image.open(path) as img:
        has_alpha = img.mode in ("RGBA", "LA") or "transparency" in img.info
        src = np.array(img.convert("RGBA"))
    rgb = src[..., :3]
    if mold.get("key", True):
        rgba = chroma.key_green(rgb, erode_px=mold.get("erode_px", 1))
    else:
        rgba = chroma.no_key(rgb)
    if has_alpha:
        # An original exported with a transparent background keeps it: dropping
        # the alpha would turn the background into an opaque black frame.
        rgba[..., 3] = np.minimum(rgba[..., 3], np.where(src[..., 3] >= 128, 255, 0))
        rgba[rgba[..., 3] == 0, :3] = 0
    return config.apply(kind, rgba, stem(path))


def br(value, digits):
    return f"{value:.{digits}f}".replace(".", ",")


def main(argv):
    parser = argparse.ArgumentParser(prog="art_pipeline", description="Pipeline de arte do jogo")
    sub = parser.add_subparsers(dest="command", required=True)
    p = sub.add_parser("process", help="recorta, encaixa no molde e reduz uma imagem")
    p.add_argument("kind")
    p.add_argument("source")
    p.add_argument("output")
    r = sub.add_parser("report", help="mede imagens contra a paleta do guia")
    r.add_argument("kind")
    r.add_argument("sources", nargs="+")
    t = sub.add_parser("lut", help="gera as texturas da paleta a partir do guia")
    t.add_argument("--out", default=lut.OUT_DIR)
    args = parser.parse_args(argv)
    # The Windows console defaults to cp1252; the report has "×" and accents.
    sys.stdout.reconfigure(encoding="utf-8")
    sys.stderr.reconfigure(encoding="utf-8")

    if args.command == "lut":
        for path in lut.write_lut(*lut.build_lut(*palette.load_palette(GUIDE)), args.out):
            print(path)
        return 0

    config = molds.load_molds(MOLDS)
    try:
        config.mold(args.kind)
    except KeyError as err:
        print(err.args[0], file=sys.stderr)
        return 2

    if args.command == "process":
        out = process(config, args.kind, args.source)
        os.makedirs(os.path.dirname(os.path.abspath(args.output)), exist_ok=True)
        Image.fromarray(out, "RGBA").save(args.output)
        print(f"{args.output}: {out.shape[1]}×{out.shape[0]}")
        return 0

    tones, red, _shadow = palette.load_palette(GUIDE)
    width = max(len(os.path.basename(s)) for s in args.sources)
    for source in args.sources:
        m = palette.measure(process(config, args.kind, source), tones, red)
        print(
            f"{os.path.basename(source):{width}}  dist {br(m.mean_distance, 1)}"
            f"  longe {br(100 * m.far_fraction, 1)}%  vermelho {br(100 * m.red_fraction, 2)}%"
            f"  figura {br(100 * m.figure_fraction, 0)}%"
        )
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
