# The map's key, shown while nothing in the cabin has a use (card #102): the map
# is a key, not a post (docs/brainstorm.md, "Andar pela cabine e os postos"), so
# once the door is empty and the carriage stands at no stop the sight lights on
# nothing, and walking was all a player could find. Not while a use is coming on
# its own: a visitor still going from the door, or a road (card #156), on which
# the map has nothing to pick.
# It names the key of map_toggle for the device in use
# (game/ui/input_prompts.gd): "[M] Abrir o mapa", or View on a controller.
# In the lower left corner, and only until the map is opened once: in the sight's
# place, on every ride, it was in the player's face (Matheus, card #137).
# Afterwards the pause's list of controls says the key.
# Not down at the refuge's camp either (card #97): there is a whole clearing to
# walk, and the carriage only sets out with the player back inside.
class_name MapHint
extends KeyPrompt

const VERB_KEY := "ui.use.open_map"

@export var posts: CabinPosts
@export var map: Control
@export var door: Control

## The map was opened: the player knows the key.
var learned := false


func _init() -> void:
	super()
	action = &"map_toggle"
	verb_key = VERB_KEY
	visible = false


func _process(_delta: float) -> void:
	learned = learned or map.visible
	visible = not learned and _nothing_to_do() and key_name() != ""


func _nothing_to_do() -> bool:
	var rules := Game.rules
	if rules == null or map.visible or posts.covered or posts.post() != RunState.WALKING:
		return false
	if posts.walker.outside():
		return false
	if door.call(&"shows_visitor") or rules.can_search_stop() or rules.on_road():
		return false
	return not posts.any_post_usable()
