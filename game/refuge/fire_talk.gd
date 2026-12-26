# What a recruit says at the refuge's fire (card #133; docs/visitantes.md, "Na
# fogueira"): the player aims at them, presses interact, and one line is spelled
# low on the screen with their name and their murmur. Pressing again completes
# the line, then brings the next one, round and round (RunRules.fire_lines).
# The lines are the same for a human and an impostor, and tell nothing that the
# door made the player work for, but for the impostor who does not know (card #196). Before them, once for each return to the refuge,
# comes a rumor about somebody who may still knock (card #130), which the core
# picks and may be a lie (RunRules.fire_rumor); after all the lines it comes again.
# No rule reads what was said and nothing is saved: the talk is only this screen's.
# The murmur does not go through the door's bus: out here nothing muffles it.
# Left out on purpose: trades (card #129), answers of the player, and any sign that
# what was told is a rumor or may be a lie.
class_name FireTalk
extends VBoxContainer

const Portrait := preload("res://game/door/portrait.gd")
const Voice := preload("res://game/door/visitor_voice.gd")
## Outside the cabin, not through its door (docs/arquitetura.md, section 12). The
## refuge's door stands open, so nothing muffles this bus here.
const BUS := &"Exterior"
## Seconds a whole line stays, then how long it takes to fade.
const SHOWN_SECONDS := 4.0
const FADE_SECONDS := 0.6

@export var posts: CabinPosts

var _who := Label.new()
var _line := Label.new()
var _voice: Voice = Voice.new()
var _speaker := &""
# Seconds since the line began.
var _elapsed := 0.0
# The next line of each one, in the run it was counted in.
var _next: Dictionary[StringName, int] = {}
# What each one had to say at their last word: with something new, they start over.
var _lines: Dictionary[StringName, Array] = {}
# The expeditions left when each one last told a rumor, which is a new one at
# each return, and the lines said since.
var _rumor_at: Dictionary[StringName, int] = {}
var _since_rumor: Dictionary[StringName, int] = {}
var _run: RunRules


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	_who.name = "Who"
	_who.modulate.a = 0.7
	_line.name = "Line"
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for label: Label in [_who, _line]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(label)
	add_child(_voice)
	_voice.bus = BUS


func _ready() -> void:
	posts.talked.connect(_on_talked)
	Game.state_changed.connect(_on_state_changed)


func _process(delta: float) -> void:
	advance(delta)


## Lets this much time pass for the line: the tests drive it by hand.
func advance(seconds: float) -> void:
	if not visible:
		return
	# Nobody is heard over the open map.
	if posts.covered:
		_hush()
		return
	_elapsed += seconds
	var spelling := _spelling_seconds()
	_line.visible_ratio = clampf(_elapsed / spelling, 0.0, 1.0)
	var left := spelling + SHOWN_SECONDS + FADE_SECONDS - _elapsed
	modulate.a = clampf(left / FADE_SECONDS, 0.0, 1.0)
	if left <= 0.0:
		_hush()


func _on_talked(visitor_id: StringName) -> void:
	var def := Game.content.visitor(visitor_id) if Game.content != null else null
	if def == null or Game.rules == null or Game.rules.fire_lines(visitor_id).is_empty():
		return
	if visible and _speaker == visitor_id and _line.visible_ratio < 1.0:
		_elapsed = _spelling_seconds()
		_line.visible_ratio = 1.0
		_voice.hush()
		return
	if _run != Game.rules:
		_run = Game.rules
		_next.clear()
		_lines.clear()
		_rumor_at.clear()
		_since_rumor.clear()
	_speaker = visitor_id
	_elapsed = 0.0
	_who.text = def.name_key
	_line.text = _next_line(def)
	_line.visible_ratio = 0.0
	modulate.a = 1.0
	visible = true
	_voice.say(tr(_line.text), def.voice, Portrait.LETTER_TIME)
	var rider := (posts.carriage.get_node(^"Camp") as RefugeCamp).circle.rider_of(visitor_id)
	if rider != null:
		rider.look_for(_spelling_seconds() + SHOWN_SECONDS)


# The rumor first when there is a new one, then the lines from where they were, and
# the rumor again after all of them, for whoever missed it.
func _next_line(def: VisitorDef) -> String:
	var lines := Game.rules.fire_lines(def.id)
	if _lines.get(def.id, lines) != lines:
		_next.erase(def.id)
	_lines[def.id] = lines
	var rumor := Game.rules.fire_rumor(def.id)
	var since: int = _since_rumor.get(def.id, 0)
	if rumor != "" and (_rumor_at.get(def.id, -1) != Game.rules.expeditions_left() or since >= lines.size()):
		_rumor_at[def.id] = Game.rules.expeditions_left()
		_since_rumor[def.id] = 0
		return rumor
	_since_rumor[def.id] = since + 1
	var turn: int = _next.get(def.id, 0)
	_next[def.id] = turn + 1
	return lines[turn % lines.size()]


# Whoever spoke is left behind as the carriage rides off, or with their run.
func _on_state_changed() -> void:
	if visible and (Game.rules == null or not Game.rules.at_fire().has(_speaker)):
		_hush()


func _hush() -> void:
	visible = false
	_speaker = &""
	_voice.hush()


func _spelling_seconds() -> float:
	return maxf(Portrait.LETTER_TIME * tr(_line.text).length(), 0.01)
