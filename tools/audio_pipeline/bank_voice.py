# Makes a character's voice out of bank recordings (card #149): someone who
# growls or whispers, turned into one sound without pauses and without words,
# which the game repeats while a line is spelled.
#
# Why it exists: the murmurs made from our own syllables (murmur.py, card #111)
# did not suit the tone of the game (Matheus, 22/12). He chose each of these by
# ear, among three.
#
# How: the recording is slowed without changing its pitch, cut into short pieces
# where there is sound, and the pieces are shuffled, some played backwards, and
# crossfaded. So no word survives in any language (the game is not dubbed), and
# the silences are gone. A second recording may go under the first.
#
# Left out on purpose: the room and the door's muffling, which are buses of the
# game, and the fall of the voice along a line, which only the game knows the
# length of.
from typing import NamedTuple

import numpy as np

import loop

RATE = 24000
LEVEL = 0.1  # -20 dBFS RMS, the level of the murmurs these replace
PEAK = 0.89
FADE_S = 0.05
# The end is folded over the start, for the game to repeat it.
FOLD_S = 0.5
# A piece whose peak stands this many times over its level holds a click.
CLICK = 9.0
# How much of the loudness' own swing stays: none is a drone, all is holes.
SWING = 0.5


class Layer(NamedTuple):
    original: str  # the file in som/vozes
    speed: float = 1.0  # under 1, a bigger and deeper throat
    backwards: float = 0.5  # share of the pieces played from end to start
    edge_db: float = -20.0  # how far under its loudest the recording is still used
    shortest: float = 0.14  # of a piece, in seconds before the slowing
    longest: float = 0.45
    low_cut: float = 180.0  # in Hz, out go the hum and the bumps of the microphone
    dark: float = 0.0  # in Hz: from there up the sound falls; 0 leaves it as it is
    slope: float = 6.0  # by how many dB an octave it falls
    rasp: float = 0.0  # 0 to 1, a throat that rattles
    rattle: float = 32.0  # beats of the rasp a second
    gain: float = 1.0


class Voice(NamedTuple):
    slow: float  # how many times longer everything lasts, at the same pitch
    seed: int
    layers: tuple


# The whispers are darkened: what the shut door lets through ends at 800 Hz, and
# a whisper as recorded is nearly all over it.
_WOMAN = Layer("513411__vero.marengere__woman-whispering-asmr-02.mp3", edge_db=-34.0, dark=500.0)
VOICES = {
    "lamplighter": Voice(1.7, 3, (
        Layer("580769__jvmyka__demon-speaking.mp3", speed=0.88, backwards=0.4, edge_db=-18.0,
              shortest=0.18, low_cut=70.0, rasp=0.35),
    )),
    "mother": Voice(1.7, 5, (
        _WOMAN._replace(speed=0.8),
        Layer("567264__escapop__bisbiseo.mp3", speed=0.8, shortest=0.18, longest=0.7, low_cut=150.0,
              dark=500.0, slope=9.0, gain=0.7),
    )),
    "bride": Voice(1.7, 9, (
        _WOMAN._replace(backwards=1.0),
        Layer("462865__zztt__fry-voice-low.mp3", speed=0.9, backwards=0.3, edge_db=-26.0, shortest=0.18,
              longest=0.8, low_cut=150.0, gain=0.45),
    )),
    # The faintest recording: cut any lower, or darkened any more, what comes up is
    # the hum of the room. The rest of its loudness is the volume_db of his .tres.
    "masked_boy": Voice(1.7, 12, (
        Layer("517868__plumforestpodcast__whisper.mp3", speed=1.18, edge_db=-22.0, shortest=0.1, longest=0.3,
              low_cut=320.0, dark=400.0, slope=12.0),
    )),
}


def make(layers, slow, seconds, seed):
    """The voice, seconds long, ready to repeat from its end to its start.
    layers is a list of (Layer, mono samples, rate)."""
    rng = np.random.default_rng(seed)
    count = int(round((seconds + FOLD_S) * RATE))
    mixed = np.zeros(count)
    for layer, mono, rate in layers:
        body = stretch(_tune(mono, rate, layer), slow)
        body = _even(_chain(pieces(body, layer, slow, rng), count, FADE_S * slow, layer.backwards, rng))
        if layer.rasp:
            body = _even(rasp(body, layer.rasp, layer.rattle, rng))
        mixed += body * layer.gain
    out = loop.make_loop(mixed[:, None], RATE, FOLD_S)[:, 0]
    return out * min(LEVEL / np.sqrt(np.mean(out ** 2)), PEAK / np.max(np.abs(out)))


def stretch(mono, factor):
    """Makes it last factor times longer at the same pitch: overlapped frames,
    each taken where its wave best follows the one before."""
    if factor == 1.0:
        return mono
    hop = int(0.025 * RATE)
    size = 2 * hop
    reach = int(0.012 * RATE)
    window = 0.5 - 0.5 * np.cos(2 * np.pi * np.arange(size) / size)
    padded = np.concatenate([np.zeros(reach), mono, np.zeros(size + hop + 2 * reach)])
    count = int(len(mono) * factor / hop)
    out = np.zeros((count + 1) * hop)
    at = reach
    for n in range(count):
        if n:
            follows = padded[at + hop : at + hop + size]
            low = int(n * hop / factor)  # reach samples before the place asked
            near = padded[low : low + size + 2 * reach]
            at = low + int(np.argmax(np.correlate(near, follows, "valid")))
        out[n * hop : n * hop + size] += padded[at : at + size] * window
    return out[: count * hop]


def pieces(mono, layer, slow, rng):
    """The stretches with sound, cut at random lengths and brought to one level."""
    loud = _loudness(mono, 0.03)
    on = loud > np.percentile(loud, 99) * 10 ** (layer.edge_db / 20)
    edges = np.flatnonzero(np.diff(np.concatenate([[0], on.astype(int), [0]])))
    shortest = int(layer.shortest * slow * RATE)
    out = []
    for start, end in zip(edges[::2], edges[1::2]):
        while end - start >= shortest:
            size = int(rng.uniform(layer.shortest, layer.longest) * slow * RATE)
            if end - start - size < shortest:
                size = end - start  # what would be left is too short to use
            piece = mono[start : start + size]
            level = np.sqrt(np.mean(piece ** 2))
            if np.max(np.abs(piece)) < CLICK * level:
                out.append(piece / level * LEVEL)
            start += size
    return out


def rasp(mono, amount, rattle, rng):
    """Beats of a loose throat, never quite regular, and a little saturation."""
    count = len(mono)
    turns = np.arange(count) / RATE * 9.0
    points = rng.uniform(-1.0, 1.0, int(turns[-1]) + 2)
    drift = np.interp(turns, np.arange(len(points)), points)
    phase = np.cumsum(rattle * (1.0 + 0.25 * drift) / RATE) % 1.0
    beaten = mono * (1.0 - amount + amount * 2.0 * np.exp(-5.0 * phase))
    return np.tanh(beaten / LEVEL) * LEVEL


def _tune(mono, rate, layer):
    """Filters the recording and reads it at the layer's speed, at RATE."""
    size = 1 << int(np.ceil(np.log2(len(mono))))
    freq = np.fft.rfftfreq(size, 1 / rate)
    # Nothing over what RATE holds once read faster, or it would fold back.
    top = 0.95 * min(RATE / 2 / layer.speed, rate / 2)
    gain = (freq / layer.low_cut) ** 4 / (1 + (freq / layer.low_cut) ** 4) / (1 + (freq / top) ** 24)
    if layer.dark:
        gain /= (1 + (freq * layer.speed / layer.dark) ** 2) ** (layer.slope / 12.0)
    clean = np.fft.irfft(np.fft.rfft(mono, size) * gain, size)[: len(mono)]
    return np.interp(np.arange(0, len(clean) - 1, layer.speed * rate / RATE), np.arange(len(clean)), clean)


def _loudness(mono, seconds):
    size = int(seconds * RATE)
    return np.sqrt(np.convolve(mono ** 2, np.ones(size) / size, "same") + 1e-9)


def _even(mono):
    return mono * (LEVEL / _loudness(mono, 0.08)) ** (1.0 - SWING)


def _chain(cut, count, fade_s, backwards, rng):
    """Every piece once in a random order, then all again in another."""
    if len(cut) < 4:
        raise ValueError("sobram %d pedaços com som; são precisos 4" % len(cut))
    fade = int(fade_s * RATE)
    angle = np.linspace(0.0, np.pi / 2, fade)
    parts, length, order = [], 0, []
    while length < count + fade:
        if not order:
            order = list(rng.permutation(len(cut)))
        piece = cut[order.pop()]
        piece = (piece[::-1] if rng.random() < backwards else piece).copy()
        if parts:
            piece[:fade] = parts[-1][-fade:] * np.cos(angle) + piece[:fade] * np.sin(angle)
            parts[-1] = parts[-1][:-fade]
            length -= fade
        parts.append(piece)
        length += len(piece)
    return np.concatenate(parts)[:count]
