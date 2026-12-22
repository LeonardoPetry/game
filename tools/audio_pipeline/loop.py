# Turns a bank original (som/) into a seamless loop the game plays (card #38).
#
# Why it exists: a recording cut at any point clicks when it repeats, and the
# bank files come at rates and depths the game does not need (the wind is
# 96 kHz / 24 bits). Godot loops a WAV by itself, so the seam has to be inside
# the file: the end is crossfaded into the start.
#
# The standard library and numpy, and PyAV only for an original that is not WAV. Left out on purpose: loudness
# normalization. The levels of the mix were chosen by ear on the originals'
# previews (card #38), so the file keeps the original level and the volume
# lives in the scene, in decibels.
import wave

import numpy as np

# Taps of the low-pass that runs before dropping samples. With a Blackman
# window, 255 taps at 96 kHz give a transition of about 2 kHz and more than
# 70 dB of rejection, enough to keep the band above 24 kHz from folding back.
TAPS = 255


def read_wav(path):
    """Returns (samples as float64 in [-1, 1], shape (frames, channels), rate)."""
    with wave.open(path, "rb") as w:
        channels, width, rate = w.getnchannels(), w.getsampwidth(), w.getframerate()
        raw = w.readframes(w.getnframes())
    if width == 2:
        data = np.frombuffer(raw, dtype="<i2").astype(np.float64) / 32768.0
    elif width == 3:
        b = np.frombuffer(raw, dtype=np.uint8).reshape(-1, 3).astype(np.int32)
        ints = b[:, 0] | (b[:, 1] << 8) | (b[:, 2] << 16)
        ints = np.where(ints >= 1 << 23, ints - (1 << 24), ints)
        data = ints.astype(np.float64) / float(1 << 23)
    else:
        raise ValueError("%s: %d-bit PCM is not supported" % (path, width * 8))
    return data.reshape(-1, channels), rate


def read_audio(path):
    """read_wav for any format: what is not WAV is read by PyAV, imported only
    for it. The bank's MP3 previews need it (card #138)."""
    if path.lower().endswith(".wav"):
        return read_wav(path)
    import av

    with av.open(path) as container:
        rate = container.streams.audio[0].codec_context.sample_rate
        to_planes = av.AudioResampler(format="fltp")
        parts = [
            plane.to_ndarray().T.astype(np.float64)
            for frame in container.decode(audio=0)
            for plane in to_planes.resample(frame)
        ]
    if not parts:
        raise ValueError("%s: nenhum som dentro" % path)
    return np.concatenate(parts), rate


def write_wav(path, samples, rate):
    """Writes 16-bit PCM; values outside [-1, 1] are clipped, never wrapped."""
    ints = np.clip(np.round(samples * 32767.0), -32768, 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(samples.shape[1])
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(ints.tobytes())


def decimate(samples, rate, max_rate):
    """Brings the rate down to max_rate by a whole factor, filtering first.

    A rate at or under max_rate is returned untouched. A rate that is not a
    whole multiple raises: a fractional resampler is not worth writing while
    every original so far is 44.1, 48 or 96 kHz.
    """
    if rate <= max_rate:
        return samples, rate
    if rate % max_rate:
        raise ValueError("%d Hz is not a whole multiple of %d Hz" % (rate, max_rate))
    factor = rate // max_rate
    # Cut a little under the new Nyquist, so the transition band ends before it.
    cutoff = 0.45 / factor
    n = np.arange(TAPS) - (TAPS - 1) / 2
    kernel = 2 * cutoff * np.sinc(2 * cutoff * n) * np.blackman(TAPS)
    kernel /= kernel.sum()
    # FFT convolution: the 80 s wind at 96 kHz is 7.7 million samples per
    # channel, too slow for np.convolve.
    size = 1 << int(np.ceil(np.log2(len(samples) + TAPS - 1)))
    spectrum = np.fft.rfft(kernel, size)
    out = np.empty_like(samples)
    half = (TAPS - 1) // 2
    for ch in range(samples.shape[1]):
        full = np.fft.irfft(np.fft.rfft(samples[:, ch], size) * spectrum, size)
        out[:, ch] = full[half : half + len(samples)]
    return out[::factor], max_rate


def trim(samples, rate, start_seconds, end_seconds):
    start = int(round(start_seconds * rate))
    end = None if end_seconds is None else int(round(end_seconds * rate))
    return samples[start:end]


def make_loop(samples, rate, crossfade_seconds):
    """Folds the last crossfade_seconds over the first ones.

    The result is crossfade_seconds shorter. It starts on the sample that came
    after its own last sample in the original, so the repeat is continuous,
    and the fade then hands over to the original start. Equal-power curves
    (sine and cosine), because ambience is noise-like: two uncorrelated signals
    summed with linear fades would dip in the middle of the seam.
    """
    fade = int(round(crossfade_seconds * rate))
    if fade * 2 > len(samples):
        raise ValueError(
            "crossfade of %.2f s is longer than half the sound (%.2f s)"
            % (crossfade_seconds, len(samples) / rate)
        )
    body = samples[: len(samples) - fade].copy()
    if fade == 0:
        return body
    angle = (np.arange(fade) / fade * (np.pi / 2))[:, None]
    tail = samples[len(samples) - fade :]
    body[:fade] = samples[:fade] * np.sin(angle) + tail * np.cos(angle)
    return body
