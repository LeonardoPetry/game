# Command line of the audio pipeline (card #38). Run from the repo root:
#
#   python tools/audio_pipeline loop <original.wav> <saida.wav>
#                                    [--start S] [--end S] [--crossfade S] [--rate HZ]
#   python tools/audio_pipeline syllables <bruto> <pasta> [--start S] [--end S]
#                                         [--first-take N] [--rate HZ] [--whisper]
#   python tools/audio_pipeline bank <pasta> <saida.tres> --id syllables.<nome>
#
# loop: cuts the original from --start to --end (seconds), brings it down to
#       --rate (48000 by default) and folds the end over the start with a
#       crossfade of --crossfade seconds (2 by default), so Godot can repeat
#       it without a click. Writes 16-bit WAV and prints its length.
# syllables: cuts the spoken syllables of a raw take of som/silabas (card #46)
#       between --start and --end, one mono WAV per syllable at --rate (24000
#       by default: the voice goes through the door's low-pass), named
#       <sílaba>_<n> from --first-take on. Writes nothing unless the take has
#       the script's 90 syllables. With --whisper the stretch is the whispered
#       list: any count, named whisper_<n> from --first-take on. Refuses to
#       write over a file already in the folder.
# bank: writes the SyllableBankDef that lists the WAVs of a folder by their
#       res:// path, which is the folder's path from where it runs (the repo
#       root); the whisper_* files go in a list of their own.
#
# Left out on purpose: writing into assets/audio/ by itself. Which original
# becomes a game sound is a decision of the two (som/registro.csv, "situacao"),
# so the output path is always given by whoever runs it.
import argparse
import os
import sys

import loop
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
    cmd = sub.add_parser("syllables", help="cut a raw take into one file per syllable")
    cmd.add_argument("original")
    cmd.add_argument("pasta")
    cmd.add_argument("--start", type=float, default=0.0)
    cmd.add_argument("--end", type=float, default=None)
    cmd.add_argument("--first-take", type=int, default=1)
    cmd.add_argument("--rate", type=int, default=24000)
    cmd.add_argument("--whisper", action="store_true")
    cmd = sub.add_parser("bank", help="write the SyllableBankDef of a folder of syllables")
    cmd.add_argument("pasta")
    cmd.add_argument("saida")
    cmd.add_argument("--id", required=True)
    args = parser.parse_args(argv)
    if args.command == "syllables":
        return _syllables(args)
    if args.command == "bank":
        return _bank(args)

    try:
        samples, rate = loop.read_wav(args.original)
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


def _bank(args):
    folder = os.path.relpath(args.pasta).replace(os.sep, "/")
    if folder.startswith(".."):
        print("erro: %s fica fora da pasta de onde o comando roda (a raiz do repo)" % args.pasta, file=sys.stderr)
        return 1
    files = sorted(name for name in os.listdir(args.pasta) if name.lower().endswith(".wav"))
    if not files:
        print("erro: nenhum .wav em %s" % args.pasta, file=sys.stderr)
        return 1
    paths = ["res://%s/%s" % (folder, name) for name in files if not name.startswith("whisper_")]
    whispers = ["res://%s/%s" % (folder, name) for name in files if name.startswith("whisper_")]
    out_folder = os.path.dirname(args.saida)
    if out_folder:
        os.makedirs(out_folder, exist_ok=True)
    with open(args.saida, "w", encoding="utf-8", newline="\n") as f:
        f.write(syllables.bank_tres(args.id, paths, whispers))
    print("%s: %d sílabas e %d sussurros" % (args.saida, len(paths), len(whispers)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
