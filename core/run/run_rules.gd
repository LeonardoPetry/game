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

var state: RunState
var _content: ContentDB


func _init(content: ContentDB, run_state: RunState) -> void:
	_content = content
	state = run_state


## A new run: every visitor of the catalog waits outside, with the nature drawn
## from the visitors generator.
static func start(content: ContentDB, run_seed: int) -> RunRules:
	var run_state := RunState.new(run_seed)
	var rng := run_state.rngs.get_rng(RunRngs.VISITORS)
	# Drawn in id order, so the result does not depend on the order the catalog
	# found the files in.
	for def: VisitorDef in content.visitors():
		var nature := nature_for(rng.randf(), def.impostor_chance)
		run_state.visitors[def.id] = VisitorInstance.new(def.id, nature, VisitorInstance.OUTSIDE)
	return RunRules.new(content, run_state)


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


func _answer_door(visitor_id: StringName, fact_type: StringName, new_place: StringName) -> bool:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	if visitor == null or visitor.place != VisitorInstance.OUTSIDE:
		return false
	visitor.place = new_place
	_record(fact_type, {"visitor": visitor_id})
	return true


func _check_rules(checkpoint: StringName) -> void:
	for rule: ConsequenceRuleDef in _content.rules_at(checkpoint):
		if Conditions.holds(rule.condition, state.facts):
			_record(FactTypes.RULE_FIRED, {"rule": rule.id})


func _record(type: StringName, args: Dictionary = {}) -> void:
	var fact := state.facts.record(type, state.day, args)
	if fact != null:
		fact_recorded.emit(fact)
