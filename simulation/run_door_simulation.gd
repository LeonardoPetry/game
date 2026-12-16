# The long batch of the simulator, run by hand (docs/arquitetura.md, section
# 14; the gate runs the short one through tests/simulation/):
#   "$G" --headless --path . -s simulation/run_door_simulation.gd -- --runs=10000 --seed=1
# Exits with 1 when the catalog has errors, when a run breaks N or M, or when
# the batch never drew an impostor or a human, so a script can rely on it.
# Left out on purpose: choosing another catalog folder and a machine-readable
# report; the batch reads content/ and prints for people.
extends SceneTree

const LARGEST_INT := 9223372036854775807


func _init() -> void:
	var options := parse_args(OS.get_cmdline_user_args())
	if options.is_empty():
		printerr("uso: -- [--runs=<inteiro maior que 0>] [--seed=<inteiro>]")
		quit(1)
		return
	var content := ContentDB.load_dir()
	if not content.errors.is_empty():
		printerr("o catálogo tem erros:\n%s" % "\n".join(content.errors))
		quit(1)
		return
	var report := DoorSimulator.run_batch(content, options["seed"], options["runs"])
	print(report.summary())
	if not report.drew_both():
		printerr("o lote não sorteou impostor e humano, então N ou M ficou sem conferir")
	quit(0 if report.passed() and report.drew_both() else 1)


## {"runs": int, "seed": int} from --runs=N and --seed=S, or {} when an
## argument is unknown or not a valid number, or when the last seed of the
## batch would wrap past the largest int (the batch would play nothing).
static func parse_args(args: PackedStringArray) -> Dictionary:
	var options := {"runs": DoorSimulator.LONG_BATCH, "seed": 1}
	for arg: String in args:
		var parts := arg.trim_prefix("--").split("=", true, 1)
		if not arg.begins_with("--") or parts.size() != 2 or not options.has(parts[0]) or not parts[1].is_valid_int():
			return {}
		options[parts[0]] = parts[1].to_int()
	# The batch computes seed + runs as the end of its range.
	if options["runs"] < 1 or options["seed"] > LARGEST_INT - options["runs"]:
		return {}
	return options
