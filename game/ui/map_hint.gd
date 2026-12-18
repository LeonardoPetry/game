# The map's key, shown while nothing in the cabin has a use (card #102): the map
# is a key, not a post (docs/brainstorm.md, "Andar pela cabine e os postos"), so
# once the door is empty and the carriage stands at no stop the sight lights on
# nothing, and walking was all a player could find. Not while a use is coming on
# its own: a visitor still going from the door, or the ride to a stop, whose
# window takes the player when the carriage halts. It names the keyboard key the
# map_toggle action has each time it shows, so a key moved in the options is
# told right.
# Left out on purpose: the controller's button, whose name depends on the pad,
# and where the hint sits in the HUD to come (card #103).
extends Label

const KEY := "ui.hint.map"

@export var posts: CabinPosts
@export var map: Control
@export var door: Control


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_tell()


# With no keyboard key on the map (moved to the controller only), there is no
# key to name, and a hint without one would read as a broken line.
func _process(_delta: float) -> void:
	var shown := _nothing_to_do() and _key_name() != ""
	if shown and not visible:
		_tell()
	visible = shown


func _nothing_to_do() -> bool:
	var rules := Game.rules
	if rules == null or map.visible or posts.post() != RunState.WALKING:
		return false
	if door.call(&"shows_visitor") or rules.can_search_stop():
		return false
	return not posts.any_post_usable()


func _tell() -> void:
	text = tr(KEY).format({"key": _key_name()})


func _key_name() -> String:
	for event: InputEvent in InputMap.action_get_events(&"map_toggle"):
		var key := event as InputEventKey
		if key == null:
			continue
		var code := key.keycode
		# The label of that key on the player's layout; with no display (the
		# tests run headless) there is no layout to ask.
		if code == KEY_NONE and DisplayServer.get_name() != "headless":
			code = DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode)
		if code == KEY_NONE:
			code = key.physical_keycode
		return OS.get_keycode_string(code)
	return ""
