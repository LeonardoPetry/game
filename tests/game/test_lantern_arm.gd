# The left arm that holds the lantern (card #120): the lantern used to float in
# front of the eyes, carried by no one. These check that the fist holds it by
# its bail wherever the player holds it, that it hangs straight from the fist,
# that nobody holds it where it hangs on its own, and that the fist and the
# flame are in the picture where the player holds it up.
# Left out on purpose: how the arm looks, which the captures of the card showed
# and the render tests' final shader measures for the whole cabin.
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const Carriage := preload("res://game/carriage/carriage.gd")
const SEED := 20261221
const FRAME := 1.0 / 30.0
const SETTLE_FRAMES := 60
## How far above the bail's bar the fist reaches (tools/blender/hand.py: the
## knuckles over the bar).
const FIST_ABOVE := 0.06

var _carriage: Node3D
var _walker: CabinWalker
var _saved_rules: RunRules


func before_each() -> void:
	_saved_rules = Game.rules
	Game.start_run(SEED)
	var window := SubViewport.new()
	window.size = WorldView.WORLD_SIZE
	add_child_autofree(window)
	_carriage = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	window.add_child(_carriage)
	_walker = _carriage.get_node("Walker")
	_walker.set_process(false)


func after_each() -> void:
	Game.rules = _saved_rules


func test_the_carried_lantern_hangs_from_the_fist_by_its_bail() -> void:
	_carriage.set(&"lantern_in_hand", true)
	_settle()
	assert_true(_carriage.call(&"lantern_held"), "nobody holds the carried lantern")
	_assert_held_by_the_bail()
	assert_almost_eq(_lantern().global_position, _marker("LanternInHand"), Vector3.ONE * 0.001)


# Looking down, the lantern in hand tilted with the eyes as if glued to them.
func test_it_hangs_straight_down_however_the_head_turns() -> void:
	_carriage.set(&"lantern_in_hand", true)
	for look: Vector2 in [Vector2(-0.7, 0.4), Vector2(0.5, -2.0), Vector2(0.0, PI)]:
		_walker.angles = look
		_walker.place_eyes(1.0)
		_settle()
		_assert_held_by_the_bail()


func test_on_its_hook_nobody_holds_it() -> void:
	_settle()
	assert_false(_carriage.call(&"lantern_held"))
	assert_false((_carriage.get_node("%Arm") as Node3D).visible, "an arm with nothing in its hand")
	_carriage.set(&"lantern_in_hand", true)
	_settle()
	_carriage.set(&"lantern_in_hand", false)
	_carriage.call(&"_settle", 0.1)
	assert_almost_eq(_lantern().global_position, _marker("LanternRest"), Vector3.ONE * 0.001, "it floats back to the hook")
	assert_false(_carriage.call(&"lantern_held"))


func test_raised_at_the_door_the_fist_holds_it_beside_the_door() -> void:
	_carriage.set(&"lantern_in_hand", true)
	_sit_at_the_door()
	_carriage.set(&"_lantern_raised", true)
	_settle()
	assert_almost_eq(_lantern().global_position, _marker("LanternAtDoor"), Vector3.ONE * 0.01)
	assert_true(_carriage.call(&"lantern_held"))
	_assert_held_by_the_bail()
	var eyes := _walker.eyes
	assert_true(eyes.is_position_in_frustum(_flame()), "the flame is out of the picture at the door")
	assert_true(eyes.is_position_in_frustum(_grip() + Vector3.UP * FIST_ABOVE), "the fist is cut by the top of the picture")


# Nobody held it beside the door once the player got up: it goes with them.
func test_got_up_from_the_door_the_player_carries_it_again() -> void:
	_carriage.set(&"lantern_in_hand", true)
	_sit_at_the_door()
	_carriage.set(&"_lantern_raised", true)
	_settle()
	_carriage.call(&"approach_door", false)
	Game.rules.state.post = RunState.WALKING
	_walker.unlock()
	_walker.place_eyes(1.0)
	_settle()
	assert_almost_eq(_lantern().global_position, _marker("LanternInHand"), Vector3.ONE * 0.01)
	assert_true(_carriage.call(&"lantern_held"))
	_assert_held_by_the_bail()


func test_at_the_window_s_post_the_fist_holds_it_out() -> void:
	_carriage.set(&"_lantern_at_window", true)
	Game.rules.state.post = RunState.POST_WINDOW
	_walker.lock_to(_carriage.call(&"post_spot", RunState.POST_WINDOW) as Node3D)
	for frame: int in SETTLE_FRAMES:
		_walker.place_eyes(FRAME)
	_settle()
	assert_almost_eq(_lantern().global_position, _marker("LanternHeldOut"), Vector3.ONE * 0.01)
	assert_true(_carriage.call(&"lantern_held"))
	_assert_held_by_the_bail()
	Game.rules.state.post = RunState.WALKING
	_settle()
	assert_false(_carriage.call(&"lantern_held"), "hung inside the window, it is still held")
	assert_almost_eq(_lantern().global_position, _marker("LanternWindow"), Vector3.ONE * 0.001)


func test_walking_the_player_sees_the_fist_and_the_flame() -> void:
	_carriage.set(&"lantern_in_hand", true)
	_settle()
	assert_true(_walker.eyes.is_position_in_frustum(_flame()), "the flame is out of the picture")
	assert_true(_walker.eyes.is_position_in_frustum(_grip()), "the fist is out of the picture")


func test_the_arm_s_bar_lies_level_with_the_back_of_the_hand_up() -> void:
	for shoulder: Vector3 in [Vector3(-0.3, 0.6, 0.4), Vector3(0.5, -0.2, 0.3), Vector3(0.0, 0.0, 1.0)]:
		var arm := Carriage.arm_transform(Vector3.ZERO, shoulder)
		assert_almost_eq(arm.basis.x.y, 0.0, 0.0001, "the bar tilts, toward %s" % shoulder)
		assert_gt(arm.basis.y.y, 0.0, "the back of the hand faces down, toward %s" % shoulder)
		assert_almost_eq(arm.basis.z, shoulder.normalized(), Vector3.ONE * 0.0001, "the forearm misses the shoulder")


# The fist's origin is the bail's bar, the lantern hangs upright under it, and
# its bail runs along the fist's bar.
func _assert_held_by_the_bail() -> void:
	var arm := (_carriage.get_node("%Arm") as Node3D).global_transform
	assert_almost_eq(arm.origin, _grip(), Vector3.ONE * 0.001, "the fist is not on the bail")
	var lantern := _lantern().global_basis
	assert_almost_eq(lantern.y, Vector3.UP, Vector3.ONE * 0.001, "the lantern does not hang straight")
	assert_gt(absf(lantern.x.dot(arm.basis.x)), 0.999, "the bail crosses the fist")


func _sit_at_the_door() -> void:
	Game.rules.state.post = RunState.POST_DOOR
	_walker.lock_to(_carriage.call(&"post_spot", RunState.POST_DOOR) as Node3D)
	for frame: int in SETTLE_FRAMES:
		_walker.place_eyes(FRAME)
	_carriage.call(&"approach_door", true)


func _settle() -> void:
	for frame: int in SETTLE_FRAMES:
		_carriage.call(&"_settle", 1.0 - exp(-Carriage.SETTLE_RATE * FRAME))


func _lantern() -> Node3D:
	return _carriage.get_node("%Lantern") as Node3D


func _grip() -> Vector3:
	return (_carriage.get_node("%LanternGrip") as Node3D).global_position


func _flame() -> Vector3:
	return (_carriage.get_node("%LanternFlame") as Node3D).global_position


func _marker(marker: String) -> Vector3:
	return (_carriage.get_node("%" + marker) as Node3D).global_position
