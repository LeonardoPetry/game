# Command line of the audio pipeline (card #38). Run from the repo root:
#
#   python tools/audio_pipeline loop <original> <saida.wav>
#                                    [--start S] [--end S] [--crossfade S] [--rate HZ]
#   python tools/audio_pipeline clip <original> <saida.wav> --start S --end S [--dull HZ]
#   python tools/audio_pipeline clip <original> <saida.wav> --at S,S,... --length S [--dull HZ]
#   python tools/audio_pipeline phrase <original> <saida.wav> --start S --end S [--fade S]
#   python tools/audio_pipeline syllables <bruto> <pasta> [--start S] [--end S]
#                                         [--first-take N] [--rate HZ] [--whisper]
#   python tools/audio_pipeline murmur <pasta> <saida.wav> --pitch HZ --formant R
#                                      --melody SEMITONS --drift VEZES --breath 0..1
#                                      [--slow R] [--seconds S] [--seed N]
#   python tools/audio_pipeline voice <quem> <saida.wav> [--originais PASTA]
#                                     [--slow R] [--seconds S]
#   python tools/audio_pipeline organ <saida.wav>
#   python tools/audio_pipeline foley <nome> <saida.wav> [--originais PASTA]
#
# loop: cuts the original from --start to --end (seconds), brings it down to
#       --rate (48000 by default) and folds the end over the start with a
#       crossfade of --crossfade seconds (2 by default), so Godot can repeat
#       it without a click. Writes 16-bit WAV and prints its length.
# clip: cuts a sound that plays once (card #138, clip.py), mono and at one level.
#       With --at, one take of --length seconds from the first hit after each
#       start, written as
#       <saida>_1.wav, <saida>_2.wav...; if one is refused, none is written.
# phrase: cuts a phrase of music (card #186, phrase.py), stereo and at its own
#       level, dying away over the last --fade seconds (2 by default).
# syllables: cuts the spoken syllables of a raw take of som/silabas (card #46)
#       between --start and --end, one mono WAV per syllable at --rate (24000
#       by default: the voice goes through the door's low-pass), named
#       <sílaba>_<n> from --first-take on. Writes nothing unless the take has
#       the script's 90 syllables. With --whisper the stretch is the whispered
#       list: any count, named whisper_<n> from --first-take on. Refuses to
#       write over a file already in the folder.
# murmur: joins the soft syllables of a folder into the voice of a character, one
#       sound without pauses, made to repeat (card #111, murmur.py; out of the
#       game since card #149).
#       Refuses to write over a file.
# voice: makes the voice of a character (lamplighter, mother, bride, courier, ticket_seller, gravedigger, masked_boy)
#       from a bank recording of som/vozes, by the recipe in bank_voice.py
#       (card #149). --slow tries another pace. Refuses to write over a file.
# organ: writes the carousel's music (card #182, organ.py), one turn long.
# foley: builds a sound out of several originals of som/efeitos (card #182), by its
#       recipe in foley.py: floor_opens, eats, curtain_falls... Neither takes a level
#       or a pace: those are the game's.
#
# Left out on purpose: writing into assets/audio/ by itself. Which original
# becomes a game sound is a decision of the two (som/registro.csv, "situacao"),
# so the output path is always given by whoever runs it.
import argparse
import functools
import os
import sys

import bank_voice
import clip
import foley
import loop
import murmur
import organ
import phrase
import syllables


def main(argv):
    # The messages are Portuguese: on Windows the console's code page would turn
    # "sílabas" into garbage in Git Bash, which reads UTF-8.
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(prog="python tools/audio_pipeline")
    sub = parser.add_subparsers(dest="command", required=True)
    cmd = sub.add_parser("loop", help="cut, downsample and crossfade into a loop")
    cmd.add_argument("original")
    cmd.add_argument("saida")
    cmd.add_argument("--start", type=float, default=0.0)
    cmd.add_argument("--end", type=float, default=None)
    cmd.add_argument("--crossfade", type=float, default=2.0)
    cmd.add_argument("--rate", type=int, default=48000)
    cmd = sub.add_parser("clip", help="cut a sound that plays once")
    cmd.add_argument("original")
    cmd.add_argument("saida")
    cmd.add_argument("--start", type=float)
    cmd.add_argument("--end", type=float)
    cmd.add_argument("--at", type=lambda text: [float(s) for s in text.split(",")])
    cmd.add_argument("--length", type=float)
    cmd.add_argument("--dull", type=float)
    cmd = sub.add_parser("phrase", help="cut a phrase of music that plays once")
    cmd.add_argument("original")
    cmd.add_argument("saida")
    cmd.add_argument("--start", type=float, required=True)
    cmd.add_argument("--end", type=float, required=True)
    cmd.add_argument("--fade", type=float, default=2.0)
    cmd = sub.add_parser("syllables", help="cut a raw take into one file per syllable")
    cmd.add_argument("original")
    cmd.add_argument("pasta")
    cmd.add_argument("--start", type=float, default=0.0)
    cmd.add_argument("--end", type=float, default=None)
    cmd.add_argument("--first-take", type=int, default=1)
    cmd.add_argument("--rate", type=int, default=24000)
    cmd.add_argument("--whisper", action="store_true")
    cmd = sub.add_parser("murmur", help="join a folder of syllables into a character's voice")
    cmd.add_argument("pasta")
    cmd.add_argument("saida")
    for name in ("--pitch", "--formant", "--melody", "--drift", "--breath"):
        cmd.add_argument(name, type=float, required=True)
    cmd.add_argument("--slow", type=float, default=1.3)
    cmd.add_argument("--seconds", type=float, default=16.0)
    cmd.add_argument("--seed", type=int, default=1)
    cmd = sub.add_parser("voice", help="make a character's voice from a bank recording")
    cmd.add_argument("quem", choices=sorted(bank_voice.VOICES))
    cmd.add_argument("saida")
    cmd.add_argument("--originais", default=os.path.join("som", "vozes"))
    cmd.add_argument("--slow", type=float)
    cmd.add_argument("--seconds", type=float, default=16.0)
    cmd = sub.add_parser("organ", help="write the carousel's music")
    cmd.add_argument("saida")
    cmd = sub.add_parser("foley", help="build a sound out of several originals")
    cmd.add_argument("nome", choices=sorted(foley.RECIPES))
    cmd.add_argument("saida")
    cmd.add_argument("--originais", default=os.path.join("som", "efeitos"))
    args = parser.parse_args(argv)
    if args.command == "clip":
        whole = args.start is not None and args.end is not None
        takes = args.at is not None and args.length is not None
        if whole == takes:
            parser.error("clip pede --start e --end, ou --at e --length")
        return _clip(args)
    if args.command == "syllables":
        return _syllables(args)
    if args.command == "murmur":
        return _murmur(args)
    if args.command == "voice":
        return _voice(args)
    if args.command in ("organ", "foley"):
        return _built(args)

    try:
        samples, rate = loop.read_audio(args.original)
        if args.command == "phrase":
            samples = phrase.make(samples, rate, args.start, args.end, args.fade)
        else:
            samples = loop.trim(samples, rate, args.start, args.end)
            samples, rate = loop.decimate(samples, rate, args.rate)
            samples = loop.make_loop(samples, rate, args.crossfade)
    except ValueError as err:
        print("erro: %s" % err, file=sys.stderr)
        return 1
    folder = os.path.dirname(args.saida)
    if folder:
        os.makedirs(folder, exist_ok=True)
    loop.write_wav(args.saida, samples, rate)
    print("%s: %.2f s, %d Hz, %d canais" % (args.saida, len(samples) / rate, rate, samples.shape[1]))
    return 0


def _clip(args):
    if args.at is None:
        cuts = {args.saida: (args.start, args.end)}
    else:
        stem, extension = os.path.splitext(args.saida)
        cuts = {"%s_%d%s" % (stem, n, extension): at for n, at in enumerate(args.at, 1)}
    try:
        samples, rate = loop.read_audio(args.original)
        if args.dull is not None:
            samples = clip.dull(samples, rate, args.dull)
        if args.at is not None:
            starts = {path: clip.attack(samples, rate, at, args.length) for path, at in cuts.items()}
            cuts = {path: (start, start + args.length) for path, start in starts.items()}
        made = {path: clip.make(samples, rate, start, end) for path, (start, end) in cuts.items()}
    except ValueError as err:
        print("erro: %s" % err, file=sys.stderr)
        return 1
    folder = os.path.dirname(args.saida)
    if folder:
        os.makedirs(folder, exist_ok=True)
    for path, piece in made.items():
        loop.write_wav(path, piece, rate)
        print("%s: %.2f s, %d Hz" % (path, len(piece) / rate, rate))
    return 0


def _syllables(args):
    # Everything is cut before anything is written: a take off the script
    # leaves the folder as it was.
    try:
        mono, rate = syllables.read_audio(args.original)
        mono, rate = loop.decimate(mono[:, None], rate, args.rate)
        mono = loop.trim(mono, rate, args.start, args.end)[:, 0]
        found = syllables.find_segments(mono, rate)
        if args.whisper:
            names = syllables.whisper_names(len(found), args.first_take)
        else:
            names = syllables.names(len(found), args.first_take)
    except ValueError as err:
        print("erro: %s" % err, file=sys.stderr)
        return 1
    # Never on top of a cut already there: a second take with the wrong
    # --first-take would replace the first one's, and a re-cut that finds fewer
    # whispers would leave the old tail for the bank to list.
    there = [name + ".wav" for name in names if os.path.exists(os.path.join(args.pasta, name + ".wav"))]
    if there:
        print("erro: %s já tem %s: apague o corte antigo ou mude --first-take"
              % (args.pasta, ", ".join(there[:3]) + (" e mais %d" % (len(there) - 3) if len(there) > 3 else "")),
              file=sys.stderr)
        return 1
    os.makedirs(args.pasta, exist_ok=True)
    for name, (start, end) in zip(names, found):
        piece = syllables.normalize(syllables.cut(mono, rate, start, end))
        loop.write_wav(os.path.join(args.pasta, name + ".wav"), piece[:, None], rate)
    print("%d %s em %s, %d Hz" % (len(names), "sussurros" if args.whisper else "sílabas", args.pasta, rate))
    return 0


def _murmur(args):
    if os.path.exists(args.saida):
        print("erro: %s já existe: apague antes de gerar de novo" % args.saida, file=sys.stderr)
        return 1
    voice = murmur.Voice(args.pitch, args.formant, args.melody, args.drift, args.breath, args.slow)
    try:
        sung, whispers, rate = murmur.read_folder(args.pasta)
        samples = murmur.make(sung, whispers, rate, voice, args.seconds, args.seed)
    except ValueError as err:
        print("erro: %s" % err, file=sys.stderr)
        return 1
    folder = os.path.dirname(args.saida)
    if folder:
        os.makedirs(folder, exist_ok=True)
    loop.write_wav(args.saida, samples[:, None], rate)
    print("%s: %.1f s, tom médio %.0f Hz" % (args.saida, len(samples) / rate, murmur.middle_pitch(samples, rate)))
    return 0


def _voice(args):
    if os.path.exists(args.saida):
        print("erro: %s já existe: apague antes de gerar de novo" % args.saida, file=sys.stderr)
        return 1
    voice = bank_voice.VOICES[args.quem]
    if args.slow is not None:
        voice = voice._replace(slow=args.slow)
    try:
        samples, rate = loop.read_audio(os.path.join(args.originais, voice.original))
        out = bank_voice.make(samples.mean(axis=1), rate, voice, args.seconds)
    except (OSError, ValueError) as err:
        print("erro: %s" % err, file=sys.stderr)
        return 1
    folder = os.path.dirname(args.saida)
    if folder:
        os.makedirs(folder, exist_ok=True)
    loop.write_wav(args.saida, out[:, None], bank_voice.RATE)
    print("%s: %.1f s, %.1f vezes mais lenta" % (args.saida, len(out) / bank_voice.RATE, voice.slow))
    return 0


def _built(args):
    try:
        if args.command == "organ":
            samples, rate = organ.make(), organ.RATE
        else:
            read = functools.lru_cache(maxsize=None)(lambda name: loop.read_audio(os.path.join(args.originais, name)))
            samples, rate = foley.make(foley.RECIPES[args.nome], read), foley.RATE
    except (OSError, ValueError) as err:
        print("erro: %s" % err, file=sys.stderr)
        return 1
    folder = os.path.dirname(args.saida)
    if folder:
        os.makedirs(folder, exist_ok=True)
    loop.write_wav(args.saida, samples, rate)
    print("%s: %.2f s, %d Hz" % (args.saida, len(samples) / rate, rate))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
