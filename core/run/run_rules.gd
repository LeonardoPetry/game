# The rules of one run (docs/arquitetura.md, sections 2 to 4). The screen hands
# over commands; this checks them against the RunState, records the facts and
# fires the consequence rules at their checkpoints, then tells the screen by
# signal. It never touches a Node, input or the global random generator, so the
# tests and the simulator run it without the game.
class_name RunRules
extends RefCounted

## A fact was added to the log.
signal fact_recorded(fact: Fact)
## A command changed the state; the screen asks again what the player perceives.
signal state_changed

## How a visitor at the door bears the investigation, from the patience spent
## (BalanceDef thresholds). The player reads the patience only through this:
## the number itself is never shown (card #45, decided on 15/12).
const MOOD_CALM := &"calm"
const MOOD_UNEASY := &"uneasy"
const MOOD_IMPATIENT := &"impatient"
const MOOD_AT_LIMIT := &"at_limit"

var state: RunState
var _content: ContentDB


func _init(content: ContentDB, run_state: RunState) -> void:
	_content = content
	state = run_state
	_draw_tells_saved_before_them()


## A new run: every visitor of the catalog waits outside, with the nature drawn
## from the visitors generator and an impostor's tells from the tells one.
static func start(content: ContentDB, run_seed: int) -> RunRules:
	var run_state := RunState.new(run_seed)
	var rng := run_state.rngs.get_rng(RunRngs.VISITORS)
	var tells_rng := run_state.rngs.get_rng(RunRngs.TELLS)
	# Drawn in id order, so the result does not depend on the order the catalog
	# found the files in.
	for def: VisitorDef in content.visitors():
		var nature := nature_for(rng.randf(), def.impostor_chance)
		var visitor := VisitorInstance.new(def.id, nature, VisitorInstance.OUTSIDE)
		# Drawn for humans too and thrown away, so the tells generator moves the
		# same whatever the natures came out (section 6).
		var tells := draw_tells(content.balance(), tells_rng)
		if nature == VisitorInstance.IMPOSTOR:
			visitor.tells = tells
		run_state.visitors[def.id] = visitor
	return RunRules.new(content, run_state)


## From N to all of the creature's tells, each at most once, in the order drawn.
## A partial Fisher-Yates with the run's generator: Array.shuffle would use the
## global one, which no save or simulator can replay.
static func draw_tells(balance: BalanceDef, rng: RandomNumberGenerator) -> Array[StringName]:
	if balance == null:
		return []
	# Sorted, so the draw does not depend on the order in the .tres.
	var pool := ids_of(balance.impostor_tells)
	var least := mini(balance.impostor_min_tells, pool.size())
	var size := rng.randi_range(least, pool.size())
	for i: int in size:
		var j := rng.randi_range(i, pool.size() - 1)
		var picked := pool[j]
		pool[j] = pool[i]
		pool[i] = picked
	return pool.slice(0, size)


## The nature for a roll in [0, 1]. randf() can return 1.0, so the top of the
## range is excluded by hand: a chance of 1.0 is always an impostor.
static func nature_for(roll: float, impostor_chance: float) -> StringName:
	if impostor_chance >= 1.0 or roll < impostor_chance:
		return VisitorInstance.IMPOSTOR
	return VisitorInstance.HUMAN


## Applies the command and returns true, or returns false and changes nothing
## when the command does not fit the state (a visitor who is not at the door).
func submit(command: Command) -> bool:
	var applied := false
	if command is OpenDoor:
		applied = _answer_door((command as OpenDoor).visitor_id, FactTypes.DOOR_OPENED, VisitorInstance.INSIDE)
	elif command is HoldDoor:
		applied = _answer_door((command as HoldDoor).visitor_id, FactTypes.DOOR_HELD, VisitorInstance.AWAY)
	elif command is IgnoreVisitor:
		applied = _answer_door((command as IgnoreVisitor).visitor_id, FactTypes.VISITOR_IGNORED, VisitorInstance.AWAY)
	elif command is Investigate:
		var investigate := command as Investigate
		applied = _investigate(investigate.visitor_id, investigate.action_id)
	elif command is StartNextDay:
		_start_next_day()
		applied = true
	elif command is ReturnToRefuge:
		# Not checked against where the carriage is: the RunState has no place
		# for it until the map and flow cards, which add the check.
		_record(FactTypes.REFUGE_RETURNED)
		_check_rules(Checkpoints.REFUGE_RETURN)
		applied = true
	else:
		push_error("RunRules has no rule for command %s" % command)
	if applied:
		state_changed.emit()
	return applied


## The visitor knocking now, or &"" when nobody is. For now the first one
## outside in id order; the door system that decides when each one knocks
## arrives with its card.
func visitor_at_door() -> StringName:
	for def: VisitorDef in _content.visitors():
		var visitor: VisitorInstance = state.visitors.get(def.id)
		if visitor != null and visitor.place == VisitorInstance.OUTSIDE:
			return def.id
	return &""


## The tells the player has seen on this visitor in the run, in the order
## seen. What the screen shows; the nature itself is never asked.
func seen_tells(visitor_id: StringName) -> Array[StringName]:
	var seen: Array[StringName] = []
	for fact: Fact in state.facts.entries():
		if fact.type == FactTypes.TELL_SEEN and fact.args.get("visitor") == visitor_id:
			seen.append(StringName(fact.args["tell"]))
	return seen


## Whether this action was taken on a visitor outside in their current
## encounter: what the screen keeps showing (the gap open, the lantern raised)
## until the visitor leaves the door. It answers for any visitor outside, so
## the screen asks it about visitor_at_door. The encounter's actions are the last
## actions_taken investigations of the visitor, since knock_again starts the
## count over and each investigation records exactly one fact.
func investigated_this_encounter(visitor_id: StringName, action_id: StringName) -> bool:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	if visitor == null or visitor.place != VisitorInstance.OUTSIDE:
		return false
	var left := visitor.actions_taken
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		if left == 0:
			break
		var fact := entries[i]
		if fact.type != FactTypes.INVESTIGATED or fact.args.get("visitor") != visitor_id:
			continue
		if fact.args.get("action") == action_id:
			return true
		left -= 1
	return false


## The investigation that spent the last of this visitor's patience, when that
## is how they last left the door; &"" while they knock or when the player
## answered. What it showed was seen as they went (_investigate), so the screen
## asks it to keep the visitor in view while that action shows (card #74).
func action_that_sent_away(visitor_id: StringName) -> StringName:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	if visitor == null or visitor.place == VisitorInstance.OUTSIDE:
		return &""
	var sent_away := false
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		var fact := entries[i]
		if fact.args.get("visitor") != visitor_id or fact.type == FactTypes.TELL_SEEN:
			continue
		if not sent_away:
			if fact.type != FactTypes.VISITOR_LEFT and fact.type != FactTypes.DOOR_FORCED:
				return &""
			sent_away = true
		elif fact.type == FactTypes.INVESTIGATED:
			return StringName(fact.args["action"])
		else:
			return &""
	return &""


## The patience this action would take now from a visitor outside, or -1 when
## the action cannot happen. Never shown to the player, who reads it from the
## visitor's mood instead (visitor_mood). The first
## free_actions of an encounter cost their own price; each one after costs
## insistence_step more than the last; the visitor's sore point doubles the
## price, not the insistence.
func action_cost(visitor_id: StringName, action_id: StringName) -> int:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	var action := _content.investigation(action_id)
	var def := _content.visitor(visitor_id)
	var balance := _content.balance()
	if visitor == null or visitor.place != VisitorInstance.OUTSIDE or action == null or def == null or balance == null:
		return -1
	var insistence := maxi(0, visitor.actions_taken + 1 - balance.free_actions) * balance.insistence_step
	var price := action.patience_cost
	if def.sore_point != null and def.sore_point.id == action_id:
		price *= 2
	return price + insistence


## The mood of a visitor outside, or &"" for one away from the door. It counts
## the patience spent in the whole run, so whoever was left knocking comes back
## as impatient as they left.
func visitor_mood(visitor_id: StringName) -> StringName:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	var def := _content.visitor(visitor_id)
	var balance := _content.balance()
	if visitor == null or visitor.place != VisitorInstance.OUTSIDE or def == null or balance == null:
		return &""
	if visitor.patience_spent <= 0:
		return MOOD_CALM
	var spent := float(visitor.patience_spent) / def.patience
	if spent >= balance.at_limit_from:
		return MOOD_AT_LIMIT
	if spent >= balance.impatient_from:
		return MOOD_IMPATIENT
	return MOOD_UNEASY


## Whether the last action of this encounter hit the visitor's sore point:
## the screen shows a sharper reaction to it, the only clue to the doubled price.
func last_action_hit_sore_point(visitor_id: StringName) -> bool:
	var def := _content.visitor(visitor_id)
	if def == null or def.sore_point == null:
		return false
	var last := _last_action_this_encounter(visitor_id)
	return last != &"" and last == def.sore_point.id


func _last_action_this_encounter(visitor_id: StringName) -> StringName:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	if visitor == null or visitor.place != VisitorInstance.OUTSIDE or visitor.actions_taken == 0:
		return &""
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		var fact := entries[i]
		if fact.type == FactTypes.INVESTIGATED and fact.args.get("visitor") == visitor_id:
			return StringName(fact.args["action"])
	return &""


func _answer_door(visitor_id: StringName, fact_type: StringName, new_place: StringName) -> bool:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	if visitor == null or visitor.place != VisitorInstance.OUTSIDE:
		return false
	visitor.place = new_place
	_record(fact_type, {"visitor": visitor_id})
	return true


# The action happens even when it is the one that ends the patience: what it
# showed was seen as the visitor went.
func _investigate(visitor_id: StringName, action_id: StringName) -> bool:
	var cost := action_cost(visitor_id, action_id)
	if cost < 0:
		return false
	var visitor: VisitorInstance = state.visitors[visitor_id]
	visitor.actions_taken += 1
	visitor.patience_spent += cost
	_record(FactTypes.INVESTIGATED, {"visitor": visitor_id, "action": action_id})
	for tell_id: StringName in _tells_of(visitor):
		var seen := state.facts.count(FactTypes.TELL_SEEN, {"visitor": visitor_id, "tell": tell_id}) > 0
		if not seen and _reveals(tell_id, action_id):
			_record(FactTypes.TELL_SEEN, {"visitor": visitor_id, "tell": tell_id})
	if visitor.patience_spent >= _content.visitor(visitor_id).patience:
		if visitor.nature == VisitorInstance.IMPOSTOR:
			visitor.place = VisitorInstance.INSIDE
			_record(FactTypes.DOOR_FORCED, {"visitor": visitor_id})
		else:
			visitor.place = VisitorInstance.AWAY
			_record(FactTypes.VISITOR_LEFT, {"visitor": visitor_id})
	return true


# An impostor shows the creature tells drawn for it and does not copy the
# quirks of the person it imitates; a human shows only the quirks.
func _tells_of(visitor: VisitorInstance) -> Array[StringName]:
	if visitor.nature == VisitorInstance.IMPOSTOR:
		return visitor.tells
	return ids_of(_content.visitor(visitor.visitor_id).quirks)


## The ids of these definitions, each once, in id order. Empty references are
## catalog errors, which the game only logs, so they are skipped here.
static func ids_of(defs: Array) -> Array[StringName]:
	var ids: Array[StringName] = []
	for def: Resource in defs:
		if def != null and not ids.has(def.get(&"id")):
			ids.append(def.get(&"id"))
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids


func _reveals(tell_id: StringName, action_id: StringName) -> bool:
	var tell := _content.tell(tell_id)
	if tell == null:
		return false
	for action: InvestigationDef in tell.revealed_by:
		if action != null and action.id == action_id:
			return true
	return false


# Whoever is not inside knocks in a new encounter: those left out come back,
# and those left knocking start over too. The day starts before the rules are
# checked, so their facts carry the new day.
func _start_next_day() -> void:
	state.day += 1
	for id: StringName in state.visitors:
		var visitor := state.visitors[id]
		if visitor.place != VisitorInstance.INSIDE:
			visitor.knock_again()
	_check_rules(Checkpoints.DAY_START)


# A run saved before the door rules (save_version 1) has impostors with no
# tells, which a valid catalog never draws (N is at least one). Those runs never
# took a number from the tells generator, so drawing now, in the same order as
# start(), gives the tells a new run with that seed would have.
func _draw_tells_saved_before_them() -> void:
	var missing := false
	for id: StringName in state.visitors:
		var visitor := state.visitors[id]
		missing = missing or (visitor.nature == VisitorInstance.IMPOSTOR and visitor.tells.is_empty())
	if not missing:
		return
	var rng := state.rngs.get_rng(RunRngs.TELLS)
	for def: VisitorDef in _content.visitors():
		var tells := draw_tells(_content.balance(), rng)
		var visitor: VisitorInstance = state.visitors.get(def.id)
		if visitor != null and visitor.nature == VisitorInstance.IMPOSTOR and visitor.tells.is_empty():
			visitor.tells = tells


func _check_rules(checkpoint: StringName) -> void:
	for rule: ConsequenceRuleDef in _content.rules_at(checkpoint):
		if Conditions.holds(rule.condition, state.facts):
			_record(FactTypes.RULE_FIRED, {"rule": rule.id})


func _record(type: StringName, args: Dictionary = {}) -> void:
	var fact := state.facts.record(type, state.day, args)
	if fact != null:
		fact_recorded.emit(fact)
