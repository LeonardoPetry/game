# The run save (docs/arquitetura.md, section 8): the RunState as Godot text
# (var_to_str of primitives) in user://, with a save_version. Not JSON, because
# Godot's JSON reads every number as a float and would lose the 64-bit seed.
#
# Reading treats the file as outside input: anything that is not a save of a
# known version, with the shape RunState writes, gives null instead of a run.
# The profile file (endings gallery, lore journal) is left out on purpose: the
# prototype has neither (docs/prototipo.md).
class_name RunSave
extends RefCounted

## Raise it whenever RunState.to_dict changes, and teach migrate() the step.
## 2: each visitor carries its drawn tells and the current encounter (#43).
## 3: where the carriage is and the world drawn for each region entered (#54).
## 4: what lies at each stop of those regions (#55).
## 5: the time of day and the post the player stands at (#87).
## 6: the weather generator, the day's weather and the next lightning (#90).
## 7: the patience the time wore off each visitor (#91).
## 8: the next knock a road brought, and visitors on the step (#94).
## 9: the journey generator, and visitors lost from the step (#96).
## 10: where each visitor's encounter begins in the fact log (#89).
## 11: the window's cloth, the ignored generator and the plan of the visitor
## last ignored (#98).
## 12: the stop the siege was drawn for, in each region (#49).
## 13: the oil, the lantern's light and place, and the time out and in the dark;
## each road says whether it was lit (#92).
## 14: the left window's cloth (#127).
## 15: the stowaway generator, a visitor on the roof and their next noise (#99).
## 16: the last night's generator (#50).
## 17: the road the carriage is on (#156), and the two times of the wheel, which
## some saves of version 16 already carry (#174).
## 18: the Apresentador's generator and pursuit (#157), which takes the place of
## the wheel's approach.
## 19: he may wait at the carriage to be given someone (#160), and the end of a run
## says which ending it was (#180).
## 20: how far round the carousel is (#175).
## 21: who keeps watch on the road behind, and their generator (#162).
## 22: cargo and an unresolved full hold (#177).
## 23: the generator of the copies (#196).
## 24: the generator of the impostor who does not know (#196).
## 25: the generator of the two who knock together, and the place beside (#196).
## 26: how far down the theater's curtain is (#179).
const SAVE_VERSION := 26
## Far past any run (some 3,000 years in steps of 1/10 s), and far below the top
## of int, so the next lightning drawn from it cannot wrap around.
const MOST_TIME_OF_DAY := 1 << 40
const PATH := "user://run.save"

# str_to_var builds objects from text such as Object(Node, ...) and loads files
# from Resource("res://...") while it parses (seen on Godot 4.7.2), and the
# parser takes spaces, line breaks and ';' comments before the "(". A save only
# holds primitives, and every id is lowercase, so text with either word
# anywhere is not ours and is refused before it is parsed. The words also cover
# SubResource and ExtResource.
const OBJECT_WORDS: Array[String] = ["Object", "Resource"]
# str_to_var takes the process down with about 10,000 nested brackets (seen on
# Godot 4.7.2), so depth and size are checked before parsing. A real save nests
# six levels and holds a few kilobytes.
const MAX_DEPTH := 16
const MAX_BYTES := 1 << 20


static func to_text(state: RunState) -> String:
	return var_to_str({"save_version": SAVE_VERSION, "run": state.to_dict()})


static func from_text(text: String) -> RunState:
	if text.length() > MAX_BYTES or nesting_depth(text) > MAX_DEPTH:
		push_warning("save refused: too large or too deeply nested")
		return null
	for word: String in OBJECT_WORDS:
		if text.contains(word):
			push_warning("save refused: it builds objects")
			return null
	var data: Variant = str_to_var(text)
	if not data is Dictionary or not (data as Dictionary).get("save_version") is int:
		push_warning("save refused: no save_version")
		return null
	var version: int = data["save_version"]
	if version > SAVE_VERSION or version < 1:
		push_warning("save refused: version %d, this game reads up to %d" % [version, SAVE_VERSION])
		return null
	var run: Variant = migrate(version, data.get("run"))
	if not _is_run(run):
		push_warning("save refused: the run is not what RunState writes")
		return null
	return RunState.from_dict(run)


## A crash or a full disk in the middle loses neither this run nor the one kept
## before it (SafeFile).
static func write(state: RunState, path: String = PATH) -> Error:
	return SafeFile.write(path, to_text(state))


## Null both when there is no save and when the file is refused. A caller that
## would write a new run over a refused file checks exists() first, so a damaged
## save is never replaced without the player knowing. A damaged one gives the one
## before it (SafeFile); one of a newer game is whole, and nothing stands for it.
static func read(path: String = PATH) -> RunState:
	for file: String in SafeFile.copies(path):
		var text := FileAccess.get_file_as_string(file)
		var state := from_text(text)
		if state == null:
			SafeFile.refuse(file)
		if state != null or _is_of_a_newer_game(text):
			return state
	return null


static func _is_of_a_newer_game(text: String) -> bool:
	var version := RegEx.create_from_string('"save_version": (\\d+)').search(text)
	return version != null and version.get_string(1).to_int() > SAVE_VERSION


static func exists(path: String = PATH) -> bool:
	return not SafeFile.copies(path).is_empty()


static func erase(path: String = PATH) -> Error:
	return SafeFile.erase(path)


## Brings a run saved by an older version up to SAVE_VERSION, one step at a
## time. Anything with the wrong shape goes through untouched, for _is_run to
## refuse.
static func migrate(version: int, run: Variant) -> Variant:
	if version < 2:
		run = _from_1_to_2(run)
	if version < 3:
		run = _from_2_to_3(run)
	if version < 4:
		run = _from_3_to_4(run)
	if version < 5:
		run = _from_4_to_5(run)
	if version < 6:
		run = _from_5_to_6(run)
	if version < 7:
		run = _from_6_to_7(run)
	if version < 8:
		run = _from_7_to_8(run)
	if version < 9:
		run = _from_8_to_9(run)
	if version < 10:
		run = _from_9_to_10(run)
	if version < 11:
		run = _from_10_to_11(run)
	if version < 12:
		run = _from_11_to_12(run)
	if version < 13:
		run = _from_12_to_13(run)
	if version < 14:
		run = _from_13_to_14(run)
	if version < 15:
		run = _from_14_to_15(run)
	if version < 16:
		run = _from_15_to_16(run)
	if version < 17:
		run = _from_16_to_17(run)
	if version < 18:
		run = _from_17_to_18(run)
	if version < 19:
		run = _from_18_to_19(run)
	if version < 20:
		run = _from_19_to_20(run)
	if version < 21:
		run = _from_20_to_21(run)
	if version < 22 and run is Dictionary:
		run["cargo"] = []
		run["incoming"] = {}
	if version < 23:
		run = _from_22_to_23(run)
	if version < 24:
		run = _from_23_to_24(run)
	if version < 25:
		run = _from_24_to_25(run)
	if version < 26:
		run = _from_25_to_26(run)
	return run


# Version 1 came before the door rules: no tells were drawn and no encounter
# was under way. The impostors' tells are drawn when RunRules takes the run,
# which has the catalog this file does not.
static func _from_1_to_2(run: Variant) -> Variant:
	if not (run is Dictionary and (run as Dictionary).get("visitors") is Dictionary):
		return run
	for id: Variant in run["visitors"]:
		var visitor: Variant = run["visitors"][id]
		if visitor is Dictionary:
			visitor["tells"] = []
			visitor["actions_taken"] = 0
			visitor["patience_spent"] = 0
	return run


# Version 2 came before the map: the carriage was always at the refuge, and no
# region had been entered, so none had its world drawn.
static func _from_2_to_3(run: Variant) -> Variant:
	if not run is Dictionary:
		return run
	run["region"] = ""
	run["map_node"] = ""
	run["regions"] = {}
	return run


# Version 3 came before the stops: what lies at them is drawn when RunRules takes
# the run, after the rumors' truths it already has.
static func _from_3_to_4(run: Variant) -> Variant:
	if not (run is Dictionary and (run as Dictionary).get("regions") is Dictionary):
		return run
	for id: Variant in run["regions"]:
		if run["regions"][id] is Dictionary:
			run["regions"][id]["finds"] = {}
	return run


# Version 4 came before the clock and the posts: no time was ever counted, so
# the day starts over, and every run was played walking.
static func _from_4_to_5(run: Variant) -> Variant:
	if not run is Dictionary:
		return run
	run["time_of_day"] = 0
	run["post"] = String(RunState.WALKING)
	return run


# Version 5 came before the weather: its generator starts where a new run with
# that seed would have it, since nothing drew from it yet, and the day's weather
# and its first lightning are drawn when RunRules takes the run, which has the
# balance this file does not. Waiting for the lightning at the door is the wait
# since then, which the bride's opening asks for; the search by it is gone, and
# cost no oil, so its facts stay as they were.
static func _from_5_to_6(run: Variant) -> Variant:
	if not (run is Dictionary and (run as Dictionary).get("rngs") is Dictionary and (run as Dictionary).get("run_seed") is int):
		return run
	run["rngs"][String(RunRngs.WEATHER)] = RunRngs.fresh_state(run["run_seed"], RunRngs.WEATHER)
	run["weather"] = ""
	run["next_lightning"] = RunState.NO_LIGHTNING
	var facts: Variant = run.get("facts")
	if facts is Array:
		for fact: Variant in facts:
			if fact is Dictionary and fact.get("type") == String(FactTypes.INVESTIGATED) and fact.get("args") is Dictionary:
				if fact["args"].get("action") == "investigation.lightning":
					fact["args"]["action"] = "investigation.wait"
	return run


# Version 6 came before the time wore patience: nobody was worn.
static func _from_6_to_7(run: Variant) -> Variant:
	if not (run is Dictionary and (run as Dictionary).get("visitors") is Dictionary):
		return run
	for id: Variant in run["visitors"]:
		if run["visitors"][id] is Dictionary:
			run["visitors"][id]["worn_steps"] = 0
	return run


# Version 7 came before the knocks came from the roads (card #94): no knock is
# on its way, and whoever knocked then keeps knocking, in their turn.
static func _from_7_to_8(run: Variant) -> Variant:
	if run is Dictionary:
		run["next_knock"] = RunState.NO_KNOCK
	return run


# Version 8 came before the journey (card #96): nothing drew from its generator,
# which starts where a new run with that seed would have it.
static func _from_8_to_9(run: Variant) -> Variant:
	if not (run is Dictionary and (run as Dictionary).get("rngs") is Dictionary and (run as Dictionary).get("run_seed") is int):
		return run
	run["rngs"][String(RunRngs.JOURNEY)] = RunRngs.fresh_state(run["run_seed"], RunRngs.JOURNEY)
	return run


# Version 9 counted a visitor's encounter back from the end of the log by their
# investigations (actions_taken), so it began at the first of them: the mark
# goes there, and the run reads the same encounter as before. No investigation
# yet, or away from the door: no fact of the encounter yet either.
static func _from_9_to_10(run: Variant) -> Variant:
	if not (run is Dictionary and (run as Dictionary).get("visitors") is Dictionary and (run as Dictionary).get("facts") is Array):
		return run
	var facts: Array = run["facts"]
	for id: Variant in run["visitors"]:
		var visitor: Variant = run["visitors"][id]
		if not visitor is Dictionary:
			continue
		visitor["encounter_from"] = VisitorInstance.NOT_YET
		var left: Variant = visitor.get("actions_taken")
		if visitor.get("place") != String(VisitorInstance.OUTSIDE) or not left is int:
			continue
		for i: int in range(facts.size() - 1, -1, -1):
			if left <= 0:
				break
			var fact: Variant = facts[i]
			if fact is Dictionary and fact.get("type") == String(FactTypes.INVESTIGATED) and fact.get("args") is Dictionary and fact["args"].get("visitor") == id:
				left -= 1
				visitor["encounter_from"] = i
	return run


# Version 10 came before the window (card #98): the window was always uncovered,
# whoever was ignored just left, and nothing drew from the ignored generator,
# which starts where a new run with that seed would have it.
static func _from_10_to_11(run: Variant) -> Variant:
	if not (run is Dictionary and (run as Dictionary).get("rngs") is Dictionary and (run as Dictionary).get("run_seed") is int):
		return run
	run["rngs"][String(RunRngs.IGNORED)] = RunRngs.fresh_state(run["run_seed"], RunRngs.IGNORED)
	run["window_covered"] = false
	run["ignored"] = ""
	run["ignored_plan"] = ""
	run["ignored_due"] = RunState.NOTHING_DUE
	return run


# Version 11 came before the Feira's siege (card #49): no region had its stop
# drawn. The rules draw it when they next draw the region (taking the run, or
# entering it), as a new run with that seed would have it.
static func _from_11_to_12(run: Variant) -> Variant:
	if not (run is Dictionary and (run as Dictionary).get("regions") is Dictionary):
		return run
	for id: Variant in run["regions"]:
		var region: Variant = run["regions"][id]
		if region is Dictionary:
			region["siege_stop"] = ""
	return run


# Version 12 came before the oil was a field and before the player could put the
# lantern out (card #92): the rules, which have the balance, count the oil from
# the facts as they take the run, every road was lit, every search saw (one made
# with the lantern dry is the exception, and lasts only that visit), and no time
# was counted out of the refuge.
static func _from_12_to_13(run: Variant) -> Variant:
	if not run is Dictionary:
		return run
	run["oil"] = RunState.OIL_NOT_COUNTED
	run["oil_steps"] = 0
	run["lantern_lit"] = true
	run["lantern_at_window"] = false
	run["last_drop"] = false
	run["steps_out"] = 0
	run["steps_dark"] = 0
	var facts: Variant = run.get("facts")
	if facts is Array:
		for fact: Variant in facts:
			if not (fact is Dictionary and fact.get("args") is Dictionary):
				continue
			if fact.get("type") == String(FactTypes.ROAD_TRAVELLED):
				fact["args"]["lit"] = String(FactTypes.LIT)
			elif fact.get("type") == String(FactTypes.STOP_SEARCHED):
				fact["args"]["saw"] = String(FactTypes.SAW)
	return run


# Version 13 came before the left window's cloth (card #127): that window was
# always uncovered.
static func _from_13_to_14(run: Variant) -> Variant:
	if run is Dictionary:
		run["left_window_covered"] = false
	return run


# Version 14 came before the stowaway (card #99): nobody was on the roof, and
# their generator starts as a new run of the same seed would have it.
static func _from_14_to_15(run: Variant) -> Variant:
	if not run is Dictionary:
		return run
	run["next_noise"] = RunState.NO_NOISE
	if run.get("rngs") is Dictionary and run.get("run_seed") is int:
		run["rngs"][String(RunRngs.STOWAWAY)] = RunRngs.fresh_state(run["run_seed"], RunRngs.STOWAWAY)
	return run


# Version 15 came before the last night (card #50): its generator starts as a new
# run of the same seed would have it.
static func _from_15_to_16(run: Variant) -> Variant:
	if not (run is Dictionary and (run as Dictionary).get("rngs") is Dictionary and (run as Dictionary).get("run_seed") is int):
		return run
	run["rngs"][String(RunRngs.NIGHT)] = RunRngs.fresh_state(run["run_seed"], RunRngs.NIGHT)
	return run


# Version 16 came before the time on the road (card #156): the carriage was
# always at a point, so it opens standing there, with no arrival to go through
# again. The times of the wheel (card #174) came in without a version of their
# own: a save that has them keeps them.
static func _from_16_to_17(run: Variant) -> Variant:
	if not run is Dictionary:
		return run
	run["road"] = ""
	run["road_to"] = ""
	run["road_steps"] = 0
	run["road_left"] = 0
	run["road_lit"] = false
	for time: String in ["approach_steps", "watching_steps"]:
		if not (run as Dictionary).has(time):
			run[time] = 0
	return run


# Version 17 came before the pursuit (card #157): the Apresentador only came at the
# wheel, 30 s from the hook, so who was waiting there keeps the seconds left, with
# a few to spare for whoever had none. One saved in the very step it arrived there
# reads as no wheel at all, and that visit goes without him. Anywhere else the count is what the last
# stop left, and nobody is behind the carriage until the rules bring him. The
# generator starts as a new run of the same seed would have it.
static func _from_17_to_18(run: Variant) -> Variant:
	if not (run is Dictionary and _is_count((run as Dictionary).get("approach_steps"))):
		return run
	if run.get("rngs") is Dictionary and run.get("run_seed") is int:
		run["rngs"][String(RunRngs.RINGMASTER)] = RunRngs.fresh_state(run["run_seed"], RunRngs.RINGMASTER)
	var pursuit := Pursuit.new()
	var approached: int = run["approach_steps"]
	if approached > 0 and run.get("region") is String and run["region"] != "" and run.get("road") is String and run["road"] == "":
		pursuit.come(maxi(300 - approached, 100))
	run["pursuit"] = pursuit.to_dict()
	run.erase("approach_steps")
	return run


## The deepest nesting of [ and { outside string literals.
static func nesting_depth(text: String) -> int:
	var depth := 0
	var deepest := 0
	var in_string := false
	var escaped := false
	for character: String in text:
		if in_string:
			if escaped:
				escaped = false
			elif character == "\\":
				escaped = true
			elif character == "\"":
				in_string = false
		elif character == "\"":
			in_string = true
		elif character == "[" or character == "{":
			depth += 1
			deepest = maxi(deepest, depth)
		elif character == "]" or character == "}":
			depth -= 1
	return deepest


# Until version 18 only the last night ended a run.
static func _from_18_to_19(run: Variant) -> Variant:
	if not (run is Dictionary and (run as Dictionary).get("facts") is Array):
		return run
	for fact: Variant in run["facts"]:
		if fact is Dictionary and fact.get("type") == String(FactTypes.RUN_ENDED) and fact.get("args") is Dictionary:
			fact["args"]["ending"] = String(FactTypes.LAST_NIGHT)
	return run


# Version 19 came before the carousel turned (card #175): it opens at rest.
static func _from_19_to_20(run: Variant) -> Variant:
	if run is Dictionary:
		run["turn_steps"] = 0
	return run


# Version 20 came before the watch on the road behind (card #162): nobody is at it,
# and the generator starts as a new run of the same seed would have it.
static func _from_20_to_21(run: Variant) -> Variant:
	if not run is Dictionary:
		return run
	if run.get("rngs") is Dictionary and run.get("run_seed") is int:
		run["rngs"][String(RunRngs.LOOKOUT)] = RunRngs.fresh_state(run["run_seed"], RunRngs.LOOKOUT)
	run["lookout"] = Lookout.new().to_dict()
	return run


# Version 22 came before the copies (card #196): the generator starts as a new run of
# the same seed would have it.
static func _from_22_to_23(run: Variant) -> Variant:
	if run is Dictionary and run.get("rngs") is Dictionary and run.get("run_seed") is int:
		run["rngs"][String(RunRngs.COPY)] = RunRngs.fresh_state(run["run_seed"], RunRngs.COPY)
	return run


# Version 23 came before the impostor who does not know (card #196): the same.
static func _from_23_to_24(run: Variant) -> Variant:
	if run is Dictionary and run.get("rngs") is Dictionary and run.get("run_seed") is int:
		run["rngs"][String(RunRngs.UNAWARE)] = RunRngs.fresh_state(run["run_seed"], RunRngs.UNAWARE)
	return run


# Version 24 came before the two who knock together (card #196): the same.
static func _from_24_to_25(run: Variant) -> Variant:
	if run is Dictionary and run.get("rngs") is Dictionary and run.get("run_seed") is int:
		run["rngs"][String(RunRngs.PAIR)] = RunRngs.fresh_state(run["run_seed"], RunRngs.PAIR)
	return run


# The curtain of card #179 is up in a run saved before it.
static func _from_25_to_26(run: Variant) -> Variant:
	if run is Dictionary and not run.has("curtain"):
		run["curtain"] = 0
	return run


static func _is_cargo(item: Variant) -> bool:
	return item is Dictionary and _has_strings(item, ["find", "stop", "owner"]) \
			and item["find"].begins_with("find.") and item["stop"] != ""


static func _is_run(run: Variant) -> bool:
	if not run is Dictionary:
		return false
	var data: Dictionary = run
	if not data.get("cargo") is Array or not data.get("incoming") is Dictionary:
		return false
	for item: Variant in data["cargo"]:
		if not _is_cargo(item):
			return false
	if not data["incoming"].is_empty() and (data["cargo"].is_empty() or not _is_cargo(data["incoming"])):
		return false
	if not (data.get("run_seed") is int and data.get("day") is int) or data["day"] < 1:
		return false
	var rngs: Variant = data.get("rngs")
	if not rngs is Dictionary:
		return false
	for system: StringName in RunRngs.SYSTEMS:
		if not (rngs as Dictionary).get(String(system)) is int:
			return false
	var visitors: Variant = data.get("visitors")
	if not visitors is Dictionary:
		return false
	for id: Variant in visitors:
		var visitor: Variant = visitors[id]
		if not (id is String and visitor is Dictionary and _has_strings(visitor, ["visitor_id", "nature", "place"])):
			return false
		if visitor["visitor_id"] != id:
			return false
		if not (VisitorInstance.NATURES.has(StringName(visitor["nature"])) and VisitorInstance.PLACES.has(StringName(visitor["place"]))):
			return false
		if not (_is_count(visitor.get("actions_taken")) and _is_count(visitor.get("patience_spent")) and _is_count(visitor.get("worn_steps"))):
			return false
		# The rules multiply both by the steps of a point (card #91): far past
		# any run, and far below a product that wraps around.
		if visitor["patience_spent"] > MOST_TIME_OF_DAY or visitor["worn_steps"] > MOST_TIME_OF_DAY:
			return false
		var tells: Variant = visitor.get("tells")
		if not tells is Array or (tells as Array).any(func(tell: Variant) -> bool: return not tell is String):
			return false
		# A mark in the log (card #89), checked against its size below.
		if not visitor.get("encounter_from") is int or visitor["encounter_from"] < VisitorInstance.NOT_YET:
			return false
	if not (_is_place_on_map(data) and _is_road(data)):
		return false
	if not (_is_count(data.get("time_of_day")) and data.get("post") is String):
		return false
	if data["time_of_day"] > MOST_TIME_OF_DAY:
		return false
	if not _is_count(data.get("watching_steps")) or not _is_pursuit(data):
		return false
	if not _is_lookout(data):
		return false
	if not _is_count(data.get("turn_steps")) or data["turn_steps"] > MOST_TIME_OF_DAY:
		return false
	if not _is_count(data.get("curtain")) or data["curtain"] > MOST_TIME_OF_DAY:
		return false
	if data["post"] != String(RunState.WALKING) and not RunState.POSTS.has(StringName(data["post"])):
		return false
	# No weather is a run saved before it, whose weather the rules draw on load.
	if not (data.get("weather") is String and data.get("next_lightning") is int):
		return false
	if data["weather"] != "" and not RunState.WEATHERS.has(StringName(data["weather"])):
		return false
	# A lightning is always ahead of the clock (RunRules draws it so): one behind
	# would strike once a gap to catch up on the first step.
	if data["next_lightning"] != RunState.NO_LIGHTNING and data["next_lightning"] <= data["time_of_day"]:
		return false
	# A knock on its way is ahead of the clock too: one behind would knock on the
	# first step, with no road to bring it.
	if not data.get("next_knock") is int:
		return false
	if data["next_knock"] != RunState.NO_KNOCK and data["next_knock"] <= data["time_of_day"]:
		return false
	if not (data.get("window_covered") is bool and data.get("left_window_covered") is bool and _is_ignored_plan(data)):
		return false
	if not (data.get("next_noise") is int and _is_stowaway(data)):
		return false
	if not _is_lantern(data):
		return false
	var facts: Variant = data.get("facts")
	if not facts is Array:
		return false
	# The rules read the log from the mark on: one past its end would read
	# nothing until some fact far ahead.
	for id: Variant in visitors:
		if visitors[id]["encounter_from"] >= (facts as Array).size():
			return false
	var expedition := 0
	var graft := &""
	var crossings := 0
	var watched := 0
	var last_bill := 0
	var hungry := false
	var pieces_set := 0
	var fell := false
	for fact: Variant in facts:
		if not (fact is Dictionary and _has_strings(fact, ["type"])):
			return false
		if not ((fact as Dictionary).get("day") is int and (fact as Dictionary).get("args") is Dictionary):
			return false
		var type := StringName(fact["type"])
		if not FactTypes.is_known(type) or fact["day"] < 1:
			return false
		# Exactly the args the type carries, each an id: the rules read them
		# without a guard (review of #54).
		var args: Dictionary = fact["args"]
		var carried: Array = FactTypes.ARGS[type]
		if args.size() != carried.size():
			return false
		for key: String in carried:
			if not (args.get(key) is String or args.get(key) is StringName):
				return false
		# Saves before #163 have no meals. Once asked, the same trip must
		# resolve exactly once before another expedition can begin.
		match type:
			FactTypes.REGION_ENTERED:
				if hungry:
					return false
				expedition += 1
			FactTypes.GRAFT_CHOSEN:
				if graft != &"" or expedition != 1 or hungry or last_bill != 1 or not ChooseGraft.OPTIONS.has(StringName(args["token"])):
					return false
				graft = StringName(args["token"])
			FactTypes.ROAD_TAKEN:
				crossings += 1
			FactTypes.EYE_WATCHED:
				if graft != ChooseGraft.LAMP or watched == crossings or args["crossing"] != str(crossings) or not args["gaze"] in ["inside", "road"]:
					return false
				watched = crossings
			FactTypes.ARM_KEPT:
				if graft != ChooseGraft.GLOVE or String(args["amount"]).to_int() <= 0:
					return false
			FactTypes.HUNGER_DUE:
				if last_bill == expedition or str(expedition) != args["expedition"]:
					return false
				if expedition == 1 and args["keepsake"] == "":
					return false
				hungry = true
				last_bill = expedition
			FactTypes.CARRIAGE_ATE:
				if not hungry or str(expedition) != args["expedition"]:
					return false
				if (args["visitor"] == "") == (args["item"] == ""):
					return false
				hungry = false
			# Each once, in the order of the stage (card #179).
			FactTypes.PIECE_SET:
				if pieces_set >= RunRules.STAGE_ORDER.size() or StringName(args["piece"]) != RunRules.STAGE_ORDER[pieces_set]:
					return false
				pieces_set += 1
			FactTypes.CURTAIN_FELL:
				if fell or pieces_set < RunRules.STAGE_ORDER.size():
					return false
				fell = true
			FactTypes.RUN_ENDED:
				# The curtain ends the run in one way or the other, and nothing else does so.
				if fell != (StringName(args["ending"]) in [FactTypes.CURTAIN, FactTypes.REPLACED]):
					return false
				if args["ending"] == FactTypes.STARVED:
					if not hungry or expedition == 1:
						return false
					hungry = false
		if type == FactTypes.LOOKOUT_TOLD and not Lookout.SIGHTS.has(StringName(args["sight"])):
			return false
		if type == FactTypes.NIGHT_DECIDED and not [DecideNight.STAYS, DecideNight.GOES].has(StringName(args["choice"])):
			return false
		if type == FactTypes.RUN_ENDED and not FactTypes.ENDINGS.has(StringName(args["ending"])):
			return false
	# Down by some teeth only with the rope on the winch, and all the way only at the end.
	if fell and not _ended(data):
		return false
	if data["curtain"] > 0 and pieces_set < RunRules.STAGE_ORDER.size():
		return false
	return not hungry or (data["region"] == "" and data["incoming"].is_empty() and not _ended(data))


# Either standing, with nothing left of any road, or on a road out in a region,
# to a point other than the one it left and with some of the road still to go: a
# road with nothing left would have arrived, unless the Apresentador reached the
# carriage in that same instant.
static func _is_road(data: Dictionary) -> bool:
	if not (_has_strings(data, ["road", "road_to"]) and _is_count(data.get("road_steps")) and _is_count(data.get("road_left")) and data.get("road_lit") is bool):
		return false
	if data["road"] == "":
		return data["road_to"] == "" and data["road_steps"] == 0 and data["road_left"] == 0 and not data["road_lit"]
	if data["region"] == "" or data["road_to"] == "" or data["road_to"] == data["map_node"]:
		return false
	if data["road_left"] == 0 and not _stands_still(data):
		return false
	return data["road_left"] <= data["road_steps"] and data["road_steps"] <= MOST_TIME_OF_DAY


# Whether the run stopped at an instant with things still due in it, as the end of
# the road: the Apresentador waits, or he took the player (card #160).
static func _stands_still(data: Dictionary) -> bool:
	var pursuit: Variant = data.get("pursuit")
	return pursuit is Dictionary and pursuit.get("phase") == String(Pursuit.TAKING)


# Nobody at the watch, or one of the run who rides inside, out in a region, with
# time left to the next look, unless the run stands still. What was seen belongs to
# someone; the time runs on without anybody.
static func _is_lookout(data: Dictionary) -> bool:
	var lookout: Variant = data.get("lookout")
	if not (lookout is Dictionary and _has_strings(lookout, ["visitor", "saw"]) and _is_count(lookout.get("left"))):
		return false
	if lookout["left"] > MOST_TIME_OF_DAY or (lookout["saw"] != "" and not Lookout.SIGHTS.has(StringName(lookout["saw"]))):
		return false
	if data["region"] == "":
		return lookout["visitor"] == "" and lookout["left"] == 0 and lookout["saw"] == ""
	if lookout["visitor"] == "":
		return lookout["saw"] == ""
	var visitor: Variant = data["visitors"].get(lookout["visitor"])
	if visitor == null or visitor["place"] != String(VisitorInstance.INSIDE):
		return false
	return lookout["left"] > 0 or _stands_still(data)


# Nobody behind the carriage, or the Apresentador out in a region with a way still
# to go, and time left in each phase that waits for it: one with none left would be
# in the next, and after his patience with the player there is none. A look is from the door's post; whether somebody at the door covers it
# is the rules' to say, which know who is still in the catalog.
static func _is_pursuit(data: Dictionary) -> bool:
	var pursuit: Variant = data.get("pursuit")
	if not (pursuit is Dictionary and _has_strings(pursuit, ["phase"]) and pursuit.get("watched") is bool):
		return false
	for field: String in ["distance", "left", "bows"]:
		if not _is_count(pursuit.get(field)) or pursuit[field] > MOST_TIME_OF_DAY:
			return false
	if pursuit["watched"] and (data["region"] == "" or data.get("post") != String(RunState.POST_DOOR)):
		return false
	var phase := StringName(pursuit["phase"])
	if phase == Pursuit.AWAY:
		return pursuit["distance"] == 0 and pursuit["left"] == 0 and pursuit["bows"] == 0
	if not Pursuit.PHASES.has(phase) or data["region"] == "" or pursuit["distance"] == 0:
		return false
	if phase == Pursuit.BOWING and pursuit["bows"] == 0:
		return false
	if phase == Pursuit.TAKING and pursuit["left"] == 0:
		return _ended(data)
	return (pursuit["left"] > 0) == Pursuit.COUNTED.has(phase)


static func _ended(data: Dictionary) -> bool:
	var facts: Variant = data.get("facts")
	if not facts is Array or (facts as Array).is_empty() or not (facts as Array)[-1] is Dictionary:
		return false
	return (facts as Array)[-1].get("type") == String(FactTypes.RUN_ENDED)


# Either no plan at all, or a pending plan of a visitor of the run, due ahead of
# the clock like a knock: one behind would come due on the first step.
static func _is_ignored_plan(data: Dictionary) -> bool:
	if not (data.get("ignored") is String and data.get("ignored_plan") is String and data.get("ignored_due") is int):
		return false
	if data["ignored"] == "":
		return data["ignored_plan"] == "" and data["ignored_due"] == RunState.NOTHING_DUE
	# Whoever plans something was ignored and is away from the door, and the
	# cloth let down sends a face at the window away (RunRules._cover_window).
	var visitor: Variant = (data["visitors"] as Dictionary).get(data["ignored"])
	if not (visitor is Dictionary and visitor.get("place") == String(VisitorInstance.AWAY)):
		return false
	if data.get("window_covered") == true and data["ignored_plan"] == String(RunState.IGNORED_AT_WINDOW):
		return false
	return RunState.IGNORED_PENDING.has(StringName(data["ignored_plan"])) and data["ignored_due"] > data["time_of_day"]


# At most one visitor on the roof, out in a region, with a noise ahead of the
# clock; and with nobody up there, no noise.
static func _is_stowaway(data: Dictionary) -> bool:
	var aboard := 0
	for visitor: Variant in (data["visitors"] as Dictionary).values():
		aboard += int(visitor["place"] == String(VisitorInstance.ON_ROOF))
	if aboard == 0:
		return data["next_noise"] == RunState.NO_NOISE
	return aboard == 1 and data["region"] != "" and data["next_noise"] > data["time_of_day"]


# The oil not counted yet is a new run's or one from before it, which the rules
# count on load. The numbers stay far below a product that wraps around, and the
# dark is part of the time out.
static func _is_lantern(data: Dictionary) -> bool:
	if not (data.get("oil") is int and data["oil"] >= RunState.OIL_NOT_COUNTED and data["oil"] <= MOST_TIME_OF_DAY):
		return false
	for field: String in ["lantern_lit", "lantern_at_window", "last_drop"]:
		if not data.get(field) is bool:
			return false
	for field: String in ["oil_steps", "steps_out", "steps_dark"]:
		if not _is_count(data.get(field)) or data[field] > MOST_TIME_OF_DAY:
			return false
	return data["steps_dark"] <= data["steps_out"]


# The carriage is either at the refuge (no region, no point) or on a point of a
# region whose world was drawn when it entered; the ids are checked against the
# catalog by the rules, which treat an unknown one as a map with nothing on it.
static func _is_place_on_map(data: Dictionary) -> bool:
	if not _has_strings(data, ["region", "map_node"]):
		return false
	if (data["region"] == "") != (data["map_node"] == ""):
		return false
	var regions: Variant = data.get("regions")
	if not regions is Dictionary:
		return false
	for id: Variant in regions:
		var region: Variant = regions[id]
		if not (id is String and region is Dictionary and _has_strings(region, ["region_id"])):
			return false
		if region["region_id"] != id or not (region as Dictionary).get("rumor_truths") is Dictionary:
			return false
		if not (region as Dictionary).get("siege_stop") is String:
			return false
		for rumor: Variant in region["rumor_truths"]:
			if not (rumor is String and region["rumor_truths"][rumor] is bool):
				return false
		if not _are_finds((region as Dictionary).get("finds")):
			return false
	return data["region"] == "" or (regions as Dictionary).has(data["region"])


static func _are_finds(finds: Variant) -> bool:
	if not finds is Dictionary:
		return false
	for stop: Variant in finds:
		if not (stop is String and finds[stop] is Dictionary):
			return false
		for find: Variant in finds[stop]:
			if not (find is String and finds[stop][find] is bool):
				return false
	return true


static func _is_count(value: Variant) -> bool:
	return value is int and value >= 0


static func _has_strings(data: Dictionary, keys: Array[String]) -> bool:
	for key: String in keys:
		if not data.get(key) is String:
			return false
	return true
