# Help for whoever stops getting on in the first expedition (card #181; docs/run.md,
# section 6), in three steps: a sound from the thing that leads on, then the wood creaks
# there or whoever waits calls, and only then a line, in the lower left corner, out of the
# sight's way (card #137). Before this card the rope's line was there from the first second.
# One thing at a time: what is asked is what leads on from where the run is, read from the
# core each time and never kept, so whatever is done puts the help away. Until the second
# setting out, which is the last thing to be learnt; later the player knows.
# The time counts only while the player walks the cabin with nothing before them: reading the
# map, standing at a post or being at the camp is doing something, and so is searching a
# stop (AT_WORK).
# It gives nothing away: whoever knocks calls the same, human or not, and at a crossroads
# both ropes stir alike.
# The steps' seconds are a Proposta until a new player has been watched (card #183).
# Left out on purpose: the hunger, whose screen comes up by itself, and the save, which a
# help that starts over does not need.
class_name StuckHelp
extends KeyPrompt

## A step of help came, 1 or 2, for this goal: the carriage makes the sound (main.gd). The
## third is the line, here.
signal nudged(goal: StringName, step: int)

const NONE := &""
const SET_OUT := &"set_out"
const ANSWER := &"answer"
const CHOOSE_ROAD := &"choose_road"
const MOVE_ON := &"move_on"
const PIECE := &"piece"
## Seconds without getting on until each step.
const STEPS: Array[float] = [20.0, 35.0, 50.0]
const VERBS: Dictionary[StringName, String] = {
	SET_OUT: "ui.use.pull_rope",
	ANSWER: "ui.help.answer",
	CHOOSE_ROAD: "ui.help.choose_road",
	PIECE: "ui.help.piece",
}
const MOVE_ON_KEY := "ui.help.move_on"
const RETURN_KEY := "ui.help.return"
## What the player does at a stop: none of it is being stuck.
const AT_WORK: Array[StringName] = [
	FactTypes.STOP_SEARCHED, FactTypes.FIND_SEEN, FactTypes.HOOK_THROWN, FactTypes.HOOK_HELD, FactTypes.HOOK_YANKED,
	FactTypes.HOOK_RELEASED, FactTypes.FIND_COLLECTED, FactTypes.FIND_LOST, FactTypes.LOOKOUT_ASKED,
]
## The last expedition with help.
const LAST_TRIP := 1

@export var posts: CabinPosts
@export var door: Control

var _goal := NONE
var _stuck := 0.0
var _step := 0


func _init() -> void:
	super()
	action = &"interact"
	visible = false


func _ready() -> void:
	super()
	Game.state_changed.connect(_follow)
	Game.fact_recorded.connect(_on_fact)
	_follow()


func _process(delta: float) -> void:
	advance(delta)


## What leads on from here, and how much help came for it, from 0 to 3.
func goal() -> StringName:
	return _goal


func step() -> int:
	return _step


## Lets this much time pass: the test drives it by hand.
func advance(seconds: float) -> void:
	_follow()
	if _goal == NONE or not _idle():
		return
	_stuck += seconds
	if _step < STEPS.size() and _stuck >= STEPS[_step]:
		_step += 1
		if _step < STEPS.size():
			nudged.emit(_goal, _step)
	_show_line()


func _follow() -> void:
	var now := _what_leads_on()
	if now != _goal:
		_goal = now
		_start_over()
	_show_line()


func _start_over() -> void:
	_stuck = 0.0
	_step = 0


func _show_line() -> void:
	if _goal != NONE:
		verb_key = _words()
	visible = _goal != NONE and _step == STEPS.size() and _idle() and key_name() != ""


func _on_fact(fact: Fact) -> void:
	if fact.type in AT_WORK:
		_start_over()
		_show_line()


# In the cabin, on their feet or on the bench, with nothing held up before them. Down at the
# camp the ropes are not in reach (card #97), and there are people to talk with.
func _idle() -> bool:
	return not posts.covered and posts.post() == RunState.WALKING and not posts.walker.outside()


func _what_leads_on() -> StringName:
	var rules := Game.rules
	if rules == null or rules.run_ended() or rules.ringmaster_waits() or rules.siege_active() \
			or rules.state.facts.count(FactTypes.REGION_ENTERED) > LAST_TRIP:
		return NONE
	if door.call(&"can_go_to_door"):
		return ANSWER
	# Whoever was sent away is still going.
	if door.call(&"shows_visitor") or rules.on_road():
		return NONE
	if rules.current_region() == &"":
		# With the hunger still to be answered too: the rope brings its screen back.
		return SET_OUT if rules.can_set_out() or rules.hunger != null else NONE
	if _piece_in_reach():
		return PIECE
	if rules.way_by(true) != rules.way_by(false):
		return CHOOSE_ROAD
	return MOVE_ON if rules.way_by(true) != &"" or rules.can_return_to_refuge() else NONE


func _piece_in_reach() -> bool:
	var rules := Game.rules
	return rules.can_throw_hook() and rules.finds_to_hook().any(func(id: StringName) -> bool:
		var find := Game.content.find(id)
		return find != null and find.show_piece != &"")


func _words() -> String:
	if _goal == MOVE_ON:
		return MOVE_ON_KEY if Game.rules.way_by(true) != &"" else RETURN_KEY
	return VERBS[_goal]
