# Everything the run knows, in one object (docs/arquitetura.md, section 3): the
# seed and its generators, the day, the visitors of the run and the fact log.
# It holds ids, never resources, and turns into primitives and back, which is
# all the save needs. Fields for the map, oil, hold and refuge arrive with the
# cards that use them, each with a save_version bump (RunSave).
class_name RunState
extends RefCounted

var run_seed: int
var day: int = 1
var rngs: RunRngs
var visitors: Dictionary[StringName, VisitorInstance] = {}
var facts := FactLog.new()


func _init(seed_of_run: int) -> void:
	run_seed = seed_of_run
	rngs = RunRngs.from_seed(seed_of_run)


func to_dict() -> Dictionary:
	var visitor_data := {}
	for id: StringName in visitors:
		visitor_data[String(id)] = visitors[id].to_dict()
	return {
		"run_seed": run_seed,
		"day": day,
		"rngs": rngs.to_dict(),
		"visitors": visitor_data,
		"facts": facts.to_array(),
	}


static func from_dict(data: Dictionary) -> RunState:
	var state := RunState.new(int(data["run_seed"]))
	state.day = int(data["day"])
	state.rngs = RunRngs.from_dict(data["rngs"])
	for id: String in data["visitors"]:
		state.visitors[StringName(id)] = VisitorInstance.from_dict(data["visitors"][id])
	state.facts = FactLog.from_array(data["facts"])
	return state
