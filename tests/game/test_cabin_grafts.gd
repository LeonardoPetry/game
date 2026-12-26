# The models of the carriage's grafts (card #165): what their pieces must do for the
# eye to shut and look, and for the arm to keep. What they mean to the run is in
# tests/core/test_grafts.gd.
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const FRAME := 1.0 / 60.0

var _main: Node
var _grafts: CabinGrafts
var _walker: CabinWalker


func before_each() -> void:
	Game.start_run(5)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(_main)
	_grafts = _main.get_node("WorldView/World/Carriage/Cabin/Grafts") as CabinGrafts
	_walker = _main.get_node("WorldView/World/Carriage/Walker") as CabinWalker


func _wear(token: StringName) -> void:
	Game.rules.graft = token
	Game.state_changed.emit()
	_grafts.set_process(false)


func _let(seconds: float) -> void:
	for step: int in ceili(seconds / FRAME):
		_grafts._process(FRAME)


func _look_at(point: Vector3) -> void:
	# From where the eyes go on the next frame, not from where they were.
	var way := point - _walker.head().origin
	_walker.angles = Vector2(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z))
	_walker.eyes.make_current()
	await wait_process_frames(2)


# Where the edge of a lid is over the middle of the ball, in the eye's own axes.
func _edge(lid: int) -> float:
	return (_grafts._lids[lid].basis * Vector3(0.0, 0.0, 0.126)).y


func test_the_lids_meet_when_it_sleeps_and_part_when_it_looks() -> void:
	_wear(ChooseGraft.LAMP)
	_let(1.0)
	assert_almost_eq(_edge(0), _edge(1), 0.001, "shut, the lids meet")
	Game.rules.eye_inward = true
	_let(1.5)
	assert_gt(_edge(0), 0.05, "the upper lid goes up")
	assert_lt(_edge(1), -0.05, "the lower lid goes down")


func test_it_turns_from_the_road_to_the_player() -> void:
	_wear(ChooseGraft.LAMP)
	_walker.global_position = Vector3(-0.3, 0.0, 0.6)
	await _look_at(_grafts._eye.global_position)
	_let(1.0)
	var to_player := (_walker.eyes.global_position - _grafts._ball.global_position).normalized()
	var front := _grafts._ball.global_basis.z.normalized()
	assert_gt(front.angle_to(to_player), 0.5, "the road is not where the player is")
	Game.rules.eye_inward = true
	_let(2.0)
	front = _grafts._ball.global_basis.z.normalized()
	assert_lt(front.angle_to(to_player), 0.05, "it looks at the player")


# Near it and crouched, the pupil went under the lower rim just as it stared (#165).
func test_it_never_hides_the_pupil_under_the_wood() -> void:
	_wear(ChooseGraft.LAMP)
	Game.rules.eye_inward = true
	for spot: Vector3 in [Vector3(-0.6, 0.0, -0.3), Vector3(0.0, 0.0, -0.5), Vector3(0.9, 0.0, -0.6)]:
		_walker.global_position = spot
		_walker.crouched = true
		await _look_at(_grafts._eye.global_position)
		_let(2.0)
		var front := _grafts._ball.basis.z.normalized()
		assert_gt(front.y, -sin(CabinGrafts.GAZE_DOWN) - 0.01, "from %s" % spot)
		assert_lt(absf(front.x), sin(CabinGrafts.GAZE_ASIDE) + 0.01, "from %s" % spot)


func test_the_arm_keeps_only_before_the_player() -> void:
	_wear(ChooseGraft.GLOVE)
	_walker.global_position = Vector3(0.15, 0.0, 0.6)
	await _look_at(Vector3(0.15, 1.5, 3.0))
	Game.fact_recorded.emit(Fact.new(FactTypes.ARM_KEPT, 1, {"stop": "", "find": "", "amount": "1"}))
	_let(1.0)
	assert_eq(_grafts._keeping, 1.0, "with the back turned nothing happens")
	await _look_at(Vector3(0.72, 1.6, -0.5))
	_let(0.1)
	assert_between(_grafts._keeping, 0.01, 0.2, "seen, it begins")
	_let(CabinGrafts.KEEP_SECONDS)
	assert_eq(_grafts._keeping, 1.0)
	_let(1.0)
	assert_eq(_grafts._keeping, 1.0, "and it happens once")


# It played behind the front wall for who looked back from the camp, and under a sheet.
func test_no_one_outside_or_under_a_sheet_uses_the_gesture_up() -> void:
	_wear(ChooseGraft.GLOVE)
	_grafts._kept = true
	_walker.global_position = Vector3(0.3, 0.0, 0.6)
	await _look_at(Vector3(0.72, 1.6, -0.5))
	_walker.covered = true
	_let(0.1)
	assert_true(_grafts._kept, "a sheet covers the view")
	_walker.covered = false
	_walker.set_physics_process(false)
	_walker.global_position = Vector3(0.3, 0.0, -3.5)
	await _look_at(Vector3(0.72, 1.6, -0.5))
	assert_true(_walker.outside())
	_let(0.1)
	assert_true(_grafts._kept, "the wall is in between")


# The right end of the bench is 4 m from the hand, past the reach it had at first.
func test_the_gesture_is_seen_from_the_far_end_of_the_cabin() -> void:
	_wear(ChooseGraft.GLOVE)
	_grafts._kept = true
	# The bench would push the body out.
	_walker.set_physics_process(false)
	_walker.global_position = Vector3(0.5, 0.0, 3.6)
	await _look_at(Vector3(0.72, 1.6, -0.5))
	_let(0.1)
	assert_false(_grafts._kept, "from the far bench it is seen")


# As the hook's (#214) and the riders' (#97).
func test_the_grafts_hide_the_marked_red_behind_them() -> void:
	for token: StringName in [ChooseGraft.LAMP, ChooseGraft.GLOVE]:
		_wear(token)
	var meshes := _grafts.find_children("*", "MeshInstance3D", true, false).filter(
		func(mesh: MeshInstance3D) -> bool: return mesh.name != &"AccentCover"
	)
	assert_eq(meshes.size(), 5)
	for mesh: MeshInstance3D in meshes:
		var cover := mesh.get_node_or_null("AccentCover") as MeshInstance3D
		assert_not_null(cover, "%s lets the red through" % mesh.name)
		if cover != null:
			assert_eq(cover.skin, mesh.skin, "the cover bends with %s" % mesh.name)


# As the glove's (#120): the editor would compress them the first time in 3D.
func test_the_textures_keep_their_tones_exact_on_screen() -> void:
	for image: String in ["eye_socket", "eye_ball", "eye_glow", "eye_lid", "arm_albedo"]:
		var settings := ConfigFile.new()
		assert_eq(settings.load("res://assets/graphics/grafts/%s.png.import" % image), OK)
		assert_eq(settings.get_value("params", "detect_3d/compress_to"), 0, image)
		assert_eq(settings.get_value("params", "compress/mode"), 0, image)
		assert_false(settings.get_value("params", "mipmaps/generate"), image)


func test_keeping_takes_the_hand_up_to_the_wood() -> void:
	_wear(ChooseGraft.GLOVE)
	var hand := _grafts._bones.find_bone("Hand")
	_grafts._keeping = 1.0
	_grafts._pose_arm()
	var waits := _grafts._bones.get_bone_global_pose(hand).origin
	_grafts._keeping = 0.55
	_grafts._pose_arm()
	var kept := _grafts._bones.get_bone_global_pose(hand).origin
	assert_lt(waits.z, -0.15, "it waits held out toward the door")
	assert_gt(kept.y, waits.y + 0.1, "it goes up")
	assert_lt(Vector2(kept.x, kept.z).length(), Vector2(waits.x, waits.z).length(), "and comes back to the wood")
