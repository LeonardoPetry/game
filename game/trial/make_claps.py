# The Apresentador's applause (card #153), made from noise until there is a real
# take of gloved hands (card #154): a clap is a short burst with a hollow between
# the palms, and the open road answers it a moment later. Numpy only, from the
# repo's root:  python game/trial/make_claps.py
import wave

import numpy as np

RATE = 44100
rng = np.random.default_rng(153)


def band(noise, low, high):
    """The noise between two frequencies, with soft edges."""
    spectrum = np.fft.rfft(noise)
    hz = np.fft.rfftfreq(len(noise), 1 / RATE)
    spectrum *= 1 / (1 + (low / np.maximum(hz, 1)) ** 4) / (1 + (hz / high) ** 4)
    return np.fft.irfft(spectrum, len(noise))


for take in range(1, 6):
    t = np.arange(int(RATE * 0.9)) / RATE
    hollow = rng.uniform(620, 820)
    # The palms do not meet all at once: a few contacts in some 12 ms.
    hit = np.zeros_like(t)
    for at, k in zip([0, *np.sort(rng.uniform(0.002, 0.012, 3))], [1, 0.7, 0.5, 0.35]):
        since = np.maximum(t - at, 0)
        hit += k * (t >= at) * np.exp(-since / 0.007)
    clap = band(rng.standard_normal(len(t)), 500, 3800) * hit
    clap /= np.abs(clap).max()
    clap += 0.55 * np.exp(-t / 0.018) * np.sin(2 * np.pi * hollow * t)
    clap += 0.35 * np.exp(-t / 0.03) * np.sin(2 * np.pi * 190 * t)
    # What the road gives back: two slaps and a tail.
    out = clap.copy()
    for late, k in [(0.083, 0.2), (0.151, 0.11)]:
        n = int(late * RATE)
        out[n:] += k * band(clap, 200, 1500)[:-n]
    out += 0.05 * band(rng.standard_normal(len(t)), 300, 1600) * np.exp(-t / 0.16) * (1 - np.exp(-t / 0.02)) / 0.3
    out *= np.minimum(1, (t[-1] - t) / 0.1)
    out *= 0.89 / np.abs(out).max()
    with wave.open(f"assets/audio/trial/clap_{take}.wav", "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((out * 32767).astype("<i2").tobytes())
