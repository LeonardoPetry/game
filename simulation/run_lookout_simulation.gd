# The long batch of the watch's simulator, run by hand (card #162); the gate runs a
# short one through tests/simulation/:
#   "$G" --headless --path . -s simulation/run_lookout_simulation.gd -- --runs=1000 --seed=1
# Exits with 1 when the catalog has errors or the errors alone would tell what the
# one who keeps watch is.
extends SceneTree

const Options := preload("res://simulation/run_door_simulation.gd")


func _init() -> void:
	var options := Options.parse_args(OS.get_cmdline_user_args())
	if options.is_empty():
		printerr("uso: -- [--runs=<inteiro maior que 0>] [--seed=<inteiro>]")
		quit(1)
		return
	var content := ContentDB.load_dir()
	if not content.errors.is_empty():
		printerr("o catálogo tem erros:\n%s" % "\n".join(content.errors))
		quit(1)
		return
	var report := LookoutSimulator.run_batch(content, options["seed"], options["runs"])
	print(report.summary())
	quit(0 if report.passed() else 1)
