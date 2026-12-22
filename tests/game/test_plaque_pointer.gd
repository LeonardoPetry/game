# The pointing hand of card #83: it stands beside the plaque the player is on,
# on the side that faces the middle of the screen, so it never leaves the window
# next to a column of plaques at the edge.
extends GutTest

const SCREEN := Vector2(480, 270)
const POINTER := Vector2(20, 12)

var _root: Control
var _pointer: PlaquePointer
var _left: Button
var _right: Button


func before_each() -> void:
	_root = Control.new()
	_root.size = SCREEN
	add_child_autofree(_root)
	_left = _plaque(Rect2(10, 100, 70, 20))
	_right = _plaque(Rect2(380, 100, 70, 20))
	_pointer = PlaquePointer.new()
	_root.add_child(_pointer)


func test_beside_a_plaque_on_the_right_it_stands_left_and_points_right() -> void:
	var rect := Rect2(380, 100, 70, 20)
	assert_eq(PlaquePointer.placed_at(rect, SCREEN, POINTER), Vector2(380 - PlaquePointer.GAP - 20, 104))
	assert_false(PlaquePointer.points_left(rect, SCREEN))


func test_beside_a_plaque_on_the_left_it_stands_right_and_points_left() -> void:
	var rect := Rect2(10, 100, 70, 20)
	assert_eq(PlaquePointer.placed_at(rect, SCREEN, POINTER), Vector2(80 + PlaquePointer.GAP, 104))
	assert_true(PlaquePointer.points_left(rect, SCREEN))


# Card #103: the talk's options are a list in the lower left, indented for the
# hand, which points at them from their left as in the sketch of docs/hud.md.
func test_beside_a_talk_option_it_stands_left_and_points_right() -> void:
	var rect := Rect2(40, 200, 120, 12)
	assert_eq(PlaquePointer.placed_at(rect, SCREEN, POINTER, true), Vector2(40 - PlaquePointer.GAP - 20, 200))
	var option := _plaque(rect)
	option.theme_type_variation = &"TalkOption"
	option.grab_focus()
	await wait_process_frames(2)
	assert_eq(_pointer.global_position, Vector2(40 - PlaquePointer.GAP - 20, 200))
	assert_false(_pointer.flip_h, "the hand points away from the option")


# REGRESSÃO — card #144: a row as wide as its column, with what it shows held to the right:
# the hand stood at the column's edge, away from the key and over the face at the
# door.
func test_beside_a_wide_row_it_points_at_what_the_row_shows() -> void:
	var row := HBoxContainer.new()
	row.set_meta(&"plaque_row", true)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.position = Vector2(300, 60)
	row.size = Vector2(160, 20)
	_root.add_child(row)
	var hidden_key := Control.new()
	hidden_key.custom_minimum_size = Vector2(16, 12)
	hidden_key.visible = false
	row.add_child(hidden_key)
	var button := Button.new()
	button.custom_minimum_size = Vector2(70, 20)
	row.add_child(button)
	button.grab_focus()
	await wait_process_frames(2)
	assert_eq(_pointer.global_position.x, button.global_position.x - PlaquePointer.GAP - POINTER.x)


# Card #103: a plaque with its key beside it stands in a row; the hand points at
# the row, beyond the key, never over it.
func test_beside_a_plaque_with_its_key_it_points_at_the_row() -> void:
	var row := HBoxContainer.new()
	row.set_meta(&"plaque_row", true)
	row.position = Vector2(330, 60)
	row.size = Vector2(120, 20)
	_root.add_child(row)
	var key := Control.new()
	key.custom_minimum_size = Vector2(16, 12)
	row.add_child(key)
	var plank := Button.new()
	row.add_child(plank)
	plank.grab_focus()
	await wait_process_frames(2)
	assert_gt(plank.get_global_rect().position.x, 340.0, "the key does not stand before the plank")
	assert_eq(_pointer.global_position.x, 330 - PlaquePointer.GAP - 20, "the hand stands over the key")


func test_it_follows_the_focus() -> void:
	_right.grab_focus()
	await wait_process_frames(2)
	assert_true(_pointer.visible)
	assert_eq(_pointer.global_position, PlaquePointer.placed_at(_right.get_global_rect(), _root.get_viewport_rect().size, _pointer.size))
	assert_false(_pointer.flip_h)
	_left.grab_focus()
	await wait_process_frames(2)
	assert_true(_pointer.flip_h)


func test_it_leaves_a_plaque_that_is_off_or_hidden() -> void:
	_right.grab_focus()
	_right.disabled = true
	await wait_process_frames(2)
	assert_false(_pointer.visible, "it points at a plaque that does nothing")
	_right.disabled = false
	_root.hide()
	await wait_process_frames(2)
	assert_false(_pointer.visible, "it points at a plaque nobody sees")


func test_it_ignores_the_buttons_of_other_screens() -> void:
	var elsewhere := Button.new()
	add_child_autofree(elsewhere)
	elsewhere.grab_focus()
	await wait_process_frames(2)
	assert_false(_pointer.visible)


# The map's place names are flat buttons on the parchment, with a frame of
# their own when focused (review of #83): a flat button is no plaque.
func test_it_leaves_a_flat_button_to_its_own_frame() -> void:
	_right.flat = true
	_right.grab_focus()
	await wait_process_frames(2)
	assert_false(_pointer.visible)


func test_it_is_darkened_to_the_palette_and_lets_the_mouse_through() -> void:
	assert_eq(_pointer.modulate, PlaquePointer.DIM)
	assert_eq(_pointer.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func _plaque(rect: Rect2) -> Button:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	_root.add_child(button)
	return button
