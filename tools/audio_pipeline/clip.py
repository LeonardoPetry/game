# Cuts the one-shot sounds (card #138) out of a bank original: a knock, a step, a
# thunder. What repeats goes through loop.py instead.
#
# Why it exists: the originals come with silence before the hit, at levels 40 dB
# apart, and the walks as one long take, when the game needs each step alone.
# Every cut leaves here at one level, so the volume in the game (game/sound/
# game_sounds.gd) says how loud a thing is, and not how it was recorded.
# One channel: the game places most of these in the cabin's space.
import numpy as np

# The loudest 50 ms of every cut, unless its peak gets in the way first.
TARGET_DB = -14.0
PEAK_DB = -1.0
WINDOW_S = 0.05
FADE_IN_S = 0.003
# A take starts this long before its hit, which is the first window within
# ATTACK_DB of the loudest: with more, it takes the scuff before a foot lands.
LEAD_S = 0.01
ATTACK_S = 0.005
ATTACK_DB = 6.0
FADE_OUT_S = 0.05


def loudness(mono, rate):
    """The level of the loudest WINDOW_S of the sound, in dBFS RMS."""
    window = int(rate * WINDOW_S)
    padded = np.pad(mono, (0, -len(mono) % window))
    power = np.mean(padded.reshape(-1, window) ** 2, axis=1).max()
    return 10 * np.log10(power + 1e-20)


def attack(samples, rate, near, length):
    """Where a take of the hit found in the length seconds from near starts, so
    every take sounds as soon as it plays: a step late by a few hundredths in one
    take and not in the next breaks the rhythm of the walk."""
    window = int(rate * ATTACK_S)
    first = int(round(near * rate))
    mono = samples[first : first + int(round(length * rate))].mean(axis=1)
    count = len(mono) // window
    if near < 0 or count == 0:
        raise ValueError("corte em %.2f s fora do som, que tem %.2f s" % (near, len(samples) / rate))
    level = 10 * np.log10(np.mean(mono[: count * window].reshape(count, window) ** 2, axis=1) + 1e-20)
    hit = int(np.argmax(level > level.max() - ATTACK_DB))
    return max(0.0, near + hit * window / rate - LEAD_S)


def dull(samples, rate, cutoff):
    """The sound without its highs, 12 dB less for each octave above cutoff (Hz):
    a gloved hand out of a bare one (card #154). Before the level is set, so what
    the shut door lets through comes out louder."""
    if not 0 < cutoff < rate / 2:
        raise ValueError("--dull de %g Hz fora de 0 a %g Hz" % (cutoff, rate / 2))
    freq = np.fft.rfftfreq(len(samples), 1 / rate)
    gain = 1 / np.sqrt(1 + (freq / cutoff) ** 4)
    return np.fft.irfft(np.fft.rfft(samples, axis=0) * gain[:, None], len(samples), axis=0)


def make(samples, rate, start, end):
    """The sound from start to end (seconds), mono, faded and at TARGET_DB."""
    first, last = int(round(start * rate)), int(round(end * rate))
    if not 0 <= first < last or last > len(samples):
        raise ValueError(
            "corte de %.2f a %.2f s fora do som, que tem %.2f s" % (start, end, len(samples) / rate)
        )
    piece = samples[first:last].mean(axis=1)
    peak = np.abs(piece).max()
    if peak < 1e-5:
        raise ValueError("só há silêncio de %.2f a %.2f s" % (start, end))
    gain = min(10 ** ((TARGET_DB - loudness(piece, rate)) / 20), 10 ** (PEAK_DB / 20) / peak)
    piece = piece * gain
    fade_in, fade_out = (min(len(piece), int(s * rate)) for s in (FADE_IN_S, FADE_OUT_S))
    piece[:fade_in] *= np.linspace(0.0, 1.0, fade_in)
    piece[len(piece) - fade_out :] *= np.linspace(1.0, 0.0, fade_out)
    return piece[:, None]
