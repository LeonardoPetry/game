# The gap board (card #71): a page that shows the visitor through the door's gap
# at several angles, in the real game with the final shader, and how many screen
# pixels each tell of the portrait changes at each angle. It exists because the
# art keeps changing (portraits, cabin, lantern) and "what does the player see
# through the gap?" has to be answered again each time, with pictures and
# numbers instead of guesses.
#
# Two steps. prancha_fresta.gd runs the game in Godot (with a window: without one
# Godot does not render) and writes 480×270 screenshots plus medidas.json into
# <saida>/captura/, emptied first so no file of an older capture stays; the
# checkout it ran on is stamped into medidas.json, so a page rebuilt later
# (--so-pagina) still names it. build() then crops them to what the gap changes, makes the
# breathing GIFs and writes <saida>/index.html from prancha.html, a page that
# opens straight from the disk.
#
# Left out on purpose: running in the gate (it needs a window and takes about a
# minute) and checking the output into git: it goes to build/, which git ignores,
# and anyone can rebuild it from their own checkout.
import json
import os
import shutil
import subprocess

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
CAPTURE_SCRIPT = os.path.join(HERE, "prancha_fresta.gd")
TEMPLATE = os.path.join(HERE, "prancha.html")
CAPTURE_DIR = "captura"
MANIFEST = "medidas.json"
DEFAULT_OUT = os.path.join("build", "prancha-fresta")
DEFAULT_ANGLES = "10,14,18,22,26,30,35,40,50"
# A capture of two visitors at ten angles takes about 20 s on the Matheus PC;
# five minutes means something is stuck (the script also quits by itself then).
CAPTURE_TIMEOUT_S = 300

# What each picture shows, by the suffix the capture gives its file. "anim" is the
# GIF built here; the others are single frames.
STATES = [
    ("base", "Parado"),
    ("anim", "Respirando e piscando"),
    ("brilho", "Lanterna e brilho do olho"),
    ("relampago", "Relâmpago, com sombra"),
    ("relampago_sem_sombra", "Relâmpago, sem sombra (sinal)"),
]
# The numbers medidas.json carries for each angle: screen pixels that differ
# between two frames that only differ in that one thing.
METRICS = [
    ("figura_px", "Corpo visível", "o quanto do visitante a fresta mostra"),
    ("respiracao_px", "Respiração", "pixels que se mexem do fundo ao alto da respiração"),
    ("piscar_px", "Piscar", "pixels que mudam com os olhos fechados"),
    ("brilho_px", "Brilho do olho", "pixels que mudam com o brilho sob a lanterna"),
    ("sombra_px", "Sombra do relâmpago", "pixels que diferem entre com e sem sombra"),
]
# The breathing GIF: one breath (portrait.gd, BREATH_PERIOD 4.2 s) in
# ANIM_FRAMES frames, the eyes shut in BLINK_FRAMES. The blink is held longer
# than the game's 0.12 s, or a 16-frame GIF would skip it.
ANIM_FRAMES = 16
BLINK_FRAMES = (6, 7)
BLINK_MS = 60
BREATH_MS = 4200
# Pixels of screen kept around what the gap changes, so the door frame shows.
CROP_MARGIN = 12
DATA_MARK = "/*DADOS*/"
DATA_END = "/*FIM*/"


def parse_angles(text):
    """'26,10,14' → [10, 14, 26]. An angle is a gap that opens: 1 to 89 degrees."""
    angles = set()
    for part in text.split(","):
        part = part.strip()
        if not part.isdigit():
            raise ValueError(f"ângulo inválido: {part!r} (use números inteiros, como 10,14,26)")
        angle = int(part)
        if not 1 <= angle <= 89:
            raise ValueError(f"ângulo {angle} fora de 1 a 89 graus")
        angles.add(angle)
    return sorted(angles)


def changed_box(reference, images, margin):
    """The box (x0, y0, x1, y1), end exclusive, around every pixel where any of
    `images` differs from `reference`, grown by `margin` and kept on screen; None
    when nothing differs."""
    changed = np.zeros(reference.shape[:2], dtype=bool)
    for image in images:
        changed |= np.any(image != reference, axis=-1)
    ys, xs = np.nonzero(changed)
    if len(xs) == 0:
        return None
    height, width = changed.shape
    return (
        max(int(xs.min()) - margin, 0),
        max(int(ys.min()) - margin, 0),
        min(int(xs.max()) + 1 + margin, width),
        min(int(ys.max()) + 1 + margin, height),
    )


def anim_durations():
    """Milliseconds of each GIF frame: quick on the blink, the rest of the breath
    spread evenly."""
    rest = round((BREATH_MS - BLINK_MS * len(BLINK_FRAMES)) / (ANIM_FRAMES - len(BLINK_FRAMES)))
    return [BLINK_MS if i in BLINK_FRAMES else rest for i in range(ANIM_FRAMES)]


def render_page(template, data):
    """The template with `data` as JSON between DATA_MARK and DATA_END. Every "<"
    is escaped, so a name in the data can never close the page's script."""
    start = template.find(DATA_MARK)
    end = template.find(DATA_END, start + 1)
    if start < 0 or end < 0:
        raise ValueError(f"o modelo da página não tem {DATA_MARK}...{DATA_END}")
    payload = json.dumps(data, ensure_ascii=False).replace("<", "\\u003c")
    return template[: start + len(DATA_MARK)] + payload + template[end:]


def _load(path):
    with Image.open(path) as img:
        return np.array(img.convert("RGB"))


def _tag(key, angle):
    return f"{key}_{angle:02d}"


def build(capture_dir, out_dir, template=TEMPLATE):
    """Writes out_dir/index.html and out_dir/img/ from a capture; returns the
    page's path. The crop is one box for every picture, around everything the
    gap changes against the shut door (angle 0) at any angle."""
    with open(os.path.join(capture_dir, MANIFEST), encoding="utf-8") as f:
        manifest = json.load(f)
    angles = [a for a in manifest["angulos"] if a > 0]
    keys = [v["chave"] for v in manifest["visitantes"]]
    box = None
    for key in keys:
        shut = os.path.join(capture_dir, f"{_tag(key, 0)}_base.png")
        if not os.path.isfile(shut):
            raise FileNotFoundError(f"falta a porta fechada, que é a referência do recorte: {shut}")
        reference = _load(shut)
        # Only the still frames: the raised lantern and the lightning light the
        # whole cabin, and the crop would grow to the whole screen.
        images = [_load(os.path.join(capture_dir, f"{_tag(key, a)}_base.png")) for a in angles]
        found = changed_box(reference, images, CROP_MARGIN)
        if found is not None:
            box = found if box is None else (min(box[0], found[0]), min(box[1], found[1]), max(box[2], found[2]), max(box[3], found[3]))
    if box is None:
        height, width = reference.shape[:2]
        box = (0, 0, width, height)

    img_dir = os.path.join(out_dir, "img")
    if os.path.isdir(img_dir):
        shutil.rmtree(img_dir)
    os.makedirs(img_dir)
    durations = anim_durations()
    for key in keys:
        for angle in angles:
            tag = _tag(key, angle)
            for state, _label in STATES:
                if state == "anim":
                    continue
                with Image.open(os.path.join(capture_dir, f"{tag}_{state}.png")) as img:
                    img.convert("RGB").crop(box).save(os.path.join(img_dir, f"{tag}_{state}.png"), optimize=True)
            shutil.copyfile(os.path.join(capture_dir, f"{tag}_tela.png"), os.path.join(img_dir, f"{tag}_tela.png"))
            frames = []
            for i in range(ANIM_FRAMES):
                with Image.open(os.path.join(capture_dir, f"{tag}_anim_{i:02d}.png")) as img:
                    frames.append(img.convert("RGB").crop(box).quantize(colors=255, method=Image.Quantize.MEDIANCUT))
            frames[0].save(os.path.join(img_dir, f"{tag}_anim.gif"), save_all=True, append_images=frames[1:], duration=durations, loop=0)

    data = {
        "origem": manifest.get("origem", "origem desconhecida"),
        "escala": manifest.get("escala"),
        "angulo_atual": manifest["angulo_atual"],
        "angulos": angles,
        "recorte": list(box),
        "estados": [list(s) for s in STATES],
        "medidas": [list(m) for m in METRICS],
        "visitantes": manifest["visitantes"],
    }
    with open(template, encoding="utf-8") as f:
        html = render_page(f.read(), data)
    page = os.path.join(out_dir, "index.html")
    with open(page, "w", encoding="utf-8") as f:
        f.write(html)
    return page


def capture(godot, repo, capture_dir, angles, visitors):
    """Runs prancha_fresta.gd in Godot, with a window, into an emptied
    capture_dir; returns Godot's exit code and what it printed. The script lives
    in tools/, which Godot ignores (.gdignore), so it goes by its full path, and
    so does the folder: Godot runs from the project, not from here."""
    capture_dir = os.path.abspath(capture_dir)
    if os.path.isdir(capture_dir):
        shutil.rmtree(capture_dir)
    os.makedirs(capture_dir)
    args = [godot, "--path", repo, "-s", CAPTURE_SCRIPT, "--", capture_dir, ",".join(str(a) for a in angles)]
    if visitors:
        args.append(",".join(visitors))
    try:
        done = subprocess.run(args, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=CAPTURE_TIMEOUT_S)
    except subprocess.TimeoutExpired as err:
        said = "".join(part.decode("utf-8", "replace") if isinstance(part, bytes) else part for part in (err.output, err.stderr) if part)
        return 1, f"{said}\na captura passou de {CAPTURE_TIMEOUT_S} s e foi interrompida"
    except OSError as err:
        return 1, f"o Godot não abriu ({godot}): {err}"
    return done.returncode, done.stdout + done.stderr


def stamp_origin(capture_dir, label):
    """Writes into the capture's medidas.json the checkout it ran on."""
    path = os.path.join(capture_dir, MANIFEST)
    with open(path, encoding="utf-8") as f:
        manifest = json.load(f)
    manifest["origem"] = label
    with open(path, "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=2)


def origin_label(repo):
    """'<branch> <commit>' of the checkout the capture ran on, with '+ mudanças'
    when it has uncommitted changes: the page says what it shows."""
    def git(*args):
        done = subprocess.run(["git", "-C", repo, *args], capture_output=True, text=True, encoding="utf-8", timeout=30)
        return done.stdout.strip() if done.returncode == 0 else ""
    label = f"{git('rev-parse', '--abbrev-ref', 'HEAD')} {git('rev-parse', '--short', 'HEAD')}".strip() or "fora do git"
    return label + (" + mudanças" if git("status", "--porcelain") else "")
