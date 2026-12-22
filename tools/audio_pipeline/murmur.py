# Makes a character's voice (card #111): one murmur without pauses, made to repeat
# while a line is spelled, out of the syllables cut from the takes. Out of the game
# since card #149, whose voices are bank_voice.py's; kept for the low sanity.
#
# Why it exists: the first voices played one syllable per word (card #46). Up to
# 60 % of them were cut dry by the next, and raised one by one for the women, in
# a first try at this card, they turned robotic. Leonardo asked for a sound that never stops while the line goes on
# and does not pretend to say words. So the joining happens here, once, where
# each seam can fall on the same phase of the voice, and the game only plays.
#
# How: the sung part of the soft syllables (m, n, l, h) is chained with
# crossfades and its loudness evened out; Praat then gives it the character's
# pitch, gliding slowly, and resonances (a woman's throat is shorter, and pitch
# alone would sound like a cartoon), and slows it down without opening gaps. The
# whispers, chained the same way, go under it as breath, which hides what is
# left of the machine.
#
# Left out on purpose: the room and the door's muffling, which are buses of the
# game, and the fall of the voice along a line, which only the game knows the
# length of.
import os
from typing import NamedTuple

import numpy as np

import loop

SOFT = ("ma", "mo", "mu", "me", "na", "no", "nu", "ne", "la", "lo", "lu", "le", "ha", "ho", "hu", "he")
LEVEL = 0.1  # -20 dBFS RMS, the level of the cut syllables
PEAK = 0.89
SUNG_FADE_S = 0.09
WHISPER_FADE_S = 0.08
# How far under its loudest a piece is still used: the attack and the tail of a
# syllable are the holes between them.
SUNG_EDGE_DB = -9.0
WHISPER_EDGE_DB = -16.0
# A piece whose peak stands this many times over its level holds a beat (the "t"
# or the "k" of a whisper), which would click in the murmur.
BEAT = 7.0
# How much of the loudness' own swing stays: none is a drone, all of it is
# syllables again.
SUNG_SWING = 0.45
WHISPER_SWING = 0.35
# The end is folded over the start, for the game to repeat it.
FOLD_S = 0.5
# Between these Praat looks for the pitch of the takes, all by men.
PITCH_FLOOR = 60.0
PITCH_CEILING = 300.0


class Voice(NamedTuple):
    pitch: float  # the middle of the voice, in Hz
    formant: float  # resonances against the recording: 1.15 for a woman
    melody: float  # how far the pitch glides, in semitones each way
    drift: float  # how many turns a second the glide takes
    breath: float  # share of whisper, 0 to 1
    slow: float = 1.3  # how much longer each sound lasts than recorded


def read_folder(folder):
    """Returns (soft syllables, whispers, rate) of a folder of cut syllables."""
    sung, whispers, rates = [], [], set()
    for name in sorted(os.listdir(folder)):
        kind = name.split("_")[0]
        if not name.lower().endswith(".wav") or (kind not in SOFT and kind != "whisper"):
            continue
        samples, rate = loop.read_wav(os.path.join(folder, name))
        rates.add(rate)
        (whispers if kind == "whisper" else sung).append(samples[:, 0])
    if not sung or not whispers:
        raise ValueError("%s precisa de sílabas suaves (ma, no, lu, he...) e de sussurros" % folder)
    if len(rates) != 1:
        raise ValueError("%s mistura taxas: %s" % (folder, sorted(rates)))
    return sung, whispers, rates.pop()


def make(sung, whispers, rate, voice, seconds, seed):
    """The murmur, seconds long, ready to repeat from its end to its start."""
    import parselmouth  # only the murmur needs Praat

    # Praat draws on its own where it finds no pitch; seeded too, or the same
    # command would never give the same file twice.
    parselmouth.praat.run("random_initializeWithSeedUnsafelyButPredictably (%d)" % (seed + 1))
    rng = np.random.default_rng(seed)
    count = int((seconds + FOLD_S) * rate)
    # A little more than needed: the seams and Praat round down.
    raw = int(count / voice.slow) + rate // 2
    body = _even(_chain(sung, raw, SUNG_FADE_S, SUNG_EDGE_DB, rate, rng), rate, SUNG_SWING)
    melody = voice.melody * _glide(count + rate, voice.drift, rate, rng)
    # A quicker, smaller waver over the glide: a pitch too smooth is a machine's.
    melody += voice.melody * 0.12 * _glide(count + rate, 7.0, rate, rng)
    body = _even(_sing(body, rate, voice, melody)[:count], rate, SUNG_SWING)
    # Read faster by the same measure, the whisper gets the same throat.
    breath = _chain(whispers, int(raw * voice.formant) + rate // 2, WHISPER_FADE_S, WHISPER_EDGE_DB, rate, rng)
    breath = np.interp(np.arange(raw) * voice.formant, np.arange(len(breath)), breath)
    breath = _even(_lengthen(breath, rate, voice.slow)[:count], rate, WHISPER_SWING)
    mixed = body * (1.0 - voice.breath) + breath * voice.breath
    out = loop.make_loop(mixed[:, None], rate, FOLD_S)[:, 0]
    return out * min(LEVEL / np.sqrt(np.mean(out ** 2)), PEAK / np.max(np.abs(out)))


def middle_pitch(mono, rate):
    """The median pitch in Hz, as Praat hears it."""
    import parselmouth

    pitch = parselmouth.Sound(mono, rate).to_pitch(pitch_floor=PITCH_FLOOR, pitch_ceiling=500.0)
    heard = pitch.selected_array["frequency"]
    return float(np.median(heard[heard > 0]))


def _loudness(mono, seconds, rate):
    size = int(seconds * rate)
    return np.sqrt(np.convolve(mono ** 2, np.ones(size) / size, "same") + 1e-9)


def _even(mono, rate, swing):
    return mono * (LEVEL / _loudness(mono, 0.06, rate)) ** (1.0 - swing)


def _chain(pieces, count, fade_s, edge_db, rate, rng):
    """Pieces drawn at random, never one twice in a row, each crossfaded into the
    next at the shift where the two waves agree most."""
    fade = int(fade_s * rate)
    # One period of the lowest voice: every phase is within it.
    shifts = int(rate / 92)
    usable = []
    for piece in pieces:
        loud = _loudness(piece, 0.015, rate)
        kept = np.flatnonzero(loud > loud.max() * 10 ** (edge_db / 20))
        piece = piece[kept[0] : kept[-1]]
        level = np.sqrt(np.mean(piece ** 2)) if len(piece) else 0.0
        if len(piece) >= 2 * fade + shifts and np.max(np.abs(piece)) < BEAT * level:
            usable.append(piece / level * LEVEL)
    if len(usable) < 2:
        raise ValueError("sobram %d sons longos o bastante para emendar; são precisos 2" % len(usable))
    ramp = np.sin(np.linspace(0.0, np.pi / 2, fade)) ** 2
    last = int(rng.integers(len(usable)))
    parts = [usable[last]]
    length = len(usable[last])
    while length < count:
        pick = int(rng.integers(len(usable) - 1))
        last = pick + (pick >= last)
        piece = usable[last]
        tail = parts[-1][-fade:]
        piece = piece[max(range(0, shifts, 2), key=lambda k: np.dot(tail, piece[k : k + fade])) :]
        parts[-1] = parts[-1][:-fade]
        parts.append(np.concatenate([tail * (1.0 - ramp) + piece[:fade] * ramp, piece[fade:]]))
        length += len(piece) - fade
    return np.concatenate(parts)[:count]


def _glide(count, turns, rate, rng):
    """A smooth wander between -1 and 1."""
    at = np.arange(count) / rate * turns
    points = rng.uniform(-1.0, 1.0, int(at[-1]) + 2)
    whole = at.astype(int)
    ease = (1.0 - np.cos((at - whole) * np.pi)) / 2.0
    return points[whole] * (1.0 - ease) + points[whole + 1] * ease


def _sing(mono, rate, voice, melody):
    import parselmouth
    from parselmouth.praat import call

    sound = parselmouth.Sound(mono, rate)
    if voice.formant != 1.0:
        sound = call(sound, "Change gender", PITCH_FLOOR, PITCH_CEILING, voice.formant, 0, 1, 1)
    manipulation = call(sound, "To Manipulation", 0.01, PITCH_FLOOR, PITCH_CEILING)
    tier = call("Create PitchTier", "pitch", 0, sound.duration)
    for at in np.arange(0.0, sound.duration, 0.01):
        semitones = melody[min(len(melody) - 1, int(at * voice.slow * rate))]
        call(tier, "Add point", at, voice.pitch * 2 ** (semitones / 12))
    call([manipulation, tier], "Replace pitch tier")
    length = call("Create DurationTier", "length", 0, sound.duration)
    call(length, "Add point", 0, voice.slow)
    call([manipulation, length], "Replace duration tier")
    return call(manipulation, "Get resynthesis (overlap-add)").values[0]


def _lengthen(mono, rate, factor):
    import parselmouth
    from parselmouth.praat import call

    return call(parselmouth.Sound(mono, rate), "Lengthen (overlap-add)", PITCH_FLOOR, PITCH_CEILING, factor).values[0]
