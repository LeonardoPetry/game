# Everything the run knows, in one object (docs/arquitetura.md, section 3): the
# seed and its generators, the day, where the carriage is, the world drawn for
# each region entered, the visitors of the run and the fact log. It holds ids,
# never resources, and turns into primitives and back, which is all the save
# needs. Fields for the hold and refuge arrive with the cards that use them,
# each with a save_version bump (RunSave). The oil (#57) needs none: it comes
# from the roads and searches in the fact log. The time of day and the post
# (#87) are fields: time passes every tenth of a second, too often for a fact.
# So are the day's weather and when its next lightning falls (#90), which the
# time is compared with.
class_name RunState
extends RefCounted

## Where the player stands still to use something (card #87): walking is no
## post at all.
const WALKING := &""
const POST_DOOR := &"door"
const POST_WINDOW := &"window"
const POST_PERISCOPE := &"periscope"
const POST_HATCH := &"hatch"
const POSTS: Array[StringName] = [POST_DOOR, POST_WINDOW, POST_PERISCOPE, POST_HATCH]

## The weather of a day (card #90): lightning falls in all three, more often in
## rain and most in a storm.
const WEATHER_DRY := &"dry"
const WEATHER_RAIN := &"rain"
const WEATHER_STORM := &"storm"
const WEATHERS: Array[StringName] = [WEATHER_DRY, WEATHER_RAIN, WEATHER_STORM]
## No lightning will fall today.
const NO_LIGHTNING := -1
## Nobody is on their way to knock.
const NO_KNOCK := -1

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
## Game time since the day began, in PassTime steps.
var time_of_day: int = 0
## The post the player stands at, or WALKING.
var post: StringName = WALKING
## Today's weather, one of WEATHERS; &"" until RunRules draws it, which it does
## as it takes a new run or one saved before the weather (card #90).
var weather: StringName = &""
## The time of day, in PassTime steps, at which the next lightning falls, or
## NO_LIGHTNING. A field and not a fact, like the time it is compared with.
var next_lightning: int = NO_LIGHTNING
## The time of day, in PassTime steps, at which someone a road brought knocks,
## or NO_KNOCK (card #94). A field and not a fact, like next_lightning.
var next_knock: int = NO_KNOCK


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
		"time_of_day": time_of_day,
		"post": String(post),
		"weather": String(weather),
		"next_lightning": next_lightning,
		"next_knock": next_knock,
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
	state.time_of_day = int(data["time_of_day"])
	state.post = StringName(data["post"])
	state.weather = StringName(data["weather"])
	state.next_lightning = int(data["next_lightning"])
	state.next_knock = int(data["next_knock"])
	return state
