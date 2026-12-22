# Command line of the art pipeline (card #41). Run from the repo root:
#
#   python tools/art_pipeline process <tipo> <original> <saida.png>
#   python tools/art_pipeline report  <tipo> <original> [<original> ...]
#   python tools/art_pipeline lut     [--out <pasta>]
#   python tools/art_pipeline portrait <original> <olhos_fechados> <saida>
#   python tools/art_pipeline prancha  [--godot <exe>] [--angulos 10,14,26] [--visitantes <id>,<id>]
#                                      [--saida build/prancha-fresta] [--so-pagina]
#   python tools/art_pipeline ground   <original> <saida.png>
#   python tools/art_pipeline ground-end <pintura.png> [--altura 7]
#   python tools/art_pipeline surface  <original> <saida.png> [--contraste 0.35]
#
# process: chroma key, mold of the kind (moldes.toml), reduction to the game size.
# report:  the same processing in memory, then one line per image with its
#          distance to the guide's palette, in the format of the arte/*/LEIAME.md
#          tables, so a new batch can be compared with the earlier ones.
# lut:     the palette strips the game's shader reads (lut.py, card #39), written
#          to assets/graphics/palette/ unless --out names another folder.
# portrait: a portrait at the door (card #44, portrait.py): writes <saida>.png,
#          <saida>_eyes_closed.png and <saida>_normal.png, and prints the box
#          where the eyes close and the middle of each eye, for the eye_rect
#          and eye_points of its PortraitDef.
# prancha: the gap board (card #71, prancha.py): runs the game in Godot, with a
#          window, and writes a page comparing the door's gap at several angles,
#          with the pixels each tell of the portrait changes. Godot comes from
#          --godot or the GODOT variable, as in tools/test.sh; --so-pagina only
#          rebuilds the page from the last capture.
# ground:  the stage's repeated earth (card #119, ground.py), from a square
#          picture seen from above.
# ground-end: prints the ground_color and the earth_height of a StopDef, from
#          its painting in assets/graphics/stop/.
# surface: the colourless texture of a material (card #123, surface.py) that the
#          cabin's Blender models wear over their tones.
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
import ground
import lut
import molds
import palette
import portrait
import prancha
import surface

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
MOLDS = os.path.join(HERE, "moldes.toml")
GUIDE = os.path.join(REPO, "docs", "guia-prompts-arte.md")


def stem(path):
    # Downloads come as "nome.jpg.jpeg": the name is everything before the first dot.
    return os.path.basename(path).split(".")[0]


def keyed(config, kind, path):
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
    return rgba


def process(config, kind, path):
    return config.apply(kind, keyed(config, kind, path), stem(path))


def write_portrait(config, base_path, closed_path, out):
    base, closed = portrait.variants(
        config, keyed(config, "portrait", base_path), keyed(config, "portrait", closed_path), stem(base_path)
    )
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    Image.fromarray(base, "RGBA").save(out + ".png")
    Image.fromarray(closed, "RGBA").save(out + "_eyes_closed.png")
    Image.fromarray(portrait.normal_map(base), "RGB").save(out + "_normal.png")
    print(f"{out}.png, {out}_eyes_closed.png, {out}_normal.png: {base.shape[1]}×{base.shape[0]}")
    rect = portrait.eye_rect(base, closed)
    if rect is None:
        print("olhos: nada muda entre as duas imagens", file=sys.stderr)
        return 1
    print("eye_rect = Rect2i(%d, %d, %d, %d)" % rect)
    points = portrait.eye_points(base, closed)
    if points is None:
        print("olhos: a caixa não tem dois lados; marque eye_points à mão", file=sys.stderr)
        return 1
    print("eye_points = PackedVector2Array(%s)" % ", ".join("%.1f, %.1f" % p for p in points))
    return 0


def board(args):
    # Godot runs with --path <repo>: a relative folder would be another one there.
    out = os.path.abspath(args.saida)
    capture_dir = os.path.join(out, prancha.CAPTURE_DIR)
    if not args.so_pagina:
        try:
            angles = prancha.parse_angles(args.angulos)
        except ValueError as err:
            print(err, file=sys.stderr)
            return 2
        if not args.godot:
            print("Diga onde está o Godot: --godot <exe> ou a variável GODOT, como no tools/test.sh", file=sys.stderr)
            return 2
        visitors = [v.strip() for v in args.visitantes.split(",") if v.strip()]
        print(f"capturando {len(angles)} ângulos no Godot (abre uma janela por uns 20 segundos)...")
        code, log = prancha.capture(args.godot, REPO, capture_dir, angles, visitors)
        if code != 0:
            print(log, file=sys.stderr)
            print(f"a captura em {capture_dir} saiu com {code}", file=sys.stderr)
            return 1
        prancha.stamp_origin(capture_dir, prancha.origin_label(REPO))
    page = prancha.build(capture_dir, out)
    print(page)
    return 0


def write_ground(source, output):
    with Image.open(source) as img:
        gray = ground.build(np.array(img.convert("RGB")))
    os.makedirs(os.path.dirname(os.path.abspath(output)), exist_ok=True)
    Image.fromarray(gray, "L").save(output)
    seam = ground.seam(gray)
    print(f"{output}: {gray.shape[1]}×{gray.shape[0]}, emenda {br(seam, 1)}")
    if seam > ground.SEAM_LIMIT:
        print(f"a emenda passa de {br(ground.SEAM_LIMIT, 1)}: a repetição vai aparecer no chão", file=sys.stderr)
        return 1
    return 0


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
    s = sub.add_parser("surface", help="textura de material (madeira, ferro, couro, latão) para os modelos da cabine")
    s.add_argument("source")
    s.add_argument("output")
    s.add_argument("--contraste", type=float, default=surface.CONTRAST, help="quanto a textura clareia e escurece o tom (padrão: %(default)s)")
    f = sub.add_parser("portrait", help="retrato da porta: base, olhos fechados, relevo e olhos")
    f.add_argument("source")
    f.add_argument("eyes_closed")
    f.add_argument("output", help="caminho sem extensão, como assets/graphics/portraits/hat_man")
    b = sub.add_parser("prancha", help="compara ângulos da fresta da porta, no jogo, numa página")
    b.add_argument("--godot", default=os.environ.get("GODOT", ""), help="executável do Godot (padrão: a variável GODOT)")
    b.add_argument("--angulos", default=prancha.DEFAULT_ANGLES, help="graus separados por vírgula; o ângulo do jogo entra sempre")
    b.add_argument("--visitantes", default="", help="ids separados por vírgula (padrão: todo visitante com retrato)")
    b.add_argument("--saida", default=os.path.join(REPO, prancha.DEFAULT_OUT))
    b.add_argument("--so-pagina", action="store_true", help="só refaz a página a partir da última captura")
    g = sub.add_parser("ground", help="chão do palco: terra vista de cima, em cinza, para repetir")
    g.add_argument("source")
    g.add_argument("output")
    e = sub.add_parser("ground-end", help="tom e altura da terra na ponta direita da pintura de uma parada")
    e.add_argument("source")
    e.add_argument("--altura", type=float, default=7.0, help="altura da pintura no jogo, em metros (height da camada)")
    args = parser.parse_args(argv)
    # The Windows console defaults to cp1252; the report has "×" and accents.
    sys.stdout.reconfigure(encoding="utf-8")
    sys.stderr.reconfigure(encoding="utf-8")

    if args.command == "prancha":
        return board(args)

    if args.command == "ground":
        return write_ground(args.source, args.output)

    if args.command == "ground-end":
        with Image.open(args.source) as img:
            tone, height = ground.end_of(np.array(img.convert("RGBA")), args.altura)
        print("ground_color = Color(%s, %s, %s, 1)" % tone)
        print(f"earth_height = {height}")
        return 0

    if args.command == "lut":
        for path in lut.write_lut(*lut.build_lut(*palette.load_palette(GUIDE)), args.out):
            print(path)
        return 0

    if args.command == "surface":
        out = surface.multiplier(np.asarray(Image.open(args.source).convert("RGB")), args.contraste)
        os.makedirs(os.path.dirname(os.path.abspath(args.output)), exist_ok=True)
        Image.fromarray(out).convert("RGB").save(args.output)
        print(f"{args.output}: {out.shape[1]}×{out.shape[0]}")
        return 0

    config = molds.load_molds(MOLDS)
    if args.command == "portrait":
        return write_portrait(config, args.source, args.eyes_closed, args.output)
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
