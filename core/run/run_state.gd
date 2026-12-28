# Everything the run knows, in one object (docs/arquitetura.md, section 3): the
# seed and its generators, the day, where the carriage is, the world drawn for
# each region entered, the visitors of the run and the fact log. It holds ids,
# never resources, and turns into primitives and back, which is all the save
# needs. Fields for the hold and refuge arrive with the cards that use them,
# each with a save_version bump (RunSave). The oil is a field since the lit
# lantern burns it by the time (#92), as are the light itself and the time out,
# which feed the expedition's strain. The time of day and the post
# (#87) are fields: time passes every tenth of a second, too often for a fact.
# So are the day's weather and when its next lightning falls (#90), which the
# time is compared with. The window's cloth and what the last visitor ignored
# at the door means to do (#98) are fields too: a plan the player never learns
# is no fact of the run, and the cloth goes up and down too freely to log.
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

## What a visitor ignored at the door does (card #98; docs/brainstorm.md,
## "Recusar: Segurar e Ignorar"), drawn by RunRules.ignored_plan_for. Leaving
## and coming back later happen at once; waiting and the window wait for
## ignored_due, and the face then stays at the window until it too.
const IGNORED_LEAVE := &"leave"
const IGNORED_WAIT := &"wait"
const IGNORED_WINDOW := &"window"
const IGNORED_LATER := &"later"
const IGNORED_AT_WINDOW := &"at_window"
## The plans a run keeps until they are due.
const IGNORED_PENDING: Array[StringName] = [IGNORED_WAIT, IGNORED_WINDOW, IGNORED_AT_WINDOW]
## No plan of an ignored visitor is waiting for its time.
const NOTHING_DUE := -1
## The noises a stowaway makes without meaning to (card #99): steps on the roof,
## the carriage leaning to one side, a breath outside.
const NOISE_STEPS := &"steps"
const NOISE_LEAN := &"lean"
const NOISE_BREATH := &"breath"
const NOISES: Array[StringName] = [NOISE_STEPS, NOISE_LEAN, NOISE_BREATH]
## There is no stowaway to make a noise.
const NO_NOISE := -1
## The oil of a new run, and of one saved before it was a field (card #92): the
## rules, which have the balance, count it as they take the run.
const OIL_NOT_COUNTED := -1

var run_seed: int
var day: int = 1
var rngs: RunRngs
## The region the carriage is in, or &"" at the refuge.
var region: StringName = &""
## The point of the region's map where the carriage stands, or &"" at the
## refuge.
var map_node: StringName = &""
## The road the carriage is on, or &"" while it stands (card #156). Until it
## arrives, map_node is the point it left. The far end, the steps the road takes
## and those left are kept, so a road the content changes ends as it began.
var road: StringName = &""
var road_to: StringName = &""
var road_steps: int = 0
var road_left: int = 0
## Whether the lantern was lit as the carriage set off: what the road's draws read.
var road_lit := false
## The world drawn for each region the carriage has entered in this run, kept
## after it goes back, so entering again finds the same world.
var regions: Dictionary[StringName, RegionInstance] = {}
var visitors: Dictionary[StringName, VisitorInstance] = {}
var facts := FactLog.new()
## Game time since the day began, in PassTime steps.
var time_of_day: int = 0
## The steps spent watching a stop that owes a free flash (card #174).
var watching_steps: int = 0
## How far round the stop is, in PassTime steps of StopDef.turn_seconds: 0 is where it
## rests in the light, with what it carries behind (card #175).
var turn_steps: int = 0
## How far down the theater's curtain is, in teeth of the winch (card #179): it stays
## where it was when the player lets the rope go.
var curtain: int = 0
## The Apresentador behind the carriage (card #157).
var pursuit := Pursuit.new()
## Plain string records (find, stop, owner), independent of the hold's layout.
var cargo: Array = []
var incoming: Dictionary = {}
## Who keeps watch on the road behind (card #162).
var lookout := Lookout.new()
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
## Whether the cloth is down over the right window (card #98).
var window_covered := false
## Whether the cloth is down over the left window (card #127). No rule reads it:
## it is the player's, kept so the cabin comes back as they left it.
var left_window_covered := false
## The visitor last ignored at the door whose plan is still to come, or &"";
## the plan, one of IGNORED_PENDING; and the time of day, in PassTime steps, it
## comes due, or NOTHING_DUE. One at a time, like the knocks.
var ignored: StringName = &""
var ignored_plan: StringName = &""
var ignored_due: int = NOTHING_DUE
## The time of day, in PassTime steps, of the stowaway's next noise, or NO_NOISE
## (card #99). Who they are is the visitor whose place is ON_ROOF.
var next_noise: int = NO_NOISE
## The oil left in the lantern, in the points of BalanceDef.lantern_oil, or
## OIL_NOT_COUNTED (card #92). Only for the rules: the screen asks the flame.
var oil: int = OIL_NOT_COUNTED
## The PassTime steps the lit lantern has burned of its next point of oil.
var oil_steps: int = 0
## The player keeps the lantern lit. It burns only with oil too, and not while
## an impostor's harm keeps it out (RunRules.lantern_burns).
var lantern_lit := true
## The lantern hangs at the window, where its search left it (card #57), until
## the carriage leaves or the player takes it down.
var lantern_at_window := false
## A search or a gift spent the last oil with the lantern burning: that drop
## lights the rest of the visit.
var last_drop := false
## The PassTime steps out in the region since the refuge, and how many of them
## were in the dark: what the expedition's strain counts of the time.
var steps_out: int = 0
var steps_dark: int = 0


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
		"road": String(road),
		"road_to": String(road_to),
		"road_steps": road_steps,
		"road_left": road_left,
		"road_lit": road_lit,
		"regions": region_data,
		"visitors": visitor_data,
		"facts": facts.to_array(),
		"time_of_day": time_of_day,
		"watching_steps": watching_steps,
		"turn_steps": turn_steps,
		"curtain": curtain,
		"cargo": cargo.duplicate(true),
		"incoming": incoming.duplicate(),
		"pursuit": pursuit.to_dict(),
		"lookout": lookout.to_dict(),
		"post": String(post),
		"weather": String(weather),
		"next_lightning": next_lightning,
		"next_knock": next_knock,
		"window_covered": window_covered,
		"left_window_covered": left_window_covered,
		"ignored": String(ignored),
		"ignored_plan": String(ignored_plan),
		"ignored_due": ignored_due,
		"next_noise": next_noise,
		"oil": oil,
		"oil_steps": oil_steps,
		"lantern_lit": lantern_lit,
		"lantern_at_window": lantern_at_window,
		"last_drop": last_drop,
		"steps_out": steps_out,
		"steps_dark": steps_dark,
	}


static func from_dict(data: Dictionary) -> RunState:
	var state := RunState.new(int(data["run_seed"]))
	state.day = int(data["day"])
	state.rngs = RunRngs.from_dict(data["rngs"])
	state.region = StringName(data["region"])
	state.map_node = StringName(data["map_node"])
	state.road = StringName(data["road"])
	state.road_to = StringName(data["road_to"])
	state.road_steps = int(data["road_steps"])
	state.road_left = int(data["road_left"])
	state.road_lit = bool(data["road_lit"])
	for id: String in data["regions"]:
		state.regions[StringName(id)] = RegionInstance.from_dict(data["regions"][id])
	for id: String in data["visitors"]:
		state.visitors[StringName(id)] = VisitorInstance.from_dict(data["visitors"][id])
	state.facts = FactLog.from_array(data["facts"])
	state.time_of_day = int(data["time_of_day"])
	state.watching_steps = int(data["watching_steps"])
	state.turn_steps = int(data["turn_steps"])
	state.curtain = int(data["curtain"])
	state.cargo = data["cargo"].duplicate(true)
	state.incoming = data["incoming"].duplicate()
	state.pursuit = Pursuit.from_dict(data["pursuit"])
	state.lookout = Lookout.from_dict(data["lookout"])
	state.post = StringName(data["post"])
	state.weather = StringName(data["weather"])
	state.next_lightning = int(data["next_lightning"])
	state.next_knock = int(data["next_knock"])
	state.window_covered = bool(data["window_covered"])
	state.left_window_covered = bool(data["left_window_covered"])
	state.ignored = StringName(data["ignored"])
	state.ignored_plan = StringName(data["ignored_plan"])
	state.ignored_due = int(data["ignored_due"])
	state.next_noise = int(data["next_noise"])
	state.oil = int(data["oil"])
	state.oil_steps = int(data["oil_steps"])
	state.lantern_lit = bool(data["lantern_lit"])
	state.lantern_at_window = bool(data["lantern_at_window"])
	state.last_drop = bool(data["last_drop"])
	state.steps_out = int(data["steps_out"])
	state.steps_dark = int(data["steps_dark"])
	return state
