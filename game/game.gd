# The Game autoload (docs/arquitetura.md, section 7): holds the content catalog
# and the rules of the current run, and is the one entry for commands from the
# scenes. Scenes listen to its signals and never keep state the rules need. It
# outlives every scene, so starting a new run swaps the RunRules underneath
# while the scenes stay connected to the same signals.
# Left out on purpose: saving and loading the run (RunSave is ready, and the
# flow card decides when to call it) and switching stages (the flow
# controller, the other autoload section 7 allows).
extends Node

## A fact was added to the current run's log.
signal fact_recorded(fact: Fact)
## The current run changed, or a new run started.
signal state_changed

var content: ContentDB
var rules: RunRules


func _ready() -> void:
	content = ContentDB.load_dir()
	for error: String in content.errors:
		push_error("content: %s" % error)


func start_run(run_seed: int) -> void:
	# A run replaced here must not keep speaking through Game's signals, in
	# case something still holds it. The tests hand over rules that never spoke here.
	if rules != null and rules.state_changed.is_connected(state_changed.emit):
		rules.fact_recorded.disconnect(fact_recorded.emit)
		rules.state_changed.disconnect(state_changed.emit)
	rules = RunRules.start(content, run_seed)
	rules.fact_recorded.connect(fact_recorded.emit)
	rules.state_changed.connect(state_changed.emit)
	state_changed.emit()


func submit(command: Command) -> bool:
	return rules.submit(command)


## A fresh 64-bit seed for a new run. The only draw outside the run's own
## generators, since the seed is what they are derived from.
func new_seed() -> int:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return (rng.randi() << 32) | rng.randi()
