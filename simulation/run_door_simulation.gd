# The long batch of the simulator, run by hand (docs/arquitetura.md, section
# 14; the gate runs the short one through tests/simulation/):
#   "$G" --headless --path . -s simulation/run_door_simulation.gd -- --runs=10000 --seed=1
# Exits with 1 when the catalog has errors or a run breaks N or M, so a script
# can rely on it.
extends SceneTree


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
	quit(0 if report.passed() else 1)


## {"runs": int, "seed": int} from --runs=N and --seed=S, or {} when an
## argument is unknown or not a valid number.
static func parse_args(args: PackedStringArray) -> Dictionary:
	var options := {"runs": DoorSimulator.LONG_BATCH, "seed": 1}
	for arg: String in args:
		var parts := arg.trim_prefix("--").split("=", true, 1)
		if not arg.begins_with("--") or parts.size() != 2 or not options.has(parts[0]) or not parts[1].is_valid_int():
			return {}
		options[parts[0]] = parts[1].to_int()
	if options["runs"] < 1:
		return {}
	return options
