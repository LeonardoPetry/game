# Command line of the audio pipeline (card #38). Run from the repo root:
#
#   python tools/audio_pipeline loop <original.wav> <saida.wav>
#                                    [--start S] [--end S] [--crossfade S] [--rate HZ]
#
# loop: cuts the original from --start to --end (seconds), brings it down to
#       --rate (48000 by default) and folds the end over the start with a
#       crossfade of --crossfade seconds (2 by default), so Godot can repeat
#       it without a click. Writes 16-bit WAV and prints its length.
#
# Left out on purpose: writing into assets/audio/ by itself. Which original
# becomes a game sound is a decision of the two (som/registro.csv, "situacao"),
# so the output path is always given by whoever runs it.
import argparse
import os
import sys

import loop


def main(argv):
    parser = argparse.ArgumentParser(prog="python tools/audio_pipeline")
    sub = parser.add_subparsers(dest="command", required=True)
    cmd = sub.add_parser("loop", help="cut, downsample and crossfade into a loop")
    cmd.add_argument("original")
    cmd.add_argument("saida")
    cmd.add_argument("--start", type=float, default=0.0)
    cmd.add_argument("--end", type=float, default=None)
    cmd.add_argument("--crossfade", type=float, default=2.0)
    cmd.add_argument("--rate", type=int, default=48000)
    args = parser.parse_args(argv)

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


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
