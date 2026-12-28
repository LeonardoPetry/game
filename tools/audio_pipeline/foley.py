# Sounds built out of several recordings (card #182): what no single bank original has,
# such as a floor that opens, a carriage that eats or a theatre's curtain coming down.
#
# Why it exists: a thing like that is heard as many small ones at once, wood, cloth,
# bone and weight, and all of them are already among the originals of som/efeitos, with
# their licence known. Each recipe says what lies where; the file always comes out the
# same from the same originals (the seed is the recipe's).
# There are two kinds. What happens once is layers laid along time, levelled as every
# other cut (clip.py). What lasts as long as the game wants is a loop: its grains are
# laid round the end into the beginning, so there is no seam.
#
# Left out on purpose: how loud and how fast each plays, which the game says
# (game/sound/game_sounds.gd), and the carousel's music (organ.py).
from collections import namedtuple

import numpy as np

import clip

RATE = 48000

# A stretch of an original (seconds), laid at `at`, `db` against the loudest layer:
# every stretch is levelled first, as the originals are 40 dB apart. `speed` plays it
# faster and higher, or slower and lower; `below` and `above` cut what is over and
# under a frequency (Hz); `swell` is how long it takes to come up; `back` reverses it.
Layer = namedtuple("Layer", "original start end at db speed below above swell back",
                   defaults=(0.0, 0.0, 1.0, None, None, 0.004, False))
# Grains of an original strewn round a loop, `count` of them, each `length` seconds of
# it (after its speed) from anywhere between start and end, with its speed and level
# drawn between two. `even` spaces them as a mechanism would.
Strewn = namedtuple("Strewn", "original start end length count db speeds spread below above even",
                    defaults=(0.0, (0.9, 1.1), 3.0, None, None, False))
# People who clap round a loop, each at a pace of their own that fits it a whole number
# of times. `takes` are where the claps are in the original.
Clappers = namedtuple("Clappers", "original takes length people beats db below above", defaults=(0.0, None, None))
# A long steady recording, folded over itself (as loop.py).
Steady = namedtuple("Steady", "original start db below above", defaults=(0.0, None, None))

# `hall` is how long the room rings after it, in seconds, or 0.
Once = namedtuple("Once", "seconds layers hall seed", defaults=(0.0, 1))
Loop = namedtuple("Loop", "seconds layers seed", defaults=(1,))

CLOTH = "163164__jacobzeier__heavy-cloth-rustle.mp3"
CREAKS = "113362__deleted_user_1371021__shipcreaks2.mp3"
BOARDS = "248258__stondi__floorboards-creaking.mp3"
DOOR = "273466__jemburyturner__big-door-creak.mp3"
BRANCH = "164472__deleted_user_2104797__crack-of-branch-3.mp3"
BONE = "524612__clearwavsound__neck-bone-snap.mp3"
KICK = "452609__kyles__door-wood-old-heavy-kick-open-good-impact-1-with-r.mp3"
THUMP = "529396__bouncyballblue__thump-thud-slam-fist-heavy.mp3"
DEBRIS = "400656__lampeight__wood-panel-board-debris-rummage.mp3"
FERNS = "770112__vrymaa__plants-or-ferns-manipulation-hit.mp3"
LEATHER = "664929__vestibule-door__rope-leathery-creaking.mp3"
RATCHET = "69158__benboncan__hand-winch-double-ratchet.mp3"
PAPER = "711853__dalexgray__opening-note.mp3"
KNOCK = "442878__qubodup__door-knock.mp3"
CLAP = "154399__semccab__hand-clap.mp3"
HOUSE = "commons__amada44__applause-after-a-concert.ogg"

RECIPES = {
    # The boards part over a second and a quarter (HungryMouth.OPENS): one gives, the
    # rest follow, and the hole breathes out.
    "floor_opens": Once(1.7, (
        Layer(BRANCH, 0.13, 0.4, 0.0, -4.0, 0.7, 5000),
        Layer(CREAKS, 0.0, 1.0, 0.08, 0.0, 0.8, 2500, 110, 0.12),
        Layer(DOOR, 2.9, 4.1, 0.15, -5.0, 0.8, 3500, 150, 0.2),
        Layer(BOARDS, 0.8, 1.0, 0.55, -5.0, 0.7),
        Layer(BRANCH, 0.13, 0.4, 0.8, -7.0, 0.85, 4500),
        Layer(CREAKS, 0.2, 0.9, 0.95, -6.0, 1.15, 2500, 110, 0.1),
    )),
    # One bite, and what it bit is chewed under the boards: lower and duller each time.
    "eats": Once(2.3, (
        Layer(KICK, 0.0, 0.3, 0.0, 0.0, 0.75, 1800),
        Layer(BRANCH, 0.13, 0.4, 0.02, -3.0, 0.8, 4500),
        Layer(BONE, 0.08, 0.4, 0.06, -5.0, 0.7, 4000),
        Layer(BONE, 0.08, 0.4, 0.62, -7.0, 0.55, 1800),
        Layer(FERNS, 2.6, 2.9, 0.58, -9.0, 0.5, 1200),
        Layer(THUMP, 0.0, 0.2, 0.64, -7.0, 0.7, 700),
        Layer(BONE, 0.08, 0.4, 1.12, -10.0, 0.5, 1300),
        Layer(FERNS, 4.0, 4.3, 1.08, -11.0, 0.45, 1000),
        Layer(THUMP, 0.0, 0.2, 1.14, -10.0, 0.62, 600),
        # It goes down.
        Layer(CREAKS, 0.3, 0.75, 1.45, -8.0, 0.55, 600, 110, 0.25),
    )),
    # Wood that grows: it strains, stretches as skin does, and sets with small cracks.
    "graft_grows": Once(2.3, (
        Layer(CREAKS, 0.0, 1.1, 0.0, -3.0, 0.65, 1800, 110, 0.35),
        Layer(LEATHER, 2.25, 2.5, 0.35, -6.0, 0.6, 3500),
        Layer(LEATHER, 2.85, 4.2, 0.5, -2.0, 0.75, 4000, 200, 0.3),
        Layer(BONE, 0.28, 0.4, 0.75, -9.0, 0.9, 5000),
        Layer(BONE, 0.08, 0.2, 1.2, -10.0, 0.8, 5000),
        Layer(FERNS, 2.5, 3.0, 1.1, -12.0, 0.55, 1500, None, 0.1),
        Layer(BONE, 0.08, 0.4, 1.65, -4.0, 0.7, 4000),
        Layer(BOARDS, 0.8, 1.0, 1.72, -5.0, 0.6),
    )),
    # Someone pulled out of their seat, in the 0.75 s of dark left (TakenScene.PULLED):
    # the coat first, the bench, and what is dragged away.
    "pulled": Once(0.75, (
        Layer(CLOTH, 0.0, 0.3, 0.0, 0.0, 1.05),
        Layer(BOARDS, 0.8, 1.0, 0.1, -3.0, 0.9),
        Layer(THUMP, 0.95, 1.2, 0.17, -2.0, 0.85, 1500),
        Layer(CLOTH, 0.35, 0.95, 0.2, -4.0, 1.2, None, None, 0.05),
        Layer(DEBRIS, 5.55, 5.9, 0.22, -8.0, 0.9, 3000),
    )),
    # The carousel comes to rest: the frame takes the weight, and the horses sway once.
    "carousel_stops": Once(1.5, (
        Layer(CREAKS, 0.0, 0.7, 0.0, -2.0, 0.6, 2000, 110, 0.05),
        Layer(KICK, 0.0, 0.4, 0.12, -1.0, 0.7, 2500),
        Layer(RATCHET, 1.17, 1.4, 0.14, -12.0, 0.5, 3000),
        Layer(BOARDS, 0.8, 1.0, 0.65, -4.0, 0.75, None, 120),
        Layer(BOARDS, 0.35, 0.55, 1.15, -8.0, 0.7, None, 120),
    )),
    "curtain_lands": Once(1.6, (
        Layer(CLOTH, 0.0, 0.5, 0.0, 0.0, 0.75, 5000, 150),
        Layer(THUMP, 0.95, 1.4, 0.04, -1.0, 0.7, 1500),
        Layer(KNOCK, 0.39, 0.64, 0.06, -4.0, 0.8, 2500, 150),
        Layer(CLOTH, 0.4, 1.0, 0.3, -7.0, 0.8, 4000, 150, 0.1),
    ), 0.5),
    # The rope snatched back, and the cloth goes up with it.
    "curtain_hauled": Once(0.58, (
        Layer(LEATHER, 2.27, 2.5, 0.0, -2.0, 1.0),
        Layer(RATCHET, 1.19, 1.34, 0.05, -10.0, 0.7, 4000),
        Layer(THUMP, 0.0, 0.25, 0.06, -3.0, 0.9, 1200),
        Layer(CLOTH, 0.4, 1.0, 0.08, -3.0, 1.3, None, None, 0.03),
    )),
    "piece_placed": Once(0.36, (
        Layer(PAPER, 1.6, 1.85, 0.0, -6.0, 1.0, 5000),
        Layer(CLOTH, 0.05, 0.2, 0.03, -6.0, 1.2),
        Layer(KNOCK, 0.39, 0.64, 0.1, 0.0, 1.1, 2500),
        Layer(BOARDS, 0.8, 0.95, 0.11, -8.0, 1.1),
    )),
    # A whole house clapping, cut in the middle of a clap: only the room goes on.
    "applause_stops": Once(1.6, (Layer(HOUSE, 20.0, 20.35, 0.0, 0.0, 1.0, 1800, None, 0.004),), 1.1),
    "curtain_falls": Loop(6.0, (
        Strewn(CLOTH, 0.0, 1.05, 0.9, 26, 0.0, (0.55, 0.8), 4.0, 3500, 220),
        Strewn(CLOTH, 0.3, 1.0, 0.35, 18, -5.0, (0.9, 1.3), 5.0, None, 400),
    )),
    # Rope over wood: it rubs, and the wheel it runs on knocks at every turn.
    "rope_runs": Loop(4.0, (
        Strewn(LEATHER, 2.9, 4.1, 0.3, 44, 0.0, (1.2, 1.6), 3.0, 5000),
        Strewn(CLOTH, 0.4, 1.1, 0.3, 40, -5.0, (1.4, 1.8), 2.0, None, 500),
        Strewn(KNOCK, 0.39, 0.52, 0.12, 16, -8.0, (0.9, 0.92), 1.0, 1500, None, True),
    )),
    # The house one by one, and the whole of it: the same length, so the two can play
    # together and the game bring the second in over the first. Gloves on every hand.
    "applause_few": Loop(8.0, (Clappers(CLAP, (0.2, 1.4, 2.4, 3.45, 4.42), 0.35, 7, (11, 17), 0.0, 1800),)),
    "applause_many": Loop(8.0, (
        Steady(HOUSE, 12.0, 0.0, 1800),
        Clappers(CLAP, (0.2, 1.4, 2.4, 3.45, 4.42), 0.3, 12, (17, 26), -6.0, 1800),
    )),
}


def make(recipe, read):
    """The recipe's sound, mono at RATE. `read` gives an original by its name, as
    (samples, rate): loop.read_audio, or anything else in the tests."""
    rng = np.random.default_rng(recipe.seed)
    total = int(round(recipe.seconds * RATE))
    out = np.zeros(total)
    if isinstance(recipe, Once):
        for layer in recipe.layers:
            piece = _level(_filtered(_stretch(read, layer, layer.start, layer.end, layer.speed), layer), layer.db)
            piece = piece[::-1] if layer.back else piece
            _soften(piece, layer.swell, 0.03)
            first = int(round(layer.at * RATE))
            if first + len(piece) > total + RATE // 100:
                raise ValueError("%s em %.2f s passa do fim (%.2f s)" % (layer.original, layer.at, recipe.seconds))
            out[first : first + len(piece)] += piece[: total - first]
        if recipe.hall:
            out = _in_a_hall(out, recipe.hall, rng)
        return clip.make(out[:, None], RATE, 0.0, total / RATE)
    for layer in recipe.layers:
        lay = {Strewn: _strew, Clappers: _clap, Steady: _hold}[type(layer)]
        bed = lay(read, layer, total, rng)
        out += _level(bed, layer.db)
    gain = min(10 ** ((clip.TARGET_DB - clip.loudness(out, RATE)) / 20), 10 ** (clip.PEAK_DB / 20) / np.abs(out).max())
    return (out * gain)[:, None]


def originals(recipe):
    return sorted({layer.original for layer in recipe.layers})


def _stretch(read, layer, start, end, speed):
    samples, rate = read(layer.original)
    first, last = int(round(start * rate)), int(round(end * rate))
    if not 0 <= first < last <= len(samples):
        raise ValueError("%s: corte de %.2f a %.2f s fora do som" % (layer.original, start, end))
    mono = samples[first:last].mean(axis=1)
    count = int(len(mono) / rate / speed * RATE)
    # Played faster than it was taken, what would pass the top of the file folds back.
    step = speed * rate / RATE
    if step > 1.0:
        mono = _cut(mono, rate, rate / 2 / step * 0.9, None)
    return np.interp(np.arange(count) * step, np.arange(len(mono)), mono)


def _filtered(piece, layer):
    return _cut(piece, RATE, layer.below, layer.above)


def _cut(piece, rate, below, above):
    if below is None and above is None:
        return piece
    # Room after it, or the end of the filter comes back at the beginning.
    size = len(piece) + rate // 10
    freq = np.fft.rfftfreq(size, 1 / rate)
    gain = np.ones_like(freq)
    if below is not None:
        gain /= np.sqrt(1 + (freq / below) ** 4)
    if above is not None:
        gain *= freq**2 / (freq**2 + above**2)
    return np.fft.irfft(np.fft.rfft(piece, size) * gain, size)[: len(piece)]


def _level(piece, db):
    return piece * 10 ** ((db - clip.loudness(piece, RATE)) / 20)


def _soften(piece, rise, fall):
    up, down = (min(len(piece) // 2, max(1, int(s * RATE))) for s in (rise, fall))
    piece[:up] *= np.linspace(0.0, 1.0, up)
    piece[len(piece) - down :] *= np.linspace(1.0, 0.0, down)


def _around(bed, piece, at):
    np.add.at(bed, (at + np.arange(len(piece))) % len(bed), piece)


def _strew(read, layer, total, rng):
    bed = np.zeros(total)
    for index in range(layer.count):
        speed = rng.uniform(*layer.speeds)
        taken = layer.length * speed
        latest = layer.end - taken
        if latest < layer.start:
            raise ValueError("%s: grão de %.2f s maior que o trecho" % (layer.original, layer.length))
        start = rng.uniform(layer.start, latest)
        piece = _level(_filtered(_stretch(read, layer, start, start + taken, speed), layer), rng.uniform(-layer.spread, 0.0))
        if layer.even:
            _soften(piece, 0.003, 0.05)
        else:
            piece *= np.sin(np.linspace(0, np.pi, len(piece))) ** 2
        # Never two holes nor two heaps: each grain stays in its own share of the loop.
        slot = index + (0.0 if layer.even else rng.uniform(0.0, 1.0))
        _around(bed, piece, int(slot / layer.count * total))
    return bed


def _clap(read, layer, total, rng):
    bed = np.zeros(total)
    for _person in range(layer.people):
        beats = int(rng.integers(layer.beats[0], layer.beats[1] + 1))
        speed, level = rng.uniform(0.72, 0.98), rng.uniform(-7.0, 0.0)
        late = rng.uniform(0.0, 1.0)
        for beat in range(beats):
            take = layer.takes[int(rng.integers(len(layer.takes)))]
            piece = _filtered(_stretch(read, layer, take, take + layer.length * speed, speed), layer)
            piece = _level(piece, level + rng.uniform(-2.5, 0.0))
            _soften(piece, 0.002, 0.08)
            at = (beat + late + rng.normal(0.0, 0.035)) / beats
            _around(bed, piece, int(at * total) % total)
    return bed


def _hold(read, layer, total, _rng):
    fold = RATE
    piece = _filtered(_stretch(read, layer, layer.start, layer.start + (total + fold) / RATE, 1.0), layer)[: total + fold]
    angle = np.arange(fold) / fold * np.pi / 2
    bed = piece[:total].copy()
    bed[:fold] = bed[:fold] * np.sin(angle) + piece[total : total + fold] * np.cos(angle)
    return bed


def _in_a_hall(dry, ring, rng):
    """The sound and the room after it, `ring` seconds to fall 60 dB."""
    t = np.arange(int(ring * 1.2 * RATE)) / RATE
    room = _cut(rng.standard_normal(len(t)) * 10 ** (-3 * t / ring), RATE, 1600, 120)
    room[: int(0.012 * RATE)] = 0.0
    size = len(dry) + len(room)
    wet = np.fft.irfft(np.fft.rfft(dry, size) * np.fft.rfft(room, size), size)[: len(dry)]
    return dry + wet * 0.35 * np.abs(dry).max() / np.abs(wet).max()
