# The content catalog (docs/arquitetura.md, section 5): loads every definition
# under content/, indexes it by its stable id and validates it. The same
# validation runs in CI (tests/content/), so a broken id, reference or
# translation key fails the PR instead of the game. Errors are collected, not
# raised, so one run lists every problem at once.
class_name ContentDB
extends RefCounted

const ROOT := "res://content"
const SOURCE_TRANSLATION := "res://i18n/pt_BR.po"

# Every Def class and the prefix its ids carry. A Def class that is not listed
# here is reported, so a new type cannot skip the id rules.
const ID_PREFIXES := {
	&"VisitorDef": "visitor.",
	&"ConsequenceRuleDef": "rule.",
	&"InvestigationDef": "investigation.",
	&"TellDef": "tell.",
	&"BalanceDef": "balance.",
	&"PortraitDef": "portrait.",
	&"RegionDef": "region.",
	&"MapDef": "map.",
	&"MapNodeDef": "map_node.",
	&"RoadDef": "road.",
	&"RumorDef": "rumor.",
	&"StageDef": "stage.",
	&"ChoiceDef": "choice.",
	&"StopDef": "stop.",
	&"FindDef": "find.",
}

## The stage outside the refuge (card #127): the one stage that is of no region.
const REFUGE_STAGE := &"stage.refuge"

## The prefix of the options that were questions of a script before card #89.
const LEGACY_CHOICE_PREFIX := "question."

## Lowercase words joined by dots, at least two: visitor.hat_man, stop.feira.well.
const ID_PATTERN := "^[a-z][a-z0-9_]*(\\.[a-z0-9_]+)+$"

## What an opening condition may count: the facts RunRules records for an
## encounter at the door, before the visitor leaves it.
const ENCOUNTER_FACTS: Array[StringName] = [FactTypes.INVESTIGATED, FactTypes.QUESTION_ASKED]

## The sheet a map is drawn on, and how many drawings of places it has
## (game/map/map_paper.gd): what lies outside it would never show.
const MAP_AREA := Vector2i(640, 400)
const MAP_DRAWINGS := 5

var errors := PackedStringArray()
var _by_id: Dictionary[StringName, Resource] = {}
# Sorted once: the catalog never changes after it is built.
var _ids_in_order: Array[StringName] = []
var _balance: BalanceDef
# Listed once too: the rules ask who knocks at every step of the time, and going
# through the whole catalog each time was near half of what a step cost.
var _visitors: Array[VisitorDef] = []
var _investigations: Array[InvestigationDef] = []
# The regions whose maps list each point and each road, and how many regions use each
# map and each stage, found before the checks: a point or road on no map, a
# point on the maps of two regions, a map no region or two regions use, a stage no region uses
# (but the refuge's), or a rumor about a point on no map is an error. And which
# points have each stop: none, or more than one, is an error too.
# A map no region uses counts as one of its own, so its
# points are on a map, and it is reported once, as the map it is.
var _maps_by_node: Dictionary[StringName, Dictionary] = {}
var _maps_by_road: Dictionary[StringName, Dictionary] = {}
var _regions_by_map: Dictionary[StringName, int] = {}
var _regions_by_stage: Dictionary[StringName, int] = {}
var _nodes_by_stop: Dictionary[StringName, Array] = {}
# stop id -> {find id: the rumors that speak of it}.
var _rumors_by_stop: Dictionary[StringName, Dictionary] = {}
# Built once, since the catalog never changes: the map screen asks on every
# change of the run.
var _rumors_by_region: Dictionary[StringName, Array] = {}
# Filled by RunRules on the first ask, since it comes from the catalog alone:
# the patience the time leaves each visitor away from the door (card #91), by
# visitor and actions taken in the encounter ("<id>@<n>"), asked ten times a
# second, and in every replay of the simulator.
var patience_reserves: Dictionary[StringName, int] = {}


## Loads every .tres under root and checks translation keys against pt_BR, the
## source language (section 10).
static func load_dir(root: String = ROOT) -> ContentDB:
	var defs: Array[Resource] = []
	var problems := PackedStringArray()
	for path: String in _resource_paths(root):
		var resource := load(path)
		if resource == null:
			problems.append("%s: cannot be loaded" % path)
		else:
			defs.append(resource)
	var translation: Translation = null
	if ResourceLoader.exists(SOURCE_TRANSLATION):
		translation = load(SOURCE_TRANSLATION) as Translation
	var db := from_defs(defs, translation)
	db.errors = problems + db.errors
	return db


## Indexes every definition first and checks them after, so a condition can
## name an id defined in any file.
static func from_defs(defs: Array[Resource], translation: Translation) -> ContentDB:
	var db := ContentDB.new()
	if translation == null:
		db.errors.append("%s: the pt_BR translation cannot be loaded" % SOURCE_TRANSLATION)
	var regex := RegEx.create_from_string(ID_PATTERN)
	for def: Resource in defs:
		var type := _type_of(def)
		if not ID_PREFIXES.has(type):
			db.errors.append("%s: not a content definition" % _describe(def))
			continue
		var id: StringName = def.get(&"id")
		if regex.search(String(id)) == null or not String(id).begins_with(ID_PREFIXES[type]):
			db.errors.append("%s: id must be lowercase and start with %s" % [id, ID_PREFIXES[type]])
		if db._by_id.has(id):
			db.errors.append("%s: id is used twice" % id)
			continue
		db._by_id[id] = def
	db._index_choices(regex)
	db._ids_in_order.assign(db._by_id.keys())
	db._ids_in_order.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id: StringName in db._ids_in_order:
		if db._by_id[id] is VisitorDef:
			db._visitors.append(db._by_id[id])
		elif db._by_id[id] is InvestigationDef:
			db._investigations.append(db._by_id[id])
	# Found before the checks, which compare each visitor's quirks with it.
	var balances := 0
	for id: StringName in db._ids_in_order:
		if db._by_id[id] is BalanceDef:
			balances += 1
			db._balance = db._by_id[id]
	if balances != 1:
		db.errors.append("the catalog needs exactly one balance, it has %d" % balances)
	var owners := {}
	for region: RegionDef in db.regions():
		for map: MapDef in region.every_map():
			owners[map.id] = region.id
	for id: StringName in db._ids_in_order:
		if db._by_id[id] is MapDef:
			for node: MapNodeDef in _distinct((db._by_id[id] as MapDef).nodes):
				(db._maps_by_node.get_or_add(node.id, {}) as Dictionary)[owners.get(id, id)] = true
			for road: RoadDef in _distinct((db._by_id[id] as MapDef).roads):
				(db._maps_by_road.get_or_add(road.id, {}) as Dictionary)[owners.get(id, id)] = true
		elif db._by_id[id] is RegionDef:
			var region := db._by_id[id] as RegionDef
			for map: MapDef in region.every_map():
				db._regions_by_map[map.id] = db._regions_by_map.get(map.id, 0) + 1
			if region.stage != null:
				db._regions_by_stage[region.stage.id] = db._regions_by_stage.get(region.stage.id, 0) + 1
		elif db._by_id[id] is MapNodeDef:
			var node := db._by_id[id] as MapNodeDef
			if node.stop != null:
				db._nodes_by_stop.get_or_add(node.stop.id, []).append(node.id)
	db._index_rumors()
	for id: StringName in db._ids_in_order:
		db.errors.append_array(db._check(db._by_id[id], translation))
	return db


func visitor(id: StringName) -> VisitorDef:
	return _by_id.get(id) as VisitorDef


## Every visitor, in id order.
func visitors() -> Array[VisitorDef]:
	return _visitors.duplicate()


## An option of a visitor's talk at the door (card #89).
func choice(id: StringName) -> ChoiceDef:
	return _by_id.get(id) as ChoiceDef


func investigation(id: StringName) -> InvestigationDef:
	return _by_id.get(id) as InvestigationDef


## Every investigation action, in id order.
func investigations() -> Array[InvestigationDef]:
	return _investigations.duplicate()


func tell(id: StringName) -> TellDef:
	return _by_id.get(id) as TellDef


## The numbers of the door. Null only in a catalog that has errors.
func balance() -> BalanceDef:
	return _balance


## The rules checked at this checkpoint, in id order, so they fire the same way
## on every PC and in the simulator.
func rules_at(checkpoint: StringName) -> Array[ConsequenceRuleDef]:
	var found: Array[ConsequenceRuleDef] = []
	for id: StringName in _ids_in_order:
		var rule := _by_id[id] as ConsequenceRuleDef
		if rule != null and rule.checkpoint == checkpoint:
			found.append(rule)
	return found


## What stands outside the carriage at the refuge, or null in a catalog without it.
func refuge_stage() -> StageDef:
	return _by_id.get(REFUGE_STAGE) as StageDef


func region(id: StringName) -> RegionDef:
	return _by_id.get(id) as RegionDef


## Every region, in id order.
func regions() -> Array[RegionDef]:
	var found: Array[RegionDef] = []
	for id: StringName in _ids_in_order:
		if _by_id[id] is RegionDef:
			found.append(_by_id[id])
	return found


func road(id: StringName) -> RoadDef:
	return _by_id.get(id) as RoadDef


func map_node(id: StringName) -> MapNodeDef:
	return _by_id.get(id) as MapNodeDef


func stop(id: StringName) -> StopDef:
	return _by_id.get(id) as StopDef


func find(id: StringName) -> FindDef:
	return _by_id.get(id) as FindDef


func rumor(id: StringName) -> RumorDef:
	return _by_id.get(id) as RumorDef


## The rumors about the points of this region's map, in id order: the order
## the world draws their truth in, whatever order they are heard in.
func rumors_of(region_id: StringName) -> Array[RumorDef]:
	var found: Array[RumorDef] = []
	found.assign(_rumors_by_region.get(region_id, []))
	return found


# An option lives inside its visitor's .tres (ChoiceDef, card #89), so it reaches
# the catalog through the visitor's talk; indexed like a file of its own, it gets
# the same id checks and can be named by facts and condition filters. The same
# resource met twice (one option offered on several lines) is one option;
# another with its id is a repeated id. The questions of the script before #89
# became options and keep their "question." ids, which saved facts name.
func _index_choices(regex: RegEx) -> void:
	var visitors: Array[VisitorDef] = []
	for def: Resource in _by_id.values():
		if def is VisitorDef:
			visitors.append(def)
	for visitor: VisitorDef in visitors:
		for said: LineDef in lines_of(visitor):
			for option: ChoiceDef in said.choices:
				if option == null or _by_id.get(option.id) == option:
					continue
				var id := String(option.id)
				if regex.search(id) == null or not (id.begins_with(ID_PREFIXES[&"ChoiceDef"]) or id.begins_with(LEGACY_CHOICE_PREFIX)):
					errors.append("%s: id must be lowercase and start with choice." % option.id)
				if _by_id.has(option.id):
					errors.append("%s: id is used twice" % option.id)
					continue
				_by_id[option.id] = option


## Every line of this visitor's talk, each once, from the greeting on through
## the options' next lines. A loop of lines cannot come from a .tres, which holds
## no loop of resources, but one built in code is walked once all the same.
static func lines_of(visitor: VisitorDef) -> Array[LineDef]:
	var found: Array[LineDef] = []
	var waiting: Array[LineDef] = []
	if visitor.greeting != null:
		waiting.append(visitor.greeting)
	while not waiting.is_empty():
		var said: LineDef = waiting.pop_front()
		if found.has(said):
			continue
		found.append(said)
		for option: ChoiceDef in said.choices:
			if option != null and option.next != null:
				waiting.append(option.next)
	return found


## The rumor that speaks of this find at this stop, or null when none does.
func rumor_of_find(stop_id: StringName, find_id: StringName) -> RumorDef:
	var rumors: Array = _rumors_by_stop.get(stop_id, {}).get(find_id, [])
	return rumors[0] if not rumors.is_empty() else null


func _index_rumors() -> void:
	for id: StringName in _ids_in_order:
		var told := _by_id[id] as RumorDef
		if told != null and told.find != null and told.node != null and told.node.stop != null:
			var by_find: Dictionary = _rumors_by_stop.get_or_add(told.node.stop.id, {})
			by_find.get_or_add(told.find.id, []).append(told)
	for def: RegionDef in regions():
		if def.map == null:
			continue
		var on_map := {}
		for node: MapNodeDef in def.every_node():
			on_map[node.id] = true
		var found: Array[RumorDef] = []
		for id: StringName in _ids_in_order:
			var rumor_def := _by_id[id] as RumorDef
			if rumor_def != null and rumor_def.node != null and on_map.has(rumor_def.node.id):
				found.append(rumor_def)
		_rumors_by_region[def.id] = found


func _check(def: Resource, translation: Translation) -> PackedStringArray:
	var problems := PackedStringArray()
	if def is VisitorDef:
		var visitor_def := def as VisitorDef
		for key: String in [visitor_def.name_key, visitor_def.held_line_key]:
			problems.append_array(_check_key(visitor_def.id, key, translation))
		if visitor_def.bench_line_key != "":
			problems.append_array(_check_key(visitor_def.id, visitor_def.bench_line_key, translation))
		if visitor_def.lookout_keys().any(func(key: String) -> bool: return key != ""):
			if not visitor_def.can_keep_watch():
				problems.append("%s: a visitor has all four words of the watch or none" % visitor_def.id)
			for key: String in visitor_def.lookout_keys():
				if key != "":
					problems.append_array(_check_key(visitor_def.id, key, translation))
		if visitor_def.again_keys().any(func(key: String) -> bool: return key != ""):
			if visitor_def.again_keys().has(""):
				problems.append("%s: a visitor remembers all four ways they left the door or none" % visitor_def.id)
			for key: String in visitor_def.again_keys():
				if key != "":
					problems.append_array(_check_key(visitor_def.id, key, translation))
		if visitor_def.morning_key != "":
			problems.append_array(_check_key(visitor_def.id, visitor_def.morning_key, translation))
		for key: String in visitor_def.fire_lines:
			problems.append_array(_check_key(visitor_def.id, key, translation))
		var rumors: Array[String] = [visitor_def.quirk_rumor_key, visitor_def.sore_rumor_key, visitor_def.lie_rumor_key]
		if rumors.any(func(key: String) -> bool: return key != ""):
			if not visitor_def.has_rumors():
				problems.append("%s: a visitor has all three rumors or none" % visitor_def.id)
			for key: String in rumors:
				if key != "":
					problems.append_array(_check_key(visitor_def.id, key, translation))
		if not VisitorDef.HELD_REACTIONS.has(visitor_def.held_reaction):
			problems.append("%s: held reaction '%s' is none of %s" % [visitor_def.id, visitor_def.held_reaction, VisitorDef.HELD_REACTIONS])
		if visitor_def.patience < 1:
			problems.append("%s: patience below one" % visitor_def.id)
		if visitor_def.seconds_per_patience < 0.0:
			problems.append("%s: a pace of patience below zero" % visitor_def.id)
		if visitor_def.sore_point != null:
			problems.append_array(_check_refs(visitor_def.id, [visitor_def.sore_point]))
		problems.append_array(_check_refs(visitor_def.id, visitor_def.quirks))
		if visitor_def.portrait != null:
			problems.append_array(_check_refs(visitor_def.id, [visitor_def.portrait]))
		if visitor_def.voice != null:
			problems.append_array(check_voice(visitor_def.id, visitor_def.voice))
		if visitor_def.body != null:
			problems.append_array(check_body(visitor_def.id, visitor_def.body))
		if _balance != null and visitor_def.quirks.size() > _balance.human_max_false_tells:
			problems.append("%s: %d quirks, a human shows at most %d" % [visitor_def.id, visitor_def.quirks.size(), _balance.human_max_false_tells])
		problems.append_array(_check_dialogue(visitor_def, translation))
	elif def is ChoiceDef:
		problems.append_array(_check_choice(def as ChoiceDef, translation))
	elif def is InvestigationDef:
		var action := def as InvestigationDef
		problems.append_array(_check_key(action.id, action.name_key, translation))
		if action.choice_effect != &"" and action.choice_effect != ChoiceDef.SAY and action.choice_effect != ChoiceDef.WAIT:
			problems.append("%s: no option of the talk is '%s'" % [action.id, action.choice_effect])
		elif action.choice_effect != &"" and _actions_of_effect(action.choice_effect) > 1:
			problems.append("%s: another investigation is '%s' too" % [action.id, action.choice_effect])
		if action.patience_cost < 0:
			problems.append("%s: patience cost below zero" % action.id)
		if action.oil_cost < 0:
			problems.append("%s: oil cost below zero" % action.id)
		if (action.oil_cost > 0 or action.needs_light) and not action.searches_stop:
			problems.append("%s: only a search of a stop burns or needs oil" % action.id)
		if action.post != &"" and not RunState.POSTS.has(action.post):
			problems.append("%s: unknown post '%s'" % [action.id, action.post])
	elif def is TellDef:
		var tell := def as TellDef
		if tell.revealed_by.is_empty() and not tell.shown_by_lightning:
			problems.append("%s: no action reveals it" % tell.id)
		problems.append_array(_check_refs(tell.id, tell.revealed_by))
		if tell.told_key != "":
			problems.append_array(_check_key(tell.id, tell.told_key, translation))
		if tell.beside_key != "":
			problems.append_array(_check_key(tell.id, tell.beside_key, translation))
	elif def is BalanceDef:
		var numbers := def as BalanceDef
		if not numbers.first_keepsake.is_empty():
			problems.append_array(_check_key(numbers.id, numbers.first_keepsake, translation))
			var order := numbers.meal_order.duplicate()
			order.sort()
			if order != PackedStringArray(["cargo", "keepsake", "visitor"]):
				problems.append("%s: the meal order needs each category once" % numbers.id)
		problems.append_array(_check_refs(numbers.id, numbers.impostor_tells))
		var available := numbers.guaranteed_slots().size()
		if numbers.impostor_min_tells < 1 or numbers.impostor_min_tells > available:
			problems.append("%s: impostors must show %d tells, the creature has %d outside the weather" % [numbers.id, numbers.impostor_min_tells, available])
		if numbers.human_max_false_tells < 0 or numbers.free_actions < 0 or numbers.insistence_step < 0:
			problems.append("%s: a number below zero" % numbers.id)
		if numbers.hook_follow_share + numbers.hook_lost_share > 1.0:
			problems.append("%s: the hook's follow and lost shares pass one together" % numbers.id)
		if numbers.seconds_per_oil < 0.0 or numbers.strain_per_length < 0.0 or numbers.strain_per_minute < 0.0:
			problems.append("%s: the time gives oil back or the expedition strains below zero" % numbers.id)
		if numbers.lantern_oil < 1 or numbers.oil_per_length < 0:
			problems.append("%s: the lantern holds no oil or a road gives it back" % numbers.id)
		if numbers.flame_low_from <= 0.0 or numbers.flame_low_from >= numbers.flame_dying_from:
			problems.append("%s: the flame must start full, then burn low, then die" % numbers.id)
		if numbers.dry_chance + numbers.rain_chance > 1.0:
			problems.append("%s: the dry and rain chances pass one together" % numbers.id)
		if minf(numbers.lightning_every_dry, minf(numbers.lightning_every_rain, numbers.lightning_every_storm)) < 0.0:
			problems.append("%s: a lightning gap below zero" % numbers.id)
		if numbers.sigh_every <= 0.0 or numbers.sigh_every > 1.0:
			problems.append("%s: a sigh must come between none and one point of patience" % numbers.id)
		if numbers.door_seconds_per_action < 0.0:
			problems.append("%s: the seconds of door for each action are below zero" % numbers.id)
		if mini(mini(numbers.ignored_leave_weight, numbers.ignored_wait_weight), mini(numbers.ignored_window_weight, numbers.ignored_later_weight)) < 0 or numbers.ignored_grudge < 0:
			problems.append("%s: what an ignored visitor does weighs below zero" % numbers.id)
		if numbers.ignored_return_least < 0.0 or numbers.ignored_return_least > numbers.ignored_return_most:
			problems.append("%s: an ignored visitor must come back between least and most seconds" % numbers.id)
		if numbers.window_face_seconds <= 0.0:
			problems.append("%s: the face at the window must stay a while" % numbers.id)
		if numbers.stowaway_chance < 0.0 or numbers.stowaway_chance > 1.0:
			problems.append("%s: the chance of a stowaway is not between 0 and 1" % numbers.id)
		if numbers.noise_least <= 0.0 or numbers.noise_least > numbers.noise_most:
			problems.append("%s: the stowaway's noises must come between least and most seconds" % numbers.id)
		problems.append_array(_check_pursuit(numbers))
		problems.append_array(_check_lookout(numbers))
	elif def is PortraitDef:
		problems.append_array(check_portrait(def as PortraitDef))
	elif def is RegionDef:
		var region_def := def as RegionDef
		problems.append_array(_check_key(region_def.id, region_def.name_key, translation))
		if region_def.map == null:
			problems.append("%s: it has no map" % region_def.id)
		else:
			problems.append_array(_check_refs(region_def.id, [region_def.map] + region_def.later_maps))
		if region_def.dark_strain_factor < 0.0 or region_def.dark_knock_factor < 0.0:
			problems.append("%s: its dark weighs below zero" % region_def.id)
		if region_def.stage == null:
			problems.append("%s: it has no stage" % region_def.id)
		else:
			problems.append_array(_check_refs(region_def.id, [region_def.stage]))
			if region_def.stage.id == REFUGE_STAGE:
				problems.append("%s: its stage is the refuge's" % region_def.id)
	elif def is StageDef:
		problems.append_array(_check_stage(def as StageDef))
		if (def as StageDef).id != REFUGE_STAGE and _regions_by_stage.get((def as StageDef).id, 0) == 0:
			problems.append("%s: no region uses it" % (def as StageDef).id)
	elif def is MapDef:
		problems.append_array(_check_map(def as MapDef))
	elif def is MapNodeDef:
		var node := def as MapNodeDef
		problems.append_array(_check_key(node.id, node.name_key, translation))
		if not Rect2i(Vector2i.ZERO, MAP_AREA).has_point(node.position):
			problems.append("%s: drawn at %s, outside the 640×400 sheet" % [node.id, node.position])
		if not Rect2i(Vector2i.ZERO, MAP_AREA).has_point(node.note_position):
			problems.append("%s: its slip is at %s, outside the 640×400 sheet" % [node.id, node.note_position])
		if node.drawing < -1 or node.drawing >= MAP_DRAWINGS:
			problems.append("%s: the sheet has no drawing %d" % [node.id, node.drawing])
		var maps: int = _maps_by_node.get(node.id, {}).size()
		if maps == 0:
			problems.append("%s: it is on no map" % node.id)
		elif maps > 1:
			problems.append("%s: it is on the maps of more than one region" % node.id)
		if node.stop != null:
			problems.append_array(_check_refs(node.id, [node.stop]))
	elif def is StopDef:
		problems.append_array(_check_stop(def as StopDef))
	elif def is FindDef:
		var find_def := def as FindDef
		if not find_def.cargo_name_key.is_empty():
			problems.append_array(_check_key(find_def.id, find_def.cargo_name_key, translation))
			if find_def.show_piece != &"" or find_def.oil_gain != 0:
				problems.append("%s: props and immediate supplies cannot occupy cargo slots" % find_def.id)
		if find_def.page_trade != null:
			problems.append_array(_check_refs(find_def.id, [find_def.page_trade]))
			if find_def.page_trade.effect != ChoiceDef.GIVE_ITEM or find_def.cargo_name_key.is_empty():
				problems.append("%s: page payment needs cargo and an item choice" % find_def.id)
		if find_def.arm_keeps > 0 and (find_def.show_piece != &"" or find_def.arm_keeps >= find_def.oil_gain):
			problems.append("%s: the arm needs a bonus supply with a positive remainder" % find_def.id)
		if find_def.texture == null:
			problems.append("%s: it has no image" % find_def.id)
		if find_def.height <= 0.0:
			problems.append("%s: it needs a height above zero" % find_def.id)
	elif def is RoadDef:
		var road_def := def as RoadDef
		if _maps_by_road.get(road_def.id, {}).is_empty():
			problems.append("%s: it is on no map" % road_def.id)
		if not Rect2i(Vector2i.ZERO, MAP_AREA).has_point(road_def.bend):
			problems.append("%s: it bends at %s, outside the 640×400 sheet" % [road_def.id, road_def.bend])
		if road_def.kind != &"" and not RoadDef.KINDS.has(road_def.kind):
			problems.append("%s: unknown road kind '%s'" % [road_def.id, road_def.kind])
		if road_def.length < 0:
			problems.append("%s: length below zero" % road_def.id)
		if road_def.length == 0 and road_def.to != null and road_def.to.stop != null:
			problems.append("%s: only the stretch to a crossroads has no length" % road_def.id)
		if road_def.seconds < 1:
			problems.append("%s: it takes less than a second" % road_def.id)
		if road_def.from == null or road_def.to == null:
			problems.append("%s: it needs a point at each end" % road_def.id)
		elif road_def.from.id == road_def.to.id:
			problems.append("%s: it starts and ends at the same point" % road_def.id)
		else:
			problems.append_array(_check_refs(road_def.id, [road_def.from, road_def.to]))
	elif def is RumorDef:
		var rumor_def := def as RumorDef
		problems.append_array(_check_key(rumor_def.id, rumor_def.note_key, translation))
		if rumor_def.node == null:
			problems.append("%s: it is about no point" % rumor_def.id)
		else:
			problems.append_array(_check_refs(rumor_def.id, [rumor_def.node]))
			if _maps_by_node.get(rumor_def.node.id, {}).is_empty():
				problems.append("%s: its point is on no map" % rumor_def.id)
		if rumor_def.find != null:
			problems.append_array(_check_refs(rumor_def.id, [rumor_def.find]))
			if not _lies_at(rumor_def.find, rumor_def.node):
				problems.append("%s: %s is not among the finds of its point" % [rumor_def.id, rumor_def.find.id])
	elif def is ConsequenceRuleDef:
		var rule := def as ConsequenceRuleDef
		if not Checkpoints.is_known(rule.checkpoint):
			problems.append("%s: unknown checkpoint '%s'" % [rule.id, rule.checkpoint])
		problems.append_array(_check_condition(rule.id, rule.condition))
	return problems


## What is wrong with a portrait, empty when nothing is. The variant's eye box
## is laid over the base, and the lantern reads the normal map at the same
## pixel: the three images must line up, and the eyes be in them. Public because
## the portrait scene asks it too: the game only logs catalog errors.
static func check_portrait(portrait: PortraitDef) -> PackedStringArray:
	var problems := PackedStringArray()
	var images := {&"texture": portrait.texture, &"eyes_closed": portrait.eyes_closed, &"normal_map": portrait.normal_map}
	for name: StringName in images:
		if images[name] == null:
			problems.append("%s: the %s image is missing" % [portrait.id, name])
	if portrait.texture == null:
		return problems
	var size := Vector2i(portrait.texture.get_size())
	for name: StringName in [&"eyes_closed", &"normal_map"]:
		var other: Texture2D = images[name]
		if other != null and Vector2i(other.get_size()) != size:
			var other_size := Vector2i(other.get_size())
			problems.append("%s: %s is %d×%d, the portrait is %d×%d" % [portrait.id, name, other_size.x, other_size.y, size.x, size.y])
	var eyes := portrait.eye_rect
	if eyes.size.x < 1 or eyes.size.y < 1 or not Rect2i(Vector2i.ZERO, size).encloses(eyes):
		problems.append("%s: the eye box is not inside the portrait" % portrait.id)
	var points_inside := portrait.eye_points.size() == 2
	for point: Vector2 in portrait.eye_points:
		points_inside = points_inside and Rect2(eyes).grow(0.5).has_point(point)
	if not points_inside:
		problems.append("%s: the eye points must be two, inside the eye box" % portrait.id)
	if portrait.shoulders <= 0.0 or portrait.shoulders >= 1.0:
		problems.append("%s: shoulders must be between 0 and 1" % portrait.id)
	return problems


## A body the bench can seat (card #126): with its model and both paints, laid out
## alike, or the blink would scramble the face. The bones and the pose inside the
## model are checked on the game's own bodies (tests/content/test_catalog.gd). Public because the bench asks it
## too: the game only logs catalog errors.
static func check_body(owner: StringName, body: BodyDef) -> PackedStringArray:
	var problems := PackedStringArray()
	if body.model == null:
		problems.append("%s: the body has no model" % owner)
	if body.albedo == null or body.eyes_closed == null:
		problems.append("%s: the body needs its paint with the eyes open and closed" % owner)
	elif body.albedo.get_size() != body.eyes_closed.get_size():
		problems.append("%s: the body's two paints differ in size" % owner)
	return problems


## A voice the door can speak with (card #111): a murmur that repeats, or it would
## fall silent in the middle of a long line. Public because the door asks it too:
## the game only logs catalog errors.
static func check_voice(owner: StringName, voice: VoiceDef) -> PackedStringArray:
	var problems := PackedStringArray()
	var wav := voice.murmur as AudioStreamWAV
	if voice.murmur == null:
		problems.append("%s: the voice has no murmur" % owner)
	elif wav != null and wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		problems.append("%s: the voice's murmur does not repeat" % owner)
	return problems


# A layer the carriage could never see costs panels and shows the void around
# it: no image, no size, sunk whole under the ground, or standing where the fog
# already hides everything.
static func _check_stage(stage: StageDef) -> PackedStringArray:
	var problems := PackedStringArray()
	if stage.sky == null:
		problems.append("%s: it has no sky" % stage.id)
	if stage.fog_begin < 0.0 or stage.fog_end <= stage.fog_begin:
		problems.append("%s: the fog must end past where it begins" % stage.id)
	problems.append_array(_check_layers(stage.id, stage.layers))
	problems.append_array(_check_fog(stage.id, stage.layers, stage))
	return problems


static func _check_fog(owner: StringName, layers: Array[StageLayerDef], stage: StageDef) -> PackedStringArray:
	var problems := PackedStringArray()
	for index: int in layers.size():
		if layers[index] != null and layers[index].distance >= stage.fog_end:
			problems.append("%s: layer %d stands where the fog already hides everything" % [owner, index])
	return problems


# The layers of a stage or of a stop.
static func _check_layers(owner: StringName, layers: Array[StageLayerDef]) -> PackedStringArray:
	var problems := PackedStringArray()
	if layers.is_empty():
		problems.append("%s: it has no layers" % owner)
	for index: int in layers.size():
		var layer := layers[index]
		if layer == null:
			problems.append("%s: layer %d is empty" % [owner, index])
			continue
		if layer.texture == null:
			problems.append("%s: layer %d has no image" % [owner, index])
		if layer.distance <= 0.0 or layer.height <= 0.0:
			problems.append("%s: layer %d needs a distance and a height above zero" % [owner, index])
		elif layer.rise <= -layer.height:
			problems.append("%s: layer %d is sunk whole under the ground" % [owner, index])
	return problems


# A find nothing shows, or painted outside the view, would leave the player
# searching for nothing.
func _check_stop(stop_def: StopDef) -> PackedStringArray:
	var problems := PackedStringArray()
	var nodes: Array = _nodes_by_stop.get(stop_def.id, [])
	if nodes.is_empty():
		problems.append("%s: no point of a map has it" % stop_def.id)
	elif nodes.size() > 1:
		problems.append("%s: more than one point has it" % stop_def.id)
	problems.append_array(_check_layers(stop_def.id, stop_def.layers))
	for region_def: RegionDef in regions():
		var in_region := region_def.every_node().any(func(node: MapNodeDef) -> bool: return node.stop == stop_def)
		if in_region and region_def.stage != null:
			problems.append_array(_check_fog(stop_def.id, stop_def.layers, region_def.stage))
			if region_def.stage.in_3d and stop_def.model == null:
				problems.append("%s: the road is in 3D, and it has no model" % stop_def.id)
	if stop_def.model != null:
		problems.append_array(check_stop_model(stop_def))
	if stop_def.earth_height < 0.0:
		problems.append("%s: its earth stands under the ground" % stop_def.id)
	elif not stop_def.layers.is_empty() and stop_def.layers[0] != null and stop_def.earth_height > stop_def.layers[0].height:
		problems.append("%s: its earth stands taller than its painting" % stop_def.id)
	var painting: Texture2D = null
	if not stop_def.layers.is_empty() and stop_def.layers[0] != null:
		painting = stop_def.layers[0].texture
	var found: Array[FindDef] = []
	for index: int in stop_def.finds.size():
		var entry := stop_def.finds[index]
		if entry == null or entry.find == null:
			problems.append("%s: find %d is empty" % [stop_def.id, index])
			continue
		found.append(entry.find)
		if entry.trade != null:
			problems.append_array(_check_refs(stop_def.id, [entry.trade]))
			if entry.trade.effect != ChoiceDef.GIVE_OIL or entry.find.show_piece == &"" or entry.chance != 1.0:
				problems.append("%s: a trade needs a guaranteed prop and an oil choice" % stop_def.id)
		if painting != null and not Rect2i(Vector2i.ZERO, Vector2i(painting.get_size())).has_point(entry.at):
			problems.append("%s: %s lies outside the painting" % [stop_def.id, entry.find.id])
		if entry.turns_in_the_dark:
			problems.append_array(_check_turning(stop_def, entry))
		elif entry.revealed_by.is_empty() and not entry.shown_by_lightning:
			problems.append("%s: no search reveals %s" % [stop_def.id, entry.find.id])
		problems.append_array(_check_refs(stop_def.id, entry.revealed_by))
		for action: InvestigationDef in entry.revealed_by:
			if action != null and not action.searches_stop:
				problems.append("%s: %s does not search a stop, so it cannot reveal %s" % [stop_def.id, action.id, entry.find.id])
		var rumors: Array = _rumors_by_stop.get(stop_def.id, {}).get(entry.find.id, [])
		if rumors.size() > 1:
			problems.append("%s: more than one rumor speaks of %s" % [stop_def.id, entry.find.id])
	problems.append_array(_check_refs(stop_def.id, found))
	return problems


# What turns is seen from the arrival and taken only in the dark: a search or a
# flash that showed it would mean nothing (card #175).
func _check_turning(stop_def: StopDef, entry: StopFindDef) -> PackedStringArray:
	var problems := PackedStringArray()
	if stop_def.turn_seconds <= 0:
		problems.append("%s: %s goes round, and the stop does not turn" % [stop_def.id, entry.find.id])
	if not entry.in_plain_sight or entry.shown_by_lightning or not entry.revealed_by.is_empty():
		problems.append("%s: %s goes round, so it is in plain sight and no search shows it" % [stop_def.id, entry.find.id])
	return problems


## What the pieces and lights of a model have wrong, for the stops and for what the
## windows show of a road (RoadDef.sign_model); the scenes ask it too.
static func check_model(owner_id: StringName, model: StopModelDef) -> PackedStringArray:
	var problems := PackedStringArray()
	if model.pieces.is_empty():
		problems.append("%s: its model has no pieces" % owner_id)
	for index: int in model.pieces.size():
		if model.pieces[index] == null or model.pieces[index].model == null:
			problems.append("%s: piece %d of its model is empty" % [owner_id, index])
	for index: int in model.lights.size():
		if model.lights[index] == null or model.lights[index].reach <= 0.0:
			problems.append("%s: light %d of its model lights nothing" % [owner_id, index])
	return problems


## In 3D (card #184) a missing piece is a hole in the stop, and a find with no
## place or no model a flat picture hanging in the air. Public because the scene
## asks it too, and shows the painting instead: the game only logs catalog errors.
static func check_stop_model(stop_def: StopDef) -> PackedStringArray:
	var model := stop_def.model
	var problems := check_model(stop_def.id, model)
	if model.pieces.filter(func(piece: StopPieceDef) -> bool: return piece != null and piece.turns).size() > 1:
		problems.append("%s: more than one piece of its model turns" % stop_def.id)
	for entry: StopFindDef in stop_def.finds:
		if entry == null or entry.find == null:
			continue
		if entry.model_at == Vector2.INF:
			problems.append("%s: %s has no place on its model" % [stop_def.id, entry.find.id])
		if entry.find.model == null:
			problems.append("%s: %s has no model, and the stop is in 3D" % [stop_def.id, entry.find.id])
		if entry.turns_in_the_dark and not _carries(model, entry.tied_to):
			problems.append("%s: %s is tied to %s, and no piece that turns has it" % [stop_def.id, entry.find.id, entry.tied_to])
	return problems


static func _carries(model: StopModelDef, node_name: StringName) -> bool:
	for piece: StopPieceDef in model.pieces:
		if piece == null or piece.model == null or not piece.turns or piece.stays.has(node_name):
			continue
		var nodes := piece.model.get_state()
		for index: int in nodes.get_node_count():
			# Only what hangs right on the piece goes round (StopModel._set_turning).
			if nodes.get_node_name(index) == node_name and nodes.get_node_path(index, true) == ^".":
				return true
	return false


# The drawing is free, the graph is not: the carriage enters at the entry and
# goes back from it (RunRules.can_return_to_refuge), so every point must be a
# road away from it, every road must stay on the map, and two roads between the
# same points would make the road the screen offers (RunRules.road_to) ambiguous (one
# each way is fine where the map goes only forward).
func _check_map(map: MapDef) -> PackedStringArray:
	var problems := PackedStringArray()
	var regions_using: int = _regions_by_map.get(map.id, 0)
	if regions_using == 0:
		problems.append("%s: no region uses it" % map.id)
	elif regions_using > 1:
		problems.append("%s: more than one region uses it" % map.id)
	problems.append_array(_check_refs(map.id, map.nodes))
	problems.append_array(_check_refs(map.id, map.roads))
	var on_map := {}
	var drawn := {}
	for node: MapNodeDef in _distinct(map.nodes):
		on_map[node.id] = true
		if node.drawing >= 0 and drawn.has(node.drawing):
			problems.append("%s: two of its points are drawing %d" % [map.id, node.drawing])
		drawn[node.drawing] = true
	var links := {}
	var pairs := {}
	for road: RoadDef in _distinct(map.roads):
		if road.from == null or road.to == null or road.from.id == road.to.id:
			continue
		if not (on_map.has(road.from.id) and on_map.has(road.to.id)):
			problems.append("%s: %s leads to a point outside the map" % [map.id, road.id])
			continue
		var ends: Array[StringName] = [road.from.id, road.to.id]
		if String(ends[1]) < String(ends[0]) and not map.forward_only:
			ends.reverse()
		var pair := "%s %s" % ends
		if pairs.has(pair):
			problems.append("%s: two roads join %s and %s" % [map.id, ends[0], ends[1]])
		pairs[pair] = true
		for i: int in 2:
			if not links.has(ends[i]):
				links[ends[i]] = []
			(links[ends[i]] as Array).append(ends[1 - i])
	if map.entry == null:
		problems.append("%s: it has no entry" % map.id)
		return problems
	if not on_map.has(map.entry.id):
		problems.append("%s: the entry is not one of its points" % map.id)
		return problems
	var reached := {map.entry.id: true}
	var queue: Array[StringName] = [map.entry.id]
	while not queue.is_empty():
		for next: StringName in links.get(queue.pop_back(), []):
			if not reached.has(next):
				reached[next] = true
				queue.append(next)
	for id: StringName in on_map:
		if not reached.has(id):
			problems.append("%s: no road reaches %s from the entry" % [map.id, id])
	problems.append_array(_check_ways(map))
	return problems


# A map that goes only forward (card #167) never leaves the carriage with nowhere to go:
# each way out of the entry comes back to it, no way goes round without it, and a fork has
# the two sides the two windows show. So a search from each point ends at the entry.
func _check_ways(map: MapDef) -> PackedStringArray:
	var problems := PackedStringArray()
	if not map.forward_only:
		if map.besieged != null or map.last_chance:
			problems.append("%s: only a map that goes forward places its siege or keeps the pieces" % map.id)
		return problems
	if map.besieged != null and (not map.nodes.has(map.besieged) or map.besieged.stop == null):
		problems.append("%s: its siege needs one of its stops" % map.id)
	var out := {}
	for road: RoadDef in _distinct(map.roads):
		if road.from != null and road.to != null:
			(out.get_or_add(road.from.id, []) as Array).append(road.to.id)
	for node: MapNodeDef in _distinct(map.nodes):
		var ways: Array = out.get(node.id, [])
		if ways.is_empty():
			problems.append("%s: no road leaves %s" % [map.id, node.id])
		elif ways.size() > 2:
			problems.append("%s: %s forks in more than two" % [map.id, node.id])
		elif ways.size() == 2:
			if node.stop != null:
				problems.append("%s: %s forks at a stop, whose view takes a window" % [map.id, node.id])
			for road: RoadDef in _distinct(map.roads):
				if road.from == node and (road.sign_model == null or road.sign_model.lights.is_empty()):
					problems.append("%s: no window can show %s, which has no lit sign" % [map.id, road.id])
				elif road.from == node:
					problems.append_array(check_model(road.id, road.sign_model))
		if node != map.entry and _comes_round(node.id, map.entry.id, out):
			problems.append("%s: a way comes back to %s without the entry" % [map.id, node.id])
		if node != map.entry and not (map.roads.any(func(road: RoadDef) -> bool: return road != null and road.to == node)):
			problems.append("%s: no road goes to %s" % [map.id, node.id])
	return problems


static func _comes_round(start: StringName, entry: StringName, out: Dictionary) -> bool:
	var seen := {}
	var queue: Array = (out.get(start, []) as Array).duplicate()
	while not queue.is_empty():
		var at: StringName = queue.pop_back()
		if at == start:
			return true
		if at != entry and not seen.has(at):
			seen[at] = true
			queue.append_array(out.get(at, []))
	return false


static func _lies_at(find_def: FindDef, node: MapNodeDef) -> bool:
	if node == null or node.stop == null:
		return false
	return node.stop.finds.any(func(entry: StopFindDef) -> bool: return entry != null and entry.find == find_def)


# The non-empty references of a list, each once; _check_refs reports the rest.
static func _distinct(refs: Array) -> Array:
	var found := []
	var seen := {}
	for ref: Resource in refs:
		if ref != null and not seen.has(ref.get(&"id")):
			seen[ref.get(&"id")] = true
			found.append(ref)
	return found


# The dialogue of card #89, line by line: each says something, translated, and
# an option that costs patience needs the investigation it is. With a visitor
# who talks, asking and waiting are taken only through the options
# (RunRules.taken_in_dialogue), so the dialogue must ask somewhere and offer
# the "…" on every line with options: an impostor whose tells only asking or
# waiting shows would otherwise never show them (the N of the door). The
# options are checked on their own, as catalog entries (_check_choice).
func _check_dialogue(visitor: VisitorDef, translation: Translation) -> PackedStringArray:
	var problems := PackedStringArray()
	if visitor.greeting == null:
		return problems
	var asks := false
	for said: LineDef in lines_of(visitor):
		if said.page_keys.is_empty():
			problems.append("%s: a line of the talk says nothing" % visitor.id)
		for key: String in said.page_keys:
			problems.append_array(_check_key(visitor.id, key, translation))
		if said.slip_page_keys.is_empty() != (said.slip_tell == null) and not (said.tells_mania and said.slip_page_keys.is_empty()):
			problems.append("%s: a line's slip needs both its pages and its tell" % visitor.id)
		for key: String in said.slip_page_keys + said.bench_page_keys:
			problems.append_array(_check_key(visitor.id, key, translation))
		if said.slip_tell != null:
			problems.append_array(_check_refs(visitor.id, [said.slip_tell]))
		var waits := false
		for option: ChoiceDef in said.choices:
			if option == null:
				problems.append("%s: a line of the talk has an empty option" % visitor.id)
				continue
			var effect := StringName(option.effect)
			if option.patience_cost > 0 and (effect == ChoiceDef.SAY or effect == ChoiceDef.WAIT) and action_of_effect(effect) == null:
				problems.append("%s: costs patience, and no investigation is '%s'" % [option.id, effect])
			asks = asks or (effect == ChoiceDef.SAY and option.patience_cost > 0 and not option.opening)
			waits = waits or (effect == ChoiceDef.WAIT and option.patience_cost > 0 and not option.opening)
		if not said.choices.is_empty() and not waits:
			problems.append("%s: a line offers options and no '…' that waits" % visitor.id)
	if not asks:
		problems.append("%s: the talk never asks: no line costs patience to say" % visitor.id)
	return problems


# What an option says and does: a line needs an answer, ending needs none, the
# oil given is some oil with at most a farewell, and the opening comes with its
# condition. A condition counts only what an encounter records, or it would
# never hold (or always, with EXACTLY 0).
func _check_choice(option: ChoiceDef, translation: Translation) -> PackedStringArray:
	var problems := _check_key(option.id, option.text_key, translation)
	var effect := StringName(option.effect)
	if not ChoiceDef.TONES.has(StringName(option.tone)):
		problems.append("%s: unknown tone '%s'" % [option.id, option.tone])
	if not ChoiceDef.EFFECTS.has(effect):
		problems.append("%s: unknown effect '%s'" % [option.id, option.effect])
	if effect == ChoiceDef.SAY and option.next == null:
		problems.append("%s: a line with no answer" % option.id)
	if effect == ChoiceDef.END and option.next != null:
		problems.append("%s: the talk ends, and a line comes after it" % option.id)
	if effect == ChoiceDef.GIVE_OIL and option.oil < 1:
		problems.append("%s: gives no oil" % option.id)
	if effect == ChoiceDef.GIVE_OIL and option.next != null and not option.next.choices.is_empty():
		problems.append("%s: the visitor goes with the oil, and their line offers options" % option.id)
	if effect != ChoiceDef.GIVE_OIL and option.oil != 0:
		problems.append("%s: oil on an option that gives none" % option.id)
	if option.opening and option.condition == null:
		problems.append("%s: an opening with no condition" % option.id)
	if option.condition != null:
		problems.append_array(_check_condition(option.id, option.condition))
		for type: StringName in _fact_types_in(option.condition):
			if not ENCOUNTER_FACTS.has(type):
				problems.append("%s: the condition counts %s facts, which an encounter never records" % [option.id, type])
	return problems


## The investigation the options of the dialogue with this effect are
## (InvestigationDef.choice_effect), or null when none is. The catalog allows
## one per effect.
func action_of_effect(effect: StringName) -> InvestigationDef:
	for action: InvestigationDef in investigations():
		if action.choice_effect == effect:
			return action
	return null


func _actions_of_effect(effect: StringName) -> int:
	return investigations().filter(func(action: InvestigationDef) -> bool: return action.choice_effect == effect).size()


static func _fact_types_in(condition: ConditionDef) -> Array[StringName]:
	var types: Array[StringName] = []
	if condition is FactCountDef:
		types.append((condition as FactCountDef).fact_type)
	elif condition is AllOfDef or condition is AnyOfDef:
		for child: ConditionDef in condition.get(&"conditions"):
			types.append_array(_fact_types_in(child))
	elif condition is NotDef:
		types.append_array(_fact_types_in((condition as NotDef).condition))
	return types


static func _check_key(id: StringName, key: String, translation: Translation) -> PackedStringArray:
	if key.is_empty() or (translation != null and translation.get_message(key) == &""):
		return PackedStringArray(["%s: translation key '%s' is missing in pt_BR" % [id, key]])
	return PackedStringArray()


# Between definitions the reference is direct (section 5), so a .tres can point
# at a resource that never made it into content/; the run only knows ids, and
# an id outside the catalog would never be found.
func _check_refs(owner: StringName, refs: Array) -> PackedStringArray:
	var problems := PackedStringArray()
	var listed := {}
	for ref: Resource in refs:
		if ref == null:
			problems.append("%s: an empty reference" % owner)
			continue
		var id: StringName = ref.get(&"id")
		if _by_id.get(id) != ref:
			problems.append("%s: '%s' is not in the catalog" % [owner, id])
		if listed.has(id):
			problems.append("%s: '%s' is listed twice" % [owner, id])
		listed[id] = true
	return problems


func _check_condition(rule_id: StringName, condition: ConditionDef) -> PackedStringArray:
	var problems := PackedStringArray()
	if condition == null:
		problems.append("%s: a condition is missing" % rule_id)
	elif condition is FactCountDef:
		var count := condition as FactCountDef
		if not FactTypes.is_known(count.fact_type):
			problems.append("%s: unknown fact type '%s'" % [rule_id, count.fact_type])
		else:
			problems.append_array(_check_filter(rule_id, count))
		if count.count < 0:
			problems.append("%s: fact count below zero" % rule_id)
	elif condition is AllOfDef or condition is AnyOfDef:
		var children: Array[ConditionDef] = condition.get(&"conditions")
		if children.is_empty():
			problems.append("%s: AllOf/AnyOf without conditions" % rule_id)
		for child: ConditionDef in children:
			problems.append_array(_check_condition(rule_id, child))
	elif condition is NotDef:
		problems.append_array(_check_condition(rule_id, (condition as NotDef).condition))
	else:
		problems.append("%s: unknown condition %s" % [rule_id, _describe(condition)])
	return problems


# A filter key must be an arg the fact type carries, and a value that looks like
# an id (it has a known prefix) must be in the catalog: either typo would make
# the rule never fire, with nothing in the log.
func _check_filter(rule_id: StringName, count: FactCountDef) -> PackedStringArray:
	var problems := PackedStringArray()
	var carried: Array = FactTypes.ARGS[count.fact_type]
	for key: Variant in count.filter:
		if not carried.has(str(key)):
			problems.append("%s: %s facts carry no arg '%s'" % [rule_id, count.fact_type, key])
		var value := str(count.filter[key])
		for prefix: String in ID_PREFIXES.values() + [LEGACY_CHOICE_PREFIX]:
			if value.begins_with(prefix) and not _by_id.has(StringName(value)):
				problems.append("%s: filter names '%s', which is not in the catalog" % [rule_id, value])
	return problems


static func _type_of(def: Resource) -> StringName:
	var script := def.get_script() as Script
	return script.get_global_name() if script != null else &""


static func _describe(resource: Resource) -> String:
	return resource.resource_path if not resource.resource_path.is_empty() else str(resource)


# ResourceLoader.list_directory lists resources as load() sees them, so the
# .remap files of an exported game come back under their original names.
# Directories end with "/".
static func _resource_paths(root: String) -> PackedStringArray:
	var paths := PackedStringArray()
	for entry: String in ResourceLoader.list_directory(root):
		if entry.ends_with("/"):
			paths.append_array(_resource_paths(root.path_join(entry.trim_suffix("/"))))
		elif entry.ends_with(".tres") or entry.ends_with(".res"):
			paths.append(root.path_join(entry))
	return paths


static func _check_lookout(numbers: BalanceDef) -> PackedStringArray:
	var problems := PackedStringArray()
	# One who never errs, or always does, would be known by a single word.
	if numbers.lookout_wrong_human <= 0.0 or numbers.lookout_wrong_human > numbers.lookout_wrong_impostor or numbers.lookout_wrong_impostor >= 1.0:
		problems.append("%s: who keeps watch must err sometimes, an impostor no less than a human" % numbers.id)
	if numbers.lookout_late < 0.0 or numbers.lookout_late > 1.0 or numbers.lookout_late_seconds <= 0.0 or numbers.lookout_first_seconds <= 0.0:
		problems.append("%s: a look out must take a while, and be late by a chance" % numbers.id)
	if numbers.lookout_least <= 0.0 or numbers.lookout_least > numbers.lookout_most:
		problems.append("%s: who keeps watch must look between least and most seconds" % numbers.id)
	if numbers.lookout_near_seconds <= 0.0:
		problems.append("%s: near must be some way behind" % numbers.id)
	return problems


static func _check_pursuit(numbers: BalanceDef) -> PackedStringArray:
	var problems := PackedStringArray()
	if numbers.pursuit_start_seconds < 0.0 or numbers.pursuit_lead_seconds < 0.0 or numbers.pursuit_far_factor < 1.0:
		problems.append("%s: the pursuit starts, falls behind or comes from afar by less than nothing" % numbers.id)
	if numbers.pursuit_first_nearest <= 0.0:
		problems.append("%s: the first expedition must keep the Apresentador off the carriage" % numbers.id)
	if numbers.pursuit_wait_least < 0.0 or numbers.pursuit_wait_least > numbers.pursuit_wait_most:
		problems.append("%s: the Apresentador must come between least and most seconds" % numbers.id)
	if numbers.pursuit_taking_seconds <= 0.0:
		problems.append("%s: the Apresentador must give the player time to point at someone" % numbers.id)
	if numbers.pursuit_rest_least <= 0.0 or numbers.pursuit_rest_least > numbers.pursuit_rest_most:
		problems.append("%s: the Apresentador must rest between least and most seconds" % numbers.id)
	if numbers.bow_seconds.is_empty() or Array(numbers.bow_seconds).any(func(seconds: float) -> bool: return seconds <= 0.0):
		problems.append("%s: every look at the Apresentador must hold him a while" % numbers.id)
	return problems
