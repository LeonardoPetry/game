# The player on foot in the cabin (card #88; docs/brainstorm.md, "Andar pela
# cabine e os postos"): W A S D walk, the mouse looks, and a sight in the middle
# of the view points at what can be used. These check the sums on their own and
# the walker in a cabin of four walls, without the main scene.
extends GutTest

const WALKER_SCENE := "res://game/carriage/carriage.tscn"
const FRAME := 1.0 / 30.0

var _saved_rules: RunRules


# The cabin asks the run whether its door stands open: with none, it is shut, whatever run
# another file left (card #219).
func before_all() -> void:
	_saved_rules = Game.rules
	Game.rules = null


func after_all() -> void:
	Game.rules = _saved_rules


func test_forward_walks_where_the_player_faces() -> void:
	var ahead := CabinWalker.step_velocity(Vector2(0.0, -1.0), 0.0, 2.0)
	assert_almost_eq(ahead, Vector3(0.0, 0.0, -2.0), Vector3.ONE * 0.001)
	var turned := CabinWalker.step_velocity(Vector2(0.0, -1.0), PI * 0.5, 2.0)
	assert_almost_eq(turned, Vector3(-2.0, 0.0, 0.0), Vector3.ONE * 0.001, "facing left, forward goes left")


func test_a_diagonal_is_no_faster_than_a_straight_walk() -> void:
	var diagonal := CabinWalker.step_velocity(Vector2(1.0, -1.0), 0.0, 2.0)
	assert_almost_eq(diagonal.length(), 2.0, 0.001)
	assert_eq(diagonal.y, 0.0, "walking never lifts the player")


func test_the_mouse_turns_the_view_its_own_way() -> void:
	var right := CabinWalker.looked(Vector2.ZERO, Vector2(100.0, 0.0), 0.001)
	assert_almost_eq(right.y, -0.1, 0.0001, "moving the mouse right turns right")
	var up := CabinWalker.looked(Vector2.ZERO, Vector2(0.0, -100.0), 0.001)
	assert_almost_eq(up.x, 0.1, 0.0001, "moving the mouse up looks up")


func test_looking_stops_short_of_straight_up_and_down() -> void:
	var up := CabinWalker.looked(Vector2.ZERO, Vector2(0.0, -100000.0), 0.001)
	assert_almost_eq(up.x, CabinWalker.PITCH_LIMIT, 0.0001)
	var down := CabinWalker.looked(Vector2.ZERO, Vector2(0.0, 100000.0), 0.001)
	assert_almost_eq(down.x, -CabinWalker.PITCH_LIMIT, 0.0001)


func test_turning_round_never_runs_out() -> void:
	var angles := Vector2.ZERO
	for i: int in 40:
		angles = CabinWalker.looked(angles, Vector2(500.0, 0.0), 0.001)
	assert_between(angles.y, -PI, PI, "the yaw keeps within one turn")


func test_the_walls_hold_the_player_inside_the_cabin() -> void:
	var walker := _walker_in_cabin()
	walker.angles = Vector2.ZERO
	Input.action_press(&"move_forward")
	for i: int in 240:
		await wait_physics_frames(1)
	Input.action_release(&"move_forward")
	assert_gt(walker.global_position.z, -1.0, "walked through the door wall")
	assert_lt(walker.global_position.z, -0.5, "did not walk at all")


func test_at_a_post_the_keys_walk_nowhere() -> void:
	var walker := _walker_in_cabin()
	var start := walker.global_position
	walker.lock_to(walker.get_parent().find_child("DoorSpot") as Node3D)
	Input.action_press(&"move_back")
	await wait_physics_frames(20)
	Input.action_release(&"move_back")
	assert_almost_eq(walker.global_position, start, Vector3.ONE * 0.001)


func test_the_eyes_go_to_the_post_and_come_back_to_the_head() -> void:
	var walker := _walker_in_cabin()
	var spot := walker.get_parent().find_child("DoorSpot") as Node3D
	walker.lock_to(spot)
	for i: int in 60:
		walker.place_eyes(FRAME)
	assert_almost_eq(walker.eyes.global_position, spot.global_position, Vector3.ONE * 0.01)
	walker.unlock()
	for i: int in 60:
		walker.place_eyes(FRAME)
	assert_almost_eq(walker.eyes.global_position, walker.head().origin, Vector3.ONE * 0.01)
	assert_true(walker.walking)


# Leaving a post the view keeps facing where the post faced, so it does not jump.
func test_leaving_a_post_keeps_its_bearing() -> void:
	var walker := _walker_in_cabin()
	var spot := walker.get_parent().find_child("WindowSpot") as Node3D
	walker.lock_to(spot)
	walker.unlock()
	assert_almost_eq(walker.angles.y, spot.global_rotation.y, 0.001)


func test_the_sight_finds_the_door_in_front_and_nothing_behind() -> void:
	var walker := _walker_in_cabin()
	walker.global_position = Vector3(0.0, 0.0, -0.3)
	walker.angles = Vector2.ZERO
	walker.place_eyes(1.0)
	await wait_physics_frames(2)
	var aimed := walker.aimed()
	assert_not_null(aimed, "the sight misses the door")
	if aimed != null:
		assert_eq(aimed.get_meta(&"use"), RunState.POST_DOOR)
	walker.angles = Vector2(0.0, PI)
	walker.place_eyes(1.0)
	assert_null(walker.aimed(), "the sight reached the door through the back of the head")


# The player has to go to what they use: from the bench the door is out of reach.
func test_the_sight_does_not_reach_across_the_cabin() -> void:
	var walker := _walker_in_cabin()
	walker.global_position = Vector3(0.0, 0.0, 0.4)
	walker.angles = Vector2.ZERO
	walker.place_eyes(1.0)
	await wait_physics_frames(2)
	assert_null(walker.aimed(), "the door is out of reach from the back of the cabin")


func _walker_in_cabin() -> CabinWalker:
	var carriage: Node3D = (load(WALKER_SCENE) as PackedScene).instantiate()
	add_child_autofree(carriage)
	return carriage.find_child("Walker") as CabinWalker
