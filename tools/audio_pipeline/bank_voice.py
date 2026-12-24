# Makes a character's voice out of a bank recording (card #149): someone who
# whispers, turned into one sound without pauses and without words, which the
# game repeats while a line is spelled.
#
# Why it exists: the murmurs made from our own syllables (murmur.py, card #111)
# did not suit the tone of the game (Matheus, 22/12). He chose each of these by
# ear, after turning down growls and ghosts: "too demonic".
#
# How: the recording is slowed without changing its pitch, cut into short pieces
# where there is sound, and the pieces are shuffled, some played backwards, and
# crossfaded. So no word is meant to be understood (the game is not dubbed), and
# the silences are gone. Last, the highs are cut and the peaks held down: the "s"
# and the clicks of the mouth burst out of the first ones (Matheus, 22/12).
#
# Left out on purpose: the room and the door's muffling, which are buses of the
# game, and the fall of the voice along a line, which only the game knows the
# length of.
from typing import NamedTuple

import numpy as np

import loop

RATE = 24000
LEVEL = 0.1  # -20 dBFS RMS, the level of the murmurs these replace
# No peak over this, 10 dB above the level: the room of the Voices bus and the
# volume of each visitor still go on top.
PEAK = 0.32
# From here up, in Hz, there is next to nothing: 24 dB an octave.
HIGH_CUT = 1800.0
FADE_S = 0.05
# The end is folded over the start, for the game to repeat it.
FOLD_S = 0.5
# A piece whose peak stands this many times over its level holds a click.
CLICK = 9.0
# The shortest piece, in seconds before the slowing, and the share of the pieces
# played from end to start.
SHORTEST = 0.1
BACKWARDS = 0.5
# Where the shut door starts to cut (MUFFLE_SHUT_HZ in game/carriage/carriage.gd).
# A whisper as recorded is nearly all over it, so from DARK up the sound falls 12
# dB an octave.
DOOR = 800.0
DARK = 400.0
# How much of the loudness' own swing stays: none is a drone, all is holes.
SWING = 0.5


class Voice(NamedTuple):
    original: str  # the file in som/vozes
    seed: int
    speed: float  # under 1, a bigger and deeper throat
    longest: float  # of a piece, in seconds before the slowing
    edge_db: float  # how far under its loudest the recording is still used
    low_cut: float  # in Hz, out go the hum and the bumps of the microphone
    slow: float = 1.7  # how many times longer everything lasts, at the same pitch


# Two people whisper for everyone. The first is the faintest: cut any lower, or
# darkened any more, what comes up is the hum of the room.
_FAINT = "517868__plumforestpodcast__whisper.mp3"
_WOMAN = "513411__vero.marengere__woman-whispering-asmr-02.mp3"
VOICES = {
    "lamplighter": Voice(_FAINT, seed=2, speed=0.74, longest=0.35, edge_db=-22.0, low_cut=200.0),
    "mother": Voice(_WOMAN, seed=5, speed=0.88, longest=0.4, edge_db=-24.0, low_cut=250.0),
    "bride": Voice(_WOMAN, seed=5, speed=1.06, longest=0.35, edge_db=-24.0, low_cut=250.0),
    "courier": Voice(_WOMAN, seed=11, speed=0.97, longest=0.5, edge_db=-24.0, low_cut=250.0),
    "ticket_seller": Voice(_FAINT, seed=7, speed=0.95, longest=0.45, edge_db=-22.0, low_cut=240.0),
    "gravedigger": Voice(_WOMAN, seed=8, speed=0.78, longest=0.3, edge_db=-24.0, low_cut=220.0),
    "masked_boy": Voice(_FAINT, seed=12, speed=1.18, longest=0.3, edge_db=-22.0, low_cut=320.0),
}


def make(mono, rate, voice, seconds):
    """The voice, seconds long, ready to repeat from its end to its start."""
    rng = np.random.default_rng(voice.seed)
    count = int(round((seconds + FOLD_S) * RATE))
    cut = pieces(stretch(tune(mono, rate, voice), voice.slow), voice, rng)
    body = _even(_chain(cut, count, FADE_S * voice.slow, rng))
    return tame(loop.make_loop(body[:, None], RATE, FOLD_S)[:, 0])


def tame(mono):
    """Cuts the highs and holds the peaks down, at the voices' level. Both go round
    the end into the start, so what repeats still does."""
    freq = np.fft.rfftfreq(len(mono), 1 / RATE)
    soft = np.fft.irfft(np.fft.rfft(mono) / np.sqrt(1 + (freq / HIGH_CUT) ** 8), len(mono))
    soft *= LEVEL / np.sqrt(np.mean(soft ** 2))
    # The gain each sample needs, the lowest of its 10 ms spread over them, so it
    # comes down before the peak and never bends the wave.
    reach = int(0.005 * RATE)
    need = np.minimum(1.0, PEAK / np.maximum(np.abs(soft), 1e-9))
    around = np.pad(need, 2 * reach, mode="wrap")
    lowest = np.lib.stride_tricks.sliding_window_view(around, 2 * reach + 1).min(axis=1)
    return soft * np.convolve(lowest, np.ones(2 * reach + 1) / (2 * reach + 1), "valid")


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


def pieces(mono, voice, rng):
    """The stretches with sound, cut at random lengths and brought to one level."""
    loud = _loudness(mono, 0.03)
    on = loud > np.percentile(loud, 99) * 10 ** (voice.edge_db / 20)
    edges = np.flatnonzero(np.diff(np.concatenate([[0], on.astype(int), [0]])))
    shortest = int(SHORTEST * voice.slow * RATE)
    out = []
    for start, end in zip(edges[::2], edges[1::2]):
        while end - start >= shortest:
            size = int(rng.uniform(SHORTEST, voice.longest) * voice.slow * RATE)
            if end - start - size < shortest:
                size = end - start  # what would be left is too short to use
            piece = mono[start : start + size]
            level = np.sqrt(np.mean(piece ** 2))
            if np.max(np.abs(piece)) < CLICK * level:
                out.append(piece / level * LEVEL)
            start += size
    return out


def tune(mono, rate, voice):
    """Filters the recording and reads it at the voice's speed, at RATE."""
    size = 1 << int(np.ceil(np.log2(len(mono))))
    freq = np.fft.rfftfreq(size, 1 / rate)
    # Nothing over what RATE holds once read faster, or it would fold back.
    top = 0.95 * min(RATE / 2 / voice.speed, rate / 2)
    gain = (freq / voice.low_cut) ** 4 / (1 + (freq / voice.low_cut) ** 4) / (1 + (freq / top) ** 24)
    gain /= 1 + (freq * voice.speed / DARK) ** 2
    # Cut here too: a piece that was all highs would leave a hole once they go.
    gain /= np.sqrt(1 + (freq * voice.speed / HIGH_CUT) ** 8)
    clean = np.fft.irfft(np.fft.rfft(mono, size) * gain, size)[: len(mono)]
    return np.interp(np.arange(0, len(clean) - 1, voice.speed * rate / RATE), np.arange(len(clean)), clean)


def _loudness(mono, seconds):
    size = int(seconds * RATE)
    return np.sqrt(np.convolve(mono ** 2, np.ones(size) / size, "same") + 1e-9)


def _even(mono):
    """Levels it by what the shut door lets through, or a piece that is mostly
    highs would be a hole there. Twice: the first time leaves the deepest dips."""
    freq = np.fft.rfftfreq(len(mono), 1 / RATE)
    for _ in range(2):
        shut = np.fft.irfft(np.fft.rfft(mono) / np.sqrt(1 + (freq / DOOR) ** 4), len(mono))
        mono = mono * (LEVEL / _loudness(shut, 0.06)) ** (1.0 - SWING)
    return mono


def _chain(cut, count, fade_s, rng):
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
        piece = (piece[::-1] if rng.random() < BACKWARDS else piece).copy()
        if parts:
            piece[:fade] = parts[-1][-fade:] * np.cos(angle) + piece[:fade] * np.sin(angle)
            parts[-1] = parts[-1][:-fade]
            length -= fade
        parts.append(piece)
        length += len(piece)
    return np.concatenate(parts)[:count]
