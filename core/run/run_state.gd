# Everything the run knows, in one object (docs/arquitetura.md, section 3): the
# seed and its generators, the day, where the carriage is, the world drawn for
# each region entered, the visitors of the run and the fact log. It holds ids,
# never resources, and turns into primitives and back, which is all the save
# needs. Fields for the hold and refuge arrive with the cards that use them,
# each with a save_version bump (RunSave). The oil (#57) needs none: it comes
# from the roads and searches in the fact log.
class_name RunState
extends RefCounted

var run_seed: int
var day: int = 1
var rngs: RunRngs
## The region the carriage is in, or &"" at the refuge.
var region: StringName = &""
## The point of the region's map where the carriage stands, or &"" at the
## refuge.
var map_node: StringName = &""
## The world drawn for each region the carriage has entered in this run, kept
## after it goes back, so entering again finds the same world.
var regions: Dictionary[StringName, RegionInstance] = {}
var visitors: Dictionary[StringName, VisitorInstance] = {}
var facts := FactLog.new()


func _init(seed_of_run: int) -> void:
	run_seed = seed_of_run
	rngs = RunRngs.from_seed(seed_of_run)


func to_dict() -> Dictionary:
	var visitor_data := {}
	for id: StringName in visitors:
		visitor_data[String(id)] = visitors[id].to_dict()
	var region_data := {}
	for id: StringName in regions:
		region_data[String(id)] = regions[id].to_dict()
	return {
		"run_seed": run_seed,
		"day": day,
		"rngs": rngs.to_dict(),
		"region": String(region),
		"map_node": String(map_node),
		"regions": region_data,
		"visitors": visitor_data,
		"facts": facts.to_array(),
	}


static func from_dict(data: Dictionary) -> RunState:
	var state := RunState.new(int(data["run_seed"]))
	state.day = int(data["day"])
	state.rngs = RunRngs.from_dict(data["rngs"])
	state.region = StringName(data["region"])
	state.map_node = StringName(data["map_node"])
	for id: String in data["regions"]:
		state.regions[StringName(id)] = RegionInstance.from_dict(data["regions"][id])
	for id: String in data["visitors"]:
		state.visitors[StringName(id)] = VisitorInstance.from_dict(data["visitors"][id])
	state.facts = FactLog.from_array(data["facts"])
	return state
