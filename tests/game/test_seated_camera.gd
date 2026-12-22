# The camera that turns in place (card #42), now the periscopes' and the hook's
# lens (card #88): the look actions and the mouse near the window's edges turn
# it, the middle of the window leaves it still, and it never turns past its
# limits (by default, those of the old bench).
extends GutTest

const CAMERA_SCRIPT := preload("res://game/carriage/seated_camera.gd")
const BAND := Vector2(0.1, 0.1)
# Vector2 holds float32, the limits are float64.
const EPSILON := 0.0001


func after_each() -> void:
	for action: StringName in [&"look_left", &"look_right", &"look_up", &"look_down"]:
		Input.action_release(action)


func test_the_middle_of_the_window_leaves_the_camera_still() -> void:
	assert_eq(SeatedCamera.edge_push(Vector2(0.5, 0.5), BAND), Vector2.ZERO)
	assert_eq(SeatedCamera.edge_push(Vector2(0.15, 0.85), BAND), Vector2.ZERO, "just inside the bands")


func test_the_edges_push_harder_the_closer_the_cursor() -> void:
	assert_eq(SeatedCamera.edge_push(Vector2(0.0, 0.5), BAND), Vector2(-1.0, 0.0))
	assert_eq(SeatedCamera.edge_push(Vector2(1.0, 0.5), BAND), Vector2(1.0, 0.0))
	assert_eq(SeatedCamera.edge_push(Vector2(0.5, 0.0), BAND), Vector2(0.0, -1.0))
	assert_eq(SeatedCamera.edge_push(Vector2(0.5, 1.0), BAND), Vector2(0.0, 1.0))
	assert_almost_eq(SeatedCamera.edge_push(Vector2(0.05, 0.5), BAND).x, -0.5, 0.0001)


# The game's bands differ per axis (EDGE_BAND), so each axis must read its own.
func test_each_axis_has_its_own_band() -> void:
	var band := Vector2(0.2, 0.1)
	assert_almost_eq(SeatedCamera.edge_push(Vector2(0.15, 0.5), band).x, -0.25, EPSILON)
	assert_eq(SeatedCamera.edge_push(Vector2(0.5, 0.15), band).y, 0.0, "the y axis used the x band")


# The cursor went to another program or another screen.
func test_a_cursor_outside_the_window_pushes_nothing() -> void:
	assert_eq(SeatedCamera.edge_push(Vector2(-0.1, 0.5), BAND), Vector2.ZERO)
	assert_eq(SeatedCamera.edge_push(Vector2(0.5, 1.2), BAND), Vector2.ZERO)


# REGRESSÃO — review of #42, finding 1: the left edge band covers the door's
# buttons, so pointing at one spun the view away from the door.
func test_the_cursor_turns_only_over_the_world() -> void:
	assert_true(SeatedCamera.cursor_turns(null))
	var world := SubViewportContainer.new()
	var button := Button.new()
	assert_true(SeatedCamera.cursor_turns(world))
	assert_false(SeatedCamera.cursor_turns(button), "pointing at a button turns the camera")
	world.free()
	button.free()


func test_turning_stops_at_the_limits() -> void:
	var long := 100.0
	assert_almost_eq(SeatedCamera.turned(Vector2.ZERO, Vector2.RIGHT, long).y, -SeatedCamera.YAW_LIMIT, EPSILON)
	assert_almost_eq(SeatedCamera.turned(Vector2.ZERO, Vector2.LEFT, long).y, SeatedCamera.YAW_LIMIT, EPSILON)
	assert_almost_eq(SeatedCamera.turned(Vector2.ZERO, Vector2.UP, long).x, SeatedCamera.PITCH_UP, EPSILON)
	assert_almost_eq(SeatedCamera.turned(Vector2.ZERO, Vector2.DOWN, long).x, -SeatedCamera.PITCH_DOWN, EPSILON)


func test_look_right_turns_the_view_to_the_right() -> void:
	var camera := _new_camera()
	Input.action_press(&"look_right")
	simulate(camera, 1, 0.5)
	assert_gt(_forward(camera).x, 0.1, "facing %s" % _forward(camera))


func test_look_up_turns_the_view_up() -> void:
	var camera := _new_camera()
	Input.action_press(&"look_up")
	simulate(camera, 1, 0.5)
	assert_gt(_forward(camera).y, 0.1, "facing %s" % _forward(camera))


func test_with_no_push_the_camera_faces_the_door() -> void:
	var camera := _new_camera()
	simulate(camera, 3, 0.5)
	assert_almost_eq(_forward(camera), Vector3.FORWARD, Vector3.ONE * 0.0001)


func _new_camera() -> SeatedCamera:
	var camera := CAMERA_SCRIPT.new() as SeatedCamera
	# A test run in a window would read the real cursor (review of #42, finding 6).
	camera.follows_cursor = false
	add_child_autofree(camera)
	return camera


func _forward(camera: Camera3D) -> Vector3:
	return -camera.global_basis.z


# The periscope (#55) turns slower and within its painting.
func test_another_camera_turns_by_its_own_limits_and_speed() -> void:
	var within := Rect2(-0.2, -0.3, 0.3, 0.6)
	assert_almost_eq(SeatedCamera.turned(Vector2.ZERO, Vector2.LEFT, 0.5, within, 0.4), Vector2(0.0, 0.2), Vector2.ONE * EPSILON)
	assert_almost_eq(SeatedCamera.turned(Vector2.ZERO, Vector2(1.0, 1.0), 100.0, within, 0.4), within.position, Vector2.ONE * EPSILON)
	assert_almost_eq(SeatedCamera.turned(Vector2.ZERO, Vector2(-1.0, -1.0), 100.0, within, 0.4), within.end, Vector2.ONE * EPSILON)


# Card #109: at the periscope the mouse and W A S D turn the lens, as on foot.
func test_the_mouse_turns_a_free_looking_camera() -> void:
	var camera := _new_free_camera()
	camera._unhandled_input(_motion(Vector2(-40.0, -20.0)))
	assert_gt(camera.angles.y, 0.0, "the mouse to the left does not look left")
	assert_gt(camera.angles.x, 0.0, "the mouse up does not look up")
	camera._unhandled_input(_motion(Vector2(100000.0, 100000.0)))
	assert_almost_eq(camera.angles, camera.limits.position, Vector2.ONE * EPSILON, "the mouse left the limits")


func test_the_move_actions_turn_a_free_looking_camera() -> void:
	var camera := _new_free_camera()
	simulate(camera, 1, 0.1)
	for action: StringName in [&"move_left", &"move_forward"]:
		Input.action_press(action)
	simulate(camera, 1, 0.1)
	for action: StringName in [&"move_left", &"move_forward"]:
		Input.action_release(action)
	assert_gt(camera.angles.y, 0.0)
	assert_gt(camera.angles.x, 0.0)


# REGRESSÃO — review of #109: whoever walked up to the periscope holding W saw
# the lens climb off the visitor by itself.
func test_a_walk_key_still_held_from_the_walk_does_not_turn_the_lens() -> void:
	var camera := _new_free_camera()
	camera.current = false
	Input.action_press(&"move_forward")
	simulate(camera, 1, 0.1)
	camera.make_current()
	simulate(camera, 3, 0.1)
	assert_eq(camera.angles, Vector2.ZERO, "the lens turned with the walk's key")
	Input.action_release(&"move_forward")
	simulate(camera, 1, 0.1)
	Input.action_press(&"move_forward")
	simulate(camera, 1, 0.1)
	Input.action_release(&"move_forward")
	assert_gt(camera.angles.x, 0.0, "pressed again, the key does not turn it")


# The hook's lens keeps the cursor, and nothing turns a lens that is still or
# that nobody looks through.
func test_the_mouse_turns_no_other_camera() -> void:
	var cursor_led := _new_camera()
	cursor_led._unhandled_input(_motion(Vector2(-40.0, 0.0)))
	assert_eq(cursor_led.angles, Vector2.ZERO)
	var camera := _new_free_camera()
	camera.still = true
	camera._unhandled_input(_motion(Vector2(-40.0, 0.0)))
	assert_eq(camera.angles, Vector2.ZERO, "a still lens turned")
	camera.still = false
	camera.current = false
	camera._unhandled_input(_motion(Vector2(-40.0, 0.0)))
	assert_eq(camera.angles, Vector2.ZERO, "a lens nobody looks through turned")


# The same motion of the hand moves the picture as far through a narrow lens as
# on foot: at the walker's rate the periscope would jump four times as far.
func test_a_narrow_lens_turns_less_with_the_mouse() -> void:
	assert_almost_eq(SeatedCamera.mouse_turn(SeatedCamera.WALK_FOV), CabinWalker.MOUSE_TURN, EPSILON)
	assert_almost_eq(SeatedCamera.mouse_turn(20.0) / CabinWalker.MOUSE_TURN, 0.2518, 0.001)


func _new_free_camera() -> SeatedCamera:
	var camera := _new_camera()
	camera.free_look = true
	camera.limits = Rect2(-0.3, -0.6, 0.5, 1.2)
	camera.make_current()
	return camera


func _motion(by: Vector2) -> InputEventMouseMotion:
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = by
	motion.relative = by
	return motion
