# One random generator per system, each derived from the run seed
# (docs/arquitetura.md, section 6). A new draw in one system never shifts the
# results of another, so old runs replay the same in the simulator. Every
# system the document names exists from the start, so a card that begins to
# draw in one does not change the save format.
class_name RunRngs
extends RefCounted

const WORLD := &"world"
const VISITORS := &"visitors"
const TELLS := &"tells"
const DOOR := &"door"
const HOOK := &"hook"
const SYSTEMS: Array[StringName] = [WORLD, VISITORS, TELLS, DOOR, HOOK]

var _rngs: Dictionary[StringName, RandomNumberGenerator] = {}


static func from_seed(run_seed: int) -> RunRngs:
	var rngs := RunRngs.new()
	for system: StringName in SYSTEMS:
		var rng := RandomNumberGenerator.new()
		# String hashing is the same on every platform, so the derivation does
		# not depend on the PC that started the run.
		rng.seed = hash("%d/%s" % [run_seed, system])
		rngs._rngs[system] = rng
	return rngs


func get_rng(system: StringName) -> RandomNumberGenerator:
	if not _rngs.has(system):
		push_error("no random generator for system %s" % system)
		return null
	return _rngs[system]


## The state of each generator, which is what continues the sequence on load.
func to_dict() -> Dictionary:
	var data := {}
	for system: StringName in SYSTEMS:
		data[String(system)] = _rngs[system].state
	return data


static func from_dict(data: Dictionary) -> RunRngs:
	var rngs := RunRngs.new()
	for system: StringName in SYSTEMS:
		var rng := RandomNumberGenerator.new()
		rng.state = int(data[String(system)])
		rngs._rngs[system] = rng
	return rngs
