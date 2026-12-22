# What is heard on the road (card #96; docs/brainstorm.md, "O que o jogador fica
# sabendo"): a scream when someone falls from the step, as a caption low in the
# middle of the screen, above every plaque and the map, since the scream reaches
# the cabin whatever the player looks at. It shows only what the fact says
# happened (visitor_fell), and not who: the player hears a scream, not a name.
# Since card #98 it also carries what an ignored visitor says through the glass
# once they see the player at the uncovered window (visitor_at_window): the
# line they say when held off (VisitorDef.held_line_key), as the brainstorm has
# it ("reage como na cena do Segurar"). Their face is there to see who it is.
# Since card #49 it also says the crowd closed in when the Feira's siege begins
# (siege_began): the hands on the walls are heard from anywhere in the cabin.
# Since card #99 it says the noise a stowaway makes (stowaway_heard), and never
# who: that somebody climbed (stowaway_climbed) shows nowhere.
# Left out on purpose: an impostor who lets go (visitor_fled) shows nothing,
# since noticing the silence is the clue, and the sound itself
# (game/sound/game_sounds.gd); the caption stays for who plays without sound.
class_name JourneyCaption
extends Label

const SCREAM_KEY := "ui.journey.scream"
const SIEGE_KEY := "ui.journey.siege"
const NOISE_KEYS: Dictionary[StringName, String] = {
	RunState.NOISE_STEPS: "ui.journey.noise_steps",
	RunState.NOISE_LEAN: "ui.journey.noise_lean",
	RunState.NOISE_BREATH: "ui.journey.noise_breath",
}
## Seconds the caption stays whole, then how long it takes to fade.
const SHOWN_SECONDS := 3.0
const FADE_SECONDS := 1.0
# Its box from its anchor: the middle of the bottom, or the upper right corner.
const LOW := Rect2(-120.0, -44.0, 240.0, 16.0)
const OVER_MAP := Rect2(-346.0, 3.0, 340.0, 16.0)
# From the lower right corner: between the door's choices and "[R] Levantar",
# right of its opening. Low in the middle it fell on the visitor's lines.
const BY_THE_DOOR := Rect2(-142.0, -68.0, 132.0, 38.0)

## The door's screen (game/door/door.gd), whose words the caption steps aside for.
@export var door: Control

var _left := 0.0
var _map_open := false
var _was_at_the_door := false
# What was heard while another caption showed, to read once it fades: a fall on
# the road into the siege comes in the same step as the crowd.
var _waiting: Array[String] = []


func _init() -> void:
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	Game.fact_recorded.connect(_on_fact)


func _process(delta: float) -> void:
	# The door's screen comes and goes with the post, the visitor and the map.
	if _at_the_door() != _was_at_the_door:
		_was_at_the_door = not _was_at_the_door
		_place()
	wear(delta)


## Lets this much time pass for the caption: the test drives it by hand.
func wear(seconds: float) -> void:
	if not visible:
		return
	_left -= seconds
	if _left <= 0.0:
		visible = false
		if not _waiting.is_empty():
			_show(_waiting.pop_front())
		return
	modulate.a = clampf(_left / FADE_SECONDS, 0.0, 1.0)


## With the map open the caption is read over it, in the dark above the sheet:
## low in the middle it fell on the drawing of the camp (card #137). With the
## door's words on the screen it is read beside them (review of #99).
func step_aside(map_open: bool) -> void:
	_map_open = map_open
	_place()


func _at_the_door() -> bool:
	return door != null and (door.get_node("%Plaque") as Control).is_visible_in_tree()


func _place() -> void:
	var by_the_door := not _map_open and _at_the_door()
	set_anchors_preset(PRESET_TOP_RIGHT if _map_open else PRESET_BOTTOM_RIGHT if by_the_door else PRESET_CENTER_BOTTOM)
	grow_vertical = GROW_DIRECTION_END if _map_open else GROW_DIRECTION_BEGIN
	var place := OVER_MAP if _map_open else BY_THE_DOOR if by_the_door else LOW
	offset_left = place.position.x
	offset_top = place.position.y
	offset_right = place.end.x
	offset_bottom = place.end.y


func _on_fact(fact: Fact) -> void:
	if fact.type == FactTypes.VISITOR_FELL:
		_show(SCREAM_KEY)
	elif fact.type == FactTypes.SIEGE_BEGAN:
		_show(SIEGE_KEY)
	elif fact.type == FactTypes.STOWAWAY_HEARD:
		_show(NOISE_KEYS[StringName(fact.args["noise"])])
	elif fact.type == FactTypes.VISITOR_AT_WINDOW:
		var def := Game.content.visitor(StringName(fact.args["visitor"])) if Game.content != null else null
		if def != null and def.held_line_key != "":
			_show(def.held_line_key)


func _show(key: String) -> void:
	if visible:
		_waiting.append(key)
		return
	text = key
	_left = SHOWN_SECONDS + FADE_SECONDS
	modulate.a = 1.0
	visible = true
