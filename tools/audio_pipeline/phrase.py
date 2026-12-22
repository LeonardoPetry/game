# Cuts a phrase of music out of a bank original (card #186): the piano of the
# road comes in phrases, with silence between them.
#
# Why it exists: clip.py makes every cut mono, brings it to one level and ends it
# in 50 ms. Music needs the opposite: both channels, the loud and the soft
# phrases as far apart as they were played, and a last note that dies away.
# Left out on purpose: finding where a phrase ends. It is chosen by ear and by
# the level, and written down in creditos/sons.csv.
import numpy as np

# Enough not to click, and short enough to keep the first note's attack.
FADE_IN_S = 0.02


def make(samples, rate, start, end, fade_out):
    """The sound from start to end (seconds), at its own level, dying away over
    the last fade_out seconds."""
    first, last = int(round(start * rate)), int(round(end * rate))
    if not 0 <= first < last or last > len(samples):
        raise ValueError(
            "corte de %.2f a %.2f s fora do som, que tem %.2f s" % (start, end, len(samples) / rate)
        )
    rise, fall = int(round(FADE_IN_S * rate)), int(round(fade_out * rate))
    if fall <= 0 or rise + fall > last - first:
        raise ValueError("fade de %g s não cabe num corte de %.2f s" % (fade_out, end - start))
    piece = samples[first:last].copy()
    piece[:rise] *= np.linspace(0.0, 1.0, rise, endpoint=False)[:, None]
    piece[-fall:] *= (np.cos(np.linspace(0.0, np.pi, fall)) * 0.5 + 0.5)[:, None]
    return piece
