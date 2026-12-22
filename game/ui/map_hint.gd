# The map's key, shown while nothing in the cabin has a use (card #102): the map
# is a key, not a post (docs/brainstorm.md, "Andar pela cabine e os postos"), so
# once the door is empty and the carriage stands at no stop the sight lights on
# nothing, and walking was all a player could find. Not while a use is coming on
# its own: a visitor still going from the door, or the ride to a stop, whose
# window takes the player when the carriage halts.
# Since card #103 (docs/hud.md, section 3) it stands where the sight is, which
# steps aside, and names the key of map_toggle for the device in use
# (game/ui/input_prompts.gd): "[M] Abrir o mapa", or View on a controller.
# Something usable in the sight comes first: the lantern, the cloth, and the
# bench above all, made for the time with nothing to do (card #125), said nothing
# while this hint stood there.
# Not down at the refuge's camp either (card #97): there is a whole clearing to
# walk, and the carriage only sets out with the player back inside.
class_name MapHint
extends KeyPrompt

const VERB_KEY := "ui.use.open_map"

@export var posts: CabinPosts
@export var map: Control
@export var door: Control
@export var crosshair: Crosshair


func _init() -> void:
	super()
	action = &"map_toggle"
	verb_key = VERB_KEY
	visible = false


func _process(_delta: float) -> void:
	var shown := not crosshair.lit and _nothing_to_do() and key_name() != ""
	visible = shown
	crosshair.replaced = shown
	if shown:
		_center()


func _nothing_to_do() -> bool:
	var rules := Game.rules
	if rules == null or map.visible or posts.post() != RunState.WALKING:
		return false
	if posts.walker.outside():
		return false
	if door.call(&"shows_visitor") or rules.can_search_stop():
		return false
	return not posts.any_post_usable()


# In the sight's place: the middle of the view.
func _center() -> void:
	size = get_combined_minimum_size()
	var screen := get_parent_area_size()
	position = ((screen - size) * 0.5).floor()
