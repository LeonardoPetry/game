# The pointing hand ☞ beside the plaque the player is on (card #83), as in the
# reference Matheus brought: it follows the plaque under the cursor, or the one
# with the focus for the keyboard and the controller, which is how a controller
# sees where it stands. Each screen of plaques (the door's, a stop's) has one,
# and it marks only that screen's buttons.
# It stands on the side that faces the middle of the screen, so a column of
# plaques at the window's edge keeps it inside the window, pointing at them.
# A plaque with its key beside it (card #103) sits in a row marked "plaque_row":
# the hand points at what the row shows, beyond the key, as in the sketch of docs/hud.md.
# The talk's options (the TalkOption type of the theme) are a list in the lower
# left, indented for the hand: it points at them from their left.
# Left out on purpose: moving the focus with the cursor, which the keyboard and
# the controller would then lose to a resting mouse.
class_name PlaquePointer
extends TextureRect

const TEXTURE := preload("res://assets/graphics/ui/pointer.png")
## Pixels between the hand's fingertip and the plaque.
const GAP := 1.0
## The interface is not drawn through the final shader, so the hand is darkened
## here: as generated it is lighter than the palette (arte/interface/LEIAME.md).
const DIM := Color(0.8, 0.8, 0.8)
const TALK_OPTION := &"TalkOption"


func _init() -> void:
	texture = TEXTURE
	modulate = DIM
	mouse_filter = MOUSE_FILTER_IGNORE
	stretch_mode = STRETCH_KEEP
	size = TEXTURE.get_size()
	# Placed in the window's coordinates, wherever the plaque sits.
	top_level = true
	visible = false


func _process(_delta: float) -> void:
	var target := _target()
	visible = target != null
	if target == null:
		return
	var plaque := shown_rect(target)
	var screen := get_viewport_rect().size
	var from_left := target.theme_type_variation == TALK_OPTION
	global_position = placed_at(plaque, screen, size, from_left)
	flip_h = points_left(plaque, screen) and not from_left


## Where the hand stands beside this plaque: level with its middle, on the side
## that faces the middle of the screen, or on its left when asked.
static func placed_at(plaque: Rect2, screen: Vector2, hand: Vector2, from_left := false) -> Vector2:
	var y := plaque.position.y + roundf((plaque.size.y - hand.y) * 0.5)
	if points_left(plaque, screen) and not from_left:
		return Vector2(plaque.end.x + GAP, y)
	return Vector2(plaque.position.x - GAP - hand.x, y)


## Whether the hand points left: the plaque is on the left half of the screen.
static func points_left(plaque: Rect2, screen: Vector2) -> bool:
	return plaque.get_center().x < screen.x * 0.5


## The plaque with its key, when it stands in a row with one, or the plaque alone.
## What the row shows and not the row: a column makes every row as wide as its
## widest, and the hand would stand away from the shorter ones (card #144).
static func shown_rect(button: Button) -> Rect2:
	var rect := button.get_global_rect()
	var row := button.get_parent() as Control
	if row == null or not row.get_meta(&"plaque_row", false):
		return rect
	for child: Node in row.get_children():
		var shown := child as Control
		if shown != null and shown.visible:
			rect = rect.merge(shown.get_global_rect())
	return rect


func _target() -> Button:
	var viewport := get_viewport()
	for control: Control in [viewport.gui_get_hovered_control(), viewport.gui_get_focus_owner()]:
		if _points_at(control):
			return control as Button
	return null


func _points_at(control: Control) -> bool:
	if not control is Button or not get_parent().is_ancestor_of(control):
		return false
	var button := control as Button
	# A flat button is no plaque: the map's place names carry a frame of their
	# own (review of #83).
	return not button.flat and not button.disabled and button.is_visible_in_tree() and not button.is_queued_for_deletion()
