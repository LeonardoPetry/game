# Cuts the voices' syllables (card #46) out of a raw take of som/silabas
# (card #37), one file per syllable, and writes the bank the game draws them
# from.
#
# Why it exists: each take is one long file with the 30 syllables of the
# script, three times each, a pause between them. The game needs them apart,
# at one level (two microphones, takes 7 dB apart in peak), and named, so a
# take recorded again replaces the same files.
#
# The pauses of the takes are digital silence (som/silabas/LEIAME.md), so a
# syllable is found by its energy alone; the count must match the script, or
# every name after a missed one would be wrong, so a wrong count stops the cut.
# Reads WAV with the standard library and the m4a of the Windows recorder with
# PyAV, imported only for it. Left out on purpose: the whispers (the second
# part of each take), which only the low sanity uses, outside the prototype
# (docs/prototipo.md).
import numpy as np

import loop

# The script of the takes, in order (som/silabas/LEIAME.md).
SCRIPT = (
    "ma", "mo", "mu", "me", "na", "no", "nu", "ne", "la", "lo", "lu", "le",
    "ha", "ho", "hu", "he", "ba", "bo", "da", "do", "ga", "go", "ka", "ko",
    "ta", "to", "sa", "sho", "fa", "fu",
)
REPEATS = 3
SCRIPT_COUNT = len(SCRIPT) * REPEATS

# Found on the three takes: every spoken syllable is above -45 dBFS in 10 ms
# windows, the silence is far below, and no syllable dips longer than 0.12 s.
THRESHOLD_DB = -45.0
WINDOW_S = 0.01
BRIDGE_S = 0.12
MIN_SYLLABLE_S = 0.05
# The window finds the onset late by up to one window, and a plosive's burst
# sits right there: the cut opens a little before and closes after the tail.
PAD_BEFORE_S = 0.02
PAD_AFTER_S = 0.03
FADE_IN_S = 0.005
FADE_OUT_S = 0.03
# One level for every syllable, whoever recorded it; the voice's volume lives
# in its VoiceDef, in decibels.
TARGET_RMS_DB = -20.0
PEAK_DB = -1.0


def read_audio(path):
    """Returns (mono samples as float64 in [-1, 1], rate). The takes are mono,
    even the m4a ones recorded in two equal channels: the first one is used."""
    if path.lower().endswith(".wav"):
        samples, rate = loop.read_wav(path)
        return samples[:, 0], rate
    import av  # only the m4a takes need it

    with av.open(path) as container:
        stream = container.streams.audio[0]
        rate = stream.codec_context.sample_rate
        parts = []
        for frame in container.decode(stream):
            data = frame.to_ndarray()
            if frame.format.is_planar:
                channel = data[0]
            else:
                channel = data.reshape(-1, len(frame.layout.channels))[:, 0]
            if channel.dtype.kind == "i":
                channel = channel.astype(np.float64) / float(np.iinfo(channel.dtype).max + 1)
            parts.append(channel.astype(np.float64))
    return np.concatenate(parts), rate


def find_segments(mono, rate):
    """Returns [(start, end)] in seconds of every syllable in the samples."""
    window = int(rate * WINDOW_S)
    count = len(mono) // window
    frames = mono[: count * window].reshape(count, window)
    level = 10 * np.log10(np.mean(frames ** 2, axis=1) + 1e-12)
    loud = level > THRESHOLD_DB
    bridge = int(round(BRIDGE_S / WINDOW_S))
    found = []
    i = 0
    while i < count:
        if not loud[i]:
            i += 1
            continue
        end = i
        while end < count and (loud[end] or loud[end : end + bridge].any()):
            end += 1
        # Seconds from the window's own length in samples: 10 ms is not a whole
        # number of them at every rate (220.5 at 22050 Hz), and counting each
        # window as 10 ms drifted the cuts off their syllables.
        if (end - i) * window / rate >= MIN_SYLLABLE_S:
            found.append((i * window / rate, end * window / rate))
        i = end
    return found


def cut(mono, rate, start, end):
    """The syllable from start to end (seconds), with margins and fades."""
    first = max(0, int((start - PAD_BEFORE_S) * rate))
    last = min(len(mono), int((end + PAD_AFTER_S) * rate))
    piece = mono[first:last].copy()
    fade_in = min(len(piece), int(FADE_IN_S * rate))
    fade_out = min(len(piece), int(FADE_OUT_S * rate))
    piece[:fade_in] *= np.linspace(0.0, 1.0, fade_in)
    piece[len(piece) - fade_out :] *= np.linspace(1.0, 0.0, fade_out)
    return piece


def normalize(piece):
    """Scales the syllable to TARGET_RMS_DB, unless that pushes a peak past
    PEAK_DB: then the peak decides."""
    rms = np.sqrt(np.mean(piece ** 2))
    peak = np.max(np.abs(piece))
    if rms == 0.0:
        return piece
    gain = min(10 ** (TARGET_RMS_DB / 20) / rms, 10 ** (PEAK_DB / 20) / peak)
    return piece * gain


def names(count, first_take):
    """File names (without extension) of count syllables in script order:
    ma_<first_take>, ma_<first_take + 1>, ma_<first_take + 2>, mo_<first_take>..."""
    if count != SCRIPT_COUNT:
        raise ValueError(
            "achei %d sílabas, o roteiro tem %d (%d x %d): confira --start e --end"
            % (count, SCRIPT_COUNT, len(SCRIPT), REPEATS)
        )
    return ["%s_%d" % (syllable, first_take + n) for syllable in SCRIPT for n in range(REPEATS)]


def whisper_names(count, first):
    """File names of count whispered syllables: whisper_<first>, whisper_<first + 1>...
    Whispers follow no count: some are too faint for the level to part, and a
    voice draws them at random, so whatever the cut finds is kept."""
    if count < 1:
        raise ValueError("nenhum sussurro entre --start e --end")
    return ["whisper_%d" % (first + n) for n in range(count)]


def bank_tres(bank_id, game_paths, whisper_paths=()):
    """The text of a SyllableBankDef (.tres) listing the syllables, and the
    whispers apart, by path. Godot fills in the uids the next time the editor
    saves it; a path is enough to load it."""
    every = list(game_paths) + list(whisper_paths)
    lines = [
        '[gd_resource type="Resource" script_class="SyllableBankDef" load_steps=%d format=3]' % (len(every) + 2),
        "",
        '[ext_resource type="Script" path="res://content/defs/syllable_bank_def.gd" id="1"]',
    ]
    for n, path in enumerate(every, start=2):
        lines.append('[ext_resource type="AudioStream" path="%s" id="%d"]' % (path, n))

    def refs(first, count):
        return ", ".join('ExtResource("%d")' % n for n in range(first, first + count))

    lines += [
        "",
        "[resource]",
        'script = ExtResource("1")',
        'id = &"%s"' % bank_id,
        "syllables = Array[AudioStream]([%s])" % refs(2, len(game_paths)),
    ]
    if whisper_paths:
        lines.append("whispers = Array[AudioStream]([%s])" % refs(2 + len(game_paths), len(whisper_paths)))
    lines.append("")
    return "\n".join(lines)
