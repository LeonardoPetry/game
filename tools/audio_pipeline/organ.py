# The carousel's music (card #182): a fairground organ playing a waltz, made note by
# note here instead of cut from a recording.
#
# Why it exists: the player takes the mask in the dark, as it comes by, and the music
# is what they can time it with. So the tune is as long as one turn of the carousel
# (12 s, StopDef.turn_seconds), and its form follows the turn: eight bars of three,
# the second phrase, with its bell and cymbal, begins exactly halfway, when the mask
# is in front, and the bar before it runs up to it. No recording has that length, and
# a cut would hide the seam in the middle of a bar.
# Every sound is written round the end into the beginning, so the loop has no seam to
# hear: the tail of the last note rings under the first.
# The tune is ours; nothing in it is quoted.
#
# Left out on purpose: the slowing down and the stop, which are the game's
# (game/stop/carousel_music.gd plays it at the speed of the turn), and any reading of
# a score from a file: there is one tune.
import numpy as np

import clip

RATE = 48000
BEAT_S = 0.5
BEATS = 24
SEED = 182

# (beat it starts on, beats it lasts, note), in MIDI numbers. A minor.
MELODY = [
    (0, 1, 69), (1, 1, 72), (2, 1, 76),
    (3, 1.5, 77), (4.5, 0.5, 76), (5, 1, 74),
    (6, 1, 71), (7, 1, 74), (8, 1, 80),
    (9, 0.5, 76), (9.5, 0.5, 78), (10, 0.5, 80), (10.5, 0.5, 81), (11, 0.5, 83), (11.5, 0.5, 80),
    (12, 2, 81), (14, 1, 84),
    (15, 1, 81), (16, 1, 77), (17, 1, 74),
    (18, 1, 76), (19, 1, 74), (20, 1, 71),
    (21, 2.5, 69),
]
# One chord a bar: its bass and the three notes of its second and third beats.
CHORDS = [
    (45, (57, 60, 64)), (50, (57, 62, 65)), (40, (56, 59, 62)), (40, (56, 59, 64)),
    (45, (57, 60, 64)), (50, (57, 62, 65)), (40, (56, 59, 62)), (45, (57, 60, 64)),
]
# The harmonics of a pipe, and how far out of tune the two ranks of the melody have
# gone, in cents: nobody has tuned this organ in years.
PIPE = (1.0, 0.45, 0.32, 0.14, 0.1, 0.05)
WORN = (-7.0, 6.0)
ATTACK_S = 0.018
RELEASE_S = 0.09
# Beats at which the second phrase begins: the mask is in front.
HALFWAY = BEATS // 2


def seconds():
    return BEATS * BEAT_S


def _pipe(note, length, cents=0.0):
    """One pipe sounding for length seconds and dying away."""
    freq = 440.0 * 2 ** ((note - 69 + cents / 100) / 12)
    t = np.arange(int((length + RELEASE_S * 4) * RATE)) / RATE
    # The wind shakes a little, as the bellows are pumped.
    phase = 2 * np.pi * freq * t + 0.012 * freq / 6 * np.sin(2 * np.pi * 6 * t)
    tone = sum(level * np.sin(n * phase) for n, level in enumerate(PIPE, 1) if n * freq < 9000)
    rise = np.minimum(t / ATTACK_S, 1.0)
    return tone * rise * np.exp(-np.maximum(t - length, 0.0) / RELEASE_S)


def _drum(level):
    t = np.arange(int(0.45 * RATE)) / RATE
    pitch = 62 + 70 * np.exp(-t / 0.03)
    beat = np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t / 0.11)
    # The skin: what a small speaker, or the shut door, still lets through.
    return level * (beat + 0.35 * np.sin(2 * np.pi * 185 * t) * np.exp(-t / 0.05))


def _brush(rng, length, low, high):
    """Noise between low and high (Hz), dying away: the snare and the cymbal."""
    count = int(length * 5 * RATE)
    freq = np.fft.rfftfreq(count, 1 / RATE)
    spectrum = np.fft.rfft(rng.standard_normal(count)) * ((freq > low) & (freq < high))
    noise = np.fft.irfft(spectrum, count)
    t = np.arange(count) / RATE
    return noise / np.abs(noise).max() * np.exp(-t / length) * np.minimum(t / 0.002, 1.0)


def _bell(note):
    freq = 440.0 * 2 ** ((note - 69) / 12)
    t = np.arange(int(1.6 * RATE)) / RATE
    partials = ((1.0, 1.0, 0.45), (2.76, 0.5, 0.22), (5.4, 0.25, 0.1))
    return sum(level * np.sin(2 * np.pi * freq * k * t) * np.exp(-t / fall) for k, level, fall in partials)


def make():
    """One turn of the carousel, mono, at the level of every other cut (clip.py)."""
    total = int(round(seconds() * RATE))
    out = np.zeros(total)
    rng = np.random.default_rng(SEED)

    def put(sound, beat, level):
        start = int(round(beat * BEAT_S * RATE))
        np.add.at(out, (start + np.arange(len(sound))) % total, sound * level)

    for beat, length, note in MELODY:
        for cents in WORN:
            put(_pipe(note, length * BEAT_S * 0.86, cents), beat, 0.26)
        put(_pipe(note + 12, length * BEAT_S * 0.86, 3.0), beat, 0.07)
    for bar, (bass, chord) in enumerate(CHORDS):
        first = bar * 3
        put(_pipe(bass, BEAT_S * 0.8), first, 0.3)
        put(_pipe(bass + 12, BEAT_S * 0.8, -5.0), first, 0.26)
        put(_drum(1.0 if first in (0, HALFWAY) else 0.75), first, 0.8)
        for beat in (first + 1, first + 2):
            for note in chord:
                put(_pipe(note, BEAT_S * 0.42, 4.0), beat, 0.12)
            put(_brush(rng, 0.03, 900, 6000), beat, 0.16)
    # The run up to the second phrase, and the phrase.
    for step in range(6):
        put(_brush(rng, 0.03, 900, 6000), HALFWAY - 3 + step * 0.5, 0.1 + 0.03 * step)
    put(_brush(rng, 0.35, 2500, 11000), HALFWAY, 0.28)
    put(_bell(93), HALFWAY, 0.22)
    put(_bell(81), HALFWAY, 0.2)
    gain = min(10 ** ((clip.TARGET_DB - clip.loudness(out, RATE)) / 20), 10 ** (clip.PEAK_DB / 20) / np.abs(out).max())
    return (out * gain)[:, None]
