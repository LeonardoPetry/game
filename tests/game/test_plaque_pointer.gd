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
