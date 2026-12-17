# The images a portrait at the door needs (card #44): the base, the eyes-closed
# variant cut with the base's frame, a normal map for the lantern, and the box
# where the eyes are.
#
# Why the variant shares the base's frame: the generator's edit that closes the
# eyes moves the whole figure a little (PSNR 35 to 38 dB in the #36 batch). Cut
# with its own frame, a figure one pixel shorter scales differently and the eyes
# land somewhere else; the game lays only the eye box of the variant over the
# base, so the two have to line up.
#
# Why a normal map from the brightness (decided by Matheus on 16/12, instead of
# Laigter by hand): it is what Laigter does by default, it runs with the rest of
# the pipeline and has tests, and a new portrait needs no manual step. Light
# parts count as raised, so the lantern catches noses, brims and folds.
#
# Left out on purpose: a breathing mask image. The game derives the chest band
# from the figure itself (the shader, game/door/portrait.gdshader), and the eye
# box found here is only a starting point: the PortraitDef holds the one in use,
# which can be adjusted by hand.
import numpy as np

# How steep the relief is. Higher makes every fold catch the lantern; at 160 px
# tall a portrait's features are a few pixels wide, so the slopes are steep.
STRENGTH = 8.0
# The eyes sit in the top of a portrait cut at the waist: the edit's drift on the
# hands or a hat brim below that is not mistaken for them.
EYES_ABOVE = 0.4
# How much the eyes must change, against the drift of the edit (up to about 6 per
# channel in the #36 batch), for there to be eyes at all.
MIN_EYE_CHANGE = 24
# Pixels a patch needs, after the first cleaning, to be an eye the second
# cleaning cannot take whole: fewer is the middle of a thin streak.
MIN_EYE_PIXELS = 3
# Empty columns between two eyes, at least. The test portraits have 11 and 12;
# the cleaning can empty a single column inside one eye.
MIN_EYE_GAP = 3


def variants(config, base, closed, stem):
    """The base and its eyes-closed variant, both keyed, molded with the base's
    frame. The originals must have the same size, as an edit of the same image."""
    if base.shape != closed.shape:
        raise ValueError(
            f"a variante tem {closed.shape[1]}×{closed.shape[0]} e o retrato-base "
            f"{base.shape[1]}×{base.shape[0]}: as duas saem da mesma imagem"
        )
    frame = config.frame("portrait", base, stem)
    out_base = config.apply("portrait", base, stem)
    out_closed = config.apply("portrait", closed, stem, frame=frame)
    # The variant keeps the base's outline: where only one of the two has the
    # figure, the eye box would show a hole or a rim.
    only_base = (out_base[..., 3] > 0) & (out_closed[..., 3] == 0)
    out_closed[only_base] = out_base[only_base]
    out_closed[..., 3] = out_base[..., 3]
    out_closed[out_closed[..., 3] == 0, :3] = 0
    return out_base, out_closed


def normal_map(rgba, strength=STRENGTH):
    """RGB normal map, green up (how Godot reads it), from the brightness of the
    figure. The background and the outline face the viewer: a slope measured
    against the empty background would light every outline like a bevel."""
    inside = rgba[..., 3] > 0
    light = rgba[..., :3].astype(np.float64) @ np.array([0.299, 0.587, 0.114]) / 255.0
    dx = np.zeros_like(light)
    dy = np.zeros_like(light)
    both_x = inside[:, :-2] & inside[:, 2:] & inside[:, 1:-1]
    dx[:, 1:-1] = np.where(both_x, (light[:, 2:] - light[:, :-2]) / 2.0, 0.0)
    both_y = inside[:-2] & inside[2:] & inside[1:-1]
    dy[1:-1] = np.where(both_y, (light[2:] - light[:-2]) / 2.0, 0.0)
    # Rows count downward and green points up, so a surface rising toward the
    # bottom faces up: +dy.
    normal = np.stack([-strength * dx, strength * dy, np.ones_like(light)], axis=-1)
    normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
    return np.clip(np.round((normal * 0.5 + 0.5) * 255.0), 0, 255).astype(np.uint8)


def eye_rect(base, closed):
    """(x, y, width, height) of what changes between the base and the
    eyes-closed variant, in the top of the figure; None when nothing does."""
    eyes = _eye_mask(base, closed)
    if eyes is None:
        return None
    ys, xs = np.where(eyes)
    return int(xs.min()), int(ys.min()), int(xs.max() - xs.min() + 1), int(ys.max() - ys.min() + 1)


def eye_points(base, closed):
    """[(x, y), (x, y)]: the middle of the left and the right eye, where the
    shine goes; None unless the change has a gap of at least MIN_EYE_GAP empty
    columns, as between two eyes. The eyes are split at the widest gap, not at
    the middle of the box: with one eye partly hidden, the middle falls inside
    the other one."""
    eyes = _eye_mask(base, closed)
    if eyes is None:
        return None
    ys, xs = np.where(eyes)
    columns = np.unique(xs)
    gaps = np.diff(columns) - 1
    if len(gaps) == 0 or gaps.max() < MIN_EYE_GAP:
        # One eye, one streak, or one eye with a column the cleaning emptied.
        return None
    last_left = columns[np.argmax(gaps)]
    sides = (xs <= last_left, xs > last_left)
    return [(float(xs[side].mean()), float(ys[side].mean())) for side in sides]


def _eye_mask(base, closed):
    inside = (base[..., 3] > 0) & (closed[..., 3] > 0)
    rows = np.where(inside.any(axis=1))[0]
    if len(rows) == 0:
        return None
    top = rows.min() + int((rows.max() + 1 - rows.min()) * EYES_ABOVE)
    change = np.abs(base[..., :3].astype(int) - closed[..., :3].astype(int)).max(axis=-1)
    change[~inside] = 0
    change[top:] = 0
    strong = _patches(change >= MIN_EYE_CHANGE)
    if not strong.any():
        return None
    core = strong & (change >= int(change[strong].max()) // 2)
    eyes = _patches(core)
    # The second cleaning trims specks from an eye's core, but it must not take
    # a whole eye: a small eye beside one with a bright iris shine keeps only two
    # or three pixels above half of that peak, in a row the cleaning empties
    # (the lamplighter, card #81). Such an eye comes back as its whole patch,
    # since its core alone is far smaller than what closes. Only on the rows of
    # the patches the second cleaning kept, as the two eyes are side by side: a
    # strand of hair above them can lose its core the same way, and a dark pixel
    # on it can change as much as an eye. A patch under MIN_EYE_PIXELS is what
    # the first cleaning left of a streak.
    labels = _labels(strong)
    kept = np.isin(labels, np.unique(labels[eyes]))
    kept_rows = np.where(kept.any(axis=1))[0]
    for label in np.unique(labels[core]):
        patch = labels == label
        rows = np.where(patch.any(axis=1))[0]
        beside = len(kept_rows) > 0 and rows.min() <= kept_rows.max() and rows.max() >= kept_rows.min()
        if not eyes[patch].any() and patch.sum() >= MIN_EYE_PIXELS and beside:
            eyes |= patch
    return eyes if eyes.any() else None


def _labels(mask):
    """Each pixel of the mask numbered by its patch (8-connected), 0 outside.
    The label spreads as the highest of each pixel's neighbours until it holds;
    a patch is a few pixels across, so it holds in a few rounds."""
    h, w = mask.shape
    labels = np.where(mask, np.arange(1, h * w + 1).reshape(h, w), 0)
    while True:
        padded = np.pad(labels, 1)
        spread = np.max([padded[dy:dy + h, dx:dx + w] for dy in range(3) for dx in range(3)], axis=0)
        spread = np.where(mask, spread, 0)
        if (spread == labels).all():
            return labels
        labels = spread


def _patches(mask):
    """The mask without its lone pixels: each one kept has at least two marked
    neighbours. Eyes close over a patch; the edit's specks are single pixels."""
    padded = np.pad(mask.astype(int), 1)
    h, w = mask.shape
    count = sum(padded[dy:dy + h, dx:dx + w] for dy in range(3) for dx in range(3))
    return mask & (count >= 3)
