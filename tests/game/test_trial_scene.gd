# The trial of going down at the broken cart, played whole (card #216): down, the
# rope, a place rummaged, the knock and back in, and being reached by him.
extends GutTest

const Trial := preload("res://game/trial/trial.gd")
const FRAME := 1.0 / 30.0

var _trial: Trial
var _walker: CabinWalker
var _yard: WreckYard


func before_each() -> void:
	_trial = (load("res://game/trial/trial.tscn") as PackedScene).instantiate()
	add_child_autofree(_trial)
	var posts := _trial.get_node("Main/Posts") as CabinPosts
	posts.drives_mouse = false
	_walker = posts.walker
	_yard = _trial.get(&"_yard")
	await wait_physics_frames(3)


func after_each() -> void:
	for action: StringName in [&"move_forward", &"move_back", &"interact"]:
		Input.action_release(action)


func test_it_opens_halted_at_the_cart_with_two_on_the_bench() -> void:
	assert_eq(Game.rules.stop_in_view(), &"stop.feira.wreck")
	assert_true((_trial.get(&"_view") as StopView).halted())
	assert_eq(Game.rules.travellers(VisitorInstance.INSIDE).size(), 2)
	assert_true(Game.rules.lantern_burns())
	assert_eq(_yard.places.size(), 4)


func test_the_player_walks_down_and_the_door_shuts_behind() -> void:
	await _go_down()
	assert_almost_eq(_walker.position.y, WreckYard.GROUND, 0.08, "not on the ground")
	assert_false(_trial.get(&"_carriage").way_out, "the door stays open")
	assert_true(_yard.candle_burns())


func test_every_place_is_within_the_rope_and_the_sight() -> void:
	await _go_down()
	for index: int in _yard.places.size():
		assert_true(await _stand_at(index), "place %d is out of reach" % (index + 1))


func test_the_rope_holds_the_player() -> void:
	await _go_down()
	_walker.position = Vector3(6.0, WreckYard.GROUND + 0.05, -30.0)
	await wait_physics_frames(3)
	assert_almost_eq(Vector2(_walker.position.x - WreckYard.TIED.x, _walker.position.z - WreckYard.TIED.z).length(), WreckYard.ROPE, 0.1)


func test_rummaging_a_place_gives_all_it_has() -> void:
	await _go_down()
	assert_true(await _stand_at(3))
	Input.action_press(&"interact")
	for step: int in 270:
		_trial.call(&"_rummage", 0.1)
		_trial.get(&"_hand").call(&"advance", 0.1, true)
	assert_true(_yard.places[3].empty())
	assert_eq(_trial.bag.size(), 3)


func test_whoever_let_in_at_once_lets_the_player_in() -> void:
	await _go_down(false, false)
	_walker.position = Vector3(0.0, WreckYard.GROUND + 0.4, -2.0)
	_walker.angles = Vector2(0.0, PI)
	await wait_physics_frames(3)
	assert_eq(_trial.call(&"_use_in_sight"), WreckYard.KNOCK, "nothing to knock at")
	_trial.knock()
	_run(DoorKeeper.ANSWER_SECONDS + 0.2)
	assert_eq(_trial.part, Trial.Part.BACK)
	await wait_physics_frames(3)
	_trial.set_process(true)
	Input.action_press(&"move_forward")
	for frame: int in 200:
		await wait_physics_frames(1)
		if _trial.part == Trial.Part.OVER:
			break
	assert_eq(_trial.part, Trial.Part.OVER, "did not get back in")


# The camp's ramp catches the body at the sill at some strides: here it would leave
# the player to him at an open door.
func test_the_sill_never_catches_the_player() -> void:
	await _go_down()
	_trial.set_physics_process(false)
	_trial.get(&"_carriage").way_out = true
	for inward: bool in [true, false]:
		for index: int in 10:
			_walker.position = Vector3(0.02 * index, WreckYard.GROUND + 0.02, -3.0 - 0.0083 * index) if inward else Vector3(0.0, 0.02, 0.2 + 0.0083 * index)
			_walker.angles = Vector2(0.0, PI if inward else 0.0)
			await wait_physics_frames(1)
			Input.action_press(&"move_forward")
			for frame: int in 90:
				await wait_physics_frames(1)
				if (_walker.position.z > -0.6) if inward else (_walker.position.z < -2.4):
					break
			Input.action_release(&"move_forward")
			assert_true(_walker.position.z > -0.6 if inward else _walker.position.z < -2.4, "caught at %s, %s" % [_walker.position, "going in" if inward else "going out"])


# By the keys themselves, as the player does it.
func test_the_keys_go_down_choose_knock_and_answer() -> void:
	_walker.position = Vector3(0.0, 0.0, -0.45)
	_walker.angles = Vector2.ZERO
	_walker.place_eyes(0.0)
	await wait_physics_frames(3)
	assert_eq(_trial.call(&"_use_in_sight"), Trial.GO_DOWN)
	_press(KEY_E)
	assert_eq(_trial.part, Trial.Part.CHOOSING)
	await wait_process_frames(2)
	_press(KEY_E)
	assert_eq(_trial.part, Trial.Part.OUT)
	assert_false(_walker.covered, "the player cannot walk after choosing")
	_trial.set_process(false)
	_trial.keeper.harsh = true
	_walker.position = Vector3(0.0, WreckYard.GROUND + 0.4, -2.0)
	_trial.call(&"_shut_the_door")
	_walker.angles = Vector2(0.0, PI)
	_walker.place_eyes(0.0)
	await wait_physics_frames(3)
	_press(KEY_E)
	assert_eq(_trial.part, Trial.Part.KNOCKING)
	assert_eq(_trial.keeper.step, DoorKeeper.Step.QUESTION)
	_press([KEY_1, KEY_2, KEY_3][_trial.keeper.asked])
	assert_eq(_trial.keeper.step, DoorKeeper.Step.LIGHT)


func test_the_betrayal_never_ends_the_run_and_takes_the_best_find() -> void:
	await _go_down(false, true)
	_trial.bag.assign(["ui.trial.find.food", "ui.trial.find.page"])
	_trial.keeper.mind(100.0)
	_trial.knock()
	_run(DoorKeeper.ANSWER_SECONDS + 0.2)
	assert_eq(_trial.keeper.step, DoorKeeper.Step.PASS)
	_trial.keeper.answer(DoorKeeper.PASS_IT)
	_run(0.1)
	assert_eq(_trial.bag, ["ui.trial.find.food"] as Array[String])
	assert_eq(_trial.part, Trial.Part.BACK)


func test_he_takes_whoever_turns_their_back_to_him() -> void:
	await _go_down()
	_walker.position = Vector3(0.0, WreckYard.GROUND + 0.05, -8.0)
	_walker.angles = Vector2(0.0, PI)
	await wait_physics_frames(2)
	_trial.pursuer.at = Vector2(0.0, -11.0)
	_run(Trial.HE_COMES_AFTER + 40.0)
	assert_eq(_trial.part, Trial.Part.OVER)


func test_being_taken_in_the_middle_of_a_search_ends_its_sound() -> void:
	await _go_down()
	assert_true(await _stand_at(0))
	Input.action_press(&"interact")
	_trial.call(&"_rummage", 0.1)
	var rustle := _trial.get(&"_rustle") as AudioStreamPlayer
	assert_true(rustle.playing, "the search is silent")
	_trial.call(&"_be_taken")
	assert_false(rustle.playing, "the search is heard after he took the player")


# They floated over the glove, or went through it (Matheus, 27/12). From behind the
# palm, what it holds begins where the palm is.
func test_every_find_is_held_against_the_palm() -> void:
	var hand := _trial.get(&"_hand") as RummageHand
	var held := hand.get(&"_held") as Node3D
	for find: String in Trial.FINDS.values():
		var def := load("res://content/finds/find_%s.tres" % find) as FindDef
		hand.show_find(def)
		var grip := RummageHand.GRIPS[def.id]
		assert_almost_eq(hand.find_box().get_longest_axis_size(), float(grip["size"]), 0.01, find)
		var glove := (held.get_node(^"Glove") as Node3D).transform
		var way := glove.basis * RummageHand.PALM
		var palm := glove * (RummageHand.KNUCKLES + RummageHand.FINGERS * float(grip["along"]))
		var nearest := INF
		for mesh: MeshInstance3D in RefugeCamp.meshes_of(held.get_node(^"Find")):
			var into := (held.global_transform.affine_inverse() * mesh.global_transform).affine_inverse()
			var hit := mesh.mesh.generate_triangle_mesh().intersect_ray(into * (palm - way * 0.1), (into.basis * way).normalized())
			if not hit.is_empty():
				nearest = minf(nearest, (into.affine_inverse() * (hit["position"] as Vector3)).distance_to(palm - way * 0.1) - 0.1)
		assert_almost_eq(nearest, 0.0, 0.015, find + " is not in the hand")


# Behind it or inside it, the fingers left the find stuck to the back of the hand.
func test_the_fingertips_come_out_before_what_they_hold() -> void:
	var hand := _trial.get(&"_hand") as RummageHand
	for find: String in ["medicine", "food"]:
		hand.show_find(load("res://content/finds/find_%s.tres" % find) as FindDef)
		var box := hand.find_box()
		var glove := hand.get(&"_held").get_node(^"Glove") as MeshInstance3D
		var solids: Array = []
		for mesh: MeshInstance3D in RefugeCamp.meshes_of(hand.get(&"_held").get_node(^"Find")):
			var into := ((hand.get(&"_held") as Node3D).global_transform.affine_inverse() * mesh.global_transform).affine_inverse()
			solids.append([into, mesh.mesh.generate_triangle_mesh()])
		var before := 0
		for point: Vector3 in glove.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var at := glove.transform * point
			if at.x < box.get_center().x and _meets(solids, at, Vector3.FORWARD) and not _meets(solids, at, Vector3.BACK):
				before += 1
		assert_gt(before, 80, find)


func _meets(solids: Array, from: Vector3, way: Vector3) -> bool:
	return solids.any(func(solid: Array) -> bool:
		var into := solid[0] as Transform3D
		return not (solid[1] as TriangleMesh).intersect_ray(into * from, (into.basis * way).normalized()).is_empty())


func test_whoever_minds_the_door_is_in_one_place() -> void:
	var riders := _trial.get(&"_carriage").get_node(^"BenchRiders") as BenchRiders
	var who := Trial.PASSENGERS[0]
	assert_true(riders.rider_of(who).visible, "not on the bench before")
	assert_null(_yard.minder, "at the window before anyone was chosen")
	await _go_down()
	_run(FRAME)
	assert_true(_yard.minder.is_visible_in_tree(), "not at the window")
	assert_false(riders.rider_of(who).visible, "at the window and on the bench")
	assert_true(riders.rider_of(Trial.PASSENGERS[1]).visible, "the other left the bench too")
	_trial.knock()
	_run(DoorKeeper.ANSWER_SECONDS + 0.2)
	assert_eq(_trial.part, Trial.Part.BACK)
	assert_true(riders.rider_of(who).visible, "not back on the bench")
	assert_false(_yard.minder.is_visible_in_tree(), "on the bench and at the window")


# The cabin's own window is smaller than the carriage's, and stood inside it.
func test_from_outside_there_is_one_window() -> void:
	var walls := _trial.get(&"_carriage").get_node(WreckYard.WALLS) as MeshInstance3D
	var were := walls.mesh
	assert_gt(_in_the_opening(were), 0, "nothing to take away")
	await _go_down()
	assert_eq(_in_the_opening(walls.mesh), 0, "a window within the window")
	var glass := _yard.minder.get_parent() as Node3D
	for side: int in 2:
		var hand := glass.to_local(_yard.minder.hand_at(side)).abs()
		var off := minf(absf(hand.y - WreckYard.OPENING.y), absf(hand.x - WreckYard.OPENING.x))
		assert_lt(off, 0.06, "hand %d is off the frame" % side)
	_trial.knock()
	_run(DoorKeeper.ANSWER_SECONDS + 0.2)
	assert_eq(walls.mesh, were, "the cabin is left without its wall")


func _in_the_opening(mesh: Mesh) -> int:
	var faces := mesh.get_faces()
	var middle := WreckYard.WINDOW
	var seen := AABB(Vector3(1.0, middle.y - 0.35, middle.z - 0.35), Vector3(0.3, 0.7, 0.7))
	var count := 0
	for at: int in range(0, faces.size(), 3):
		if seen.intersects(AABB(faces[at], Vector3.ZERO).expand(faces[at + 1]).expand(faces[at + 2])):
			count += 1
	return count


# Held key, sound at once: a cut that opens in silence is heard late.
func test_what_the_hand_does_is_heard_at_once() -> void:
	var sounds: Array = Trial.RUMMAGE.values()
	for find: String in ["ui.trial.find.oil", "ui.trial.find.candles"]:
		sounds.append(Trial.TAKES[find])
	sounds.append(preload("res://assets/audio/yard/chest_open.wav"))
	sounds.append(preload("res://assets/audio/yard/bolt.wav"))
	for sound: AudioStreamWAV in sounds:
		assert_lt(_attack(sound), 0.025, sound.resource_path)


# Seconds until a tenth of the peak, from the file: the import packs the samples.
func _attack(sound: AudioStreamWAV) -> float:
	var raw := AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(sound.resource_path))
	assert_eq(raw.format, AudioStreamWAV.FORMAT_16_BITS)
	var data := raw.data
	var each := 4 if raw.stereo else 2
	var peak := 0
	for at: int in range(0, data.size() - 1, 2):
		peak = maxi(peak, absi(data.decode_s16(at)))
	for at: int in range(0, data.size() - 1, 2):
		if absi(data.decode_s16(at)) >= peak * 0.1:
			return float(at / each) / raw.mix_rate
	return INF


func test_a_look_holds_him_there() -> void:
	await _go_down()
	_run(Trial.HE_COMES_AFTER)
	_walker.position = Vector3(0.0, WreckYard.GROUND + 0.05, -6.0)
	_walker.angles = Vector2.ZERO
	await wait_physics_frames(2)
	_trial.pursuer.at = Vector2(0.0, -16.0)
	assert_true(_trial.sees_him())
	var bows := _trial.pursuer.bows
	_run(0.5)
	assert_true(_trial.pursuer.bowing())
	assert_lte(_trial.pursuer.bows, bows + 1)


func _go_down(harsh := false, impostor := false) -> void:
	_trial.set_process(false)
	_trial.ask_who_stays()
	var one := _trial.keepers[0]
	one.harsh = harsh
	one.impostor = impostor
	one.sign_after = 50.0 if impostor else INF
	_trial.choose(0)
	await wait_physics_frames(2)
	Input.action_press(&"move_forward")
	for frame: int in 240:
		await wait_physics_frames(1)
		if _walker.position.z < Trial.OFF_THE_STEPS - 0.2:
			break
	Input.action_release(&"move_forward")
	await wait_physics_frames(6)
	_run(FRAME)
	await wait_physics_frames(3)


# Beside the place, on the side of the carriage's foot, looking at it.
func _stand_at(index: int) -> bool:
	var pick := _yard.places[index].pick
	var middle: Vector3 = _yard.to_local((pick.get_child(0) as Node3D).global_position)
	for turn: int in 16:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * turn / 16.0)
		for reach: float in [0.95, 1.2, 1.5, 1.9, 2.3]:
			_walker.position = Vector3(middle.x, WreckYard.GROUND + 0.02, middle.z) + way * reach
			await wait_physics_frames(2)
			_walker.place_eyes(0.0)
			var to := middle - _walker.eyes.position
			_walker.angles = Vector2(clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.2, 1.2), atan2(-to.x, -to.z))
			_walker.place_eyes(0.0)
			await wait_physics_frames(1)
			if _walker.aimed() == pick:
				return true
	return false


func _run(seconds: float) -> void:
	for frame: int in ceili(seconds / FRAME):
		_trial._process(FRAME)


func _press(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func test_the_door_shuts_also_on_who_leaves_the_steps_by_the_side() -> void:
	_trial.set_process(false)
	_trial.ask_who_stays()
	_trial.choose(0)
	_walker.position = Vector3(3.0, WreckYard.GROUND + 0.05, -1.5)
	_run(FRAME)
	assert_false(_trial.get(&"_carriage").way_out, "the door stands open and nothing can be searched")


func test_only_who_is_inside_is_back() -> void:
	await _go_down()
	_trial.knock()
	_run(DoorKeeper.ANSWER_SECONDS + 0.2)
	assert_eq(_trial.part, Trial.Part.BACK)
	_walker.position = Vector3(2.2, WreckYard.GROUND + 0.05, 1.0)
	_run(FRAME)
	assert_eq(_trial.part, Trial.Part.BACK, "back without going in")
	_walker.position = Vector3(0.0, 0.0, 0.5)
	_run(FRAME)
	assert_eq(_trial.part, Trial.Part.OVER)


func test_the_rope_holds_also_with_the_door_open() -> void:
	await _go_down()
	_trial.knock()
	_run(DoorKeeper.ANSWER_SECONDS + 0.2)
	_walker.position = Vector3(6.0, WreckYard.GROUND + 0.05, -30.0)
	await wait_physics_frames(3)
	assert_almost_eq(Vector2(_walker.position.x - WreckYard.TIED.x, _walker.position.z - WreckYard.TIED.z).length(), WreckYard.ROPE, 0.1)


func test_the_time_inside_is_not_time_outside() -> void:
	_trial.set_process(false)
	_trial.ask_who_stays()
	_trial.choose(0)
	_run(20.0)
	assert_eq(float(_trial.get(&"_outside")), 0.0)


func test_who_left_the_lantern_on_the_hook_has_it_out_there() -> void:
	(_trial.get(&"_posts") as CabinPosts).call(&"_set_lantern_in_hand", false)
	await _go_down()
	assert_true((_trial.get(&"_posts") as CabinPosts).lantern_in_hand(), "the door asks for a light nobody has")


func test_being_taken_is_dark() -> void:
	await _go_down()
	_trial.call(&"_be_taken")
	assert_true((_trial.get_node(^"Curtain/End") as Control).visible, "the lamps still light the yard")
	assert_false((_trial.get_node(^"Curtain/End/Lines") as Control).visible)
	_run(Trial.DARK_SECONDS + 0.1)
	assert_true((_trial.get_node(^"Curtain/End/Lines") as Control).visible)


func test_a_test_writes_nothing_in_the_players_log() -> void:
	var before := FileAccess.get_file_as_string(Trial.LOG_FILE)
	_trial.call(&"_note", "nothing")
	assert_eq(FileAccess.get_file_as_string(Trial.LOG_FILE), before)


func test_the_answers_show_the_keys_of_the_device_in_use() -> void:
	await _go_down(true)
	_trial.knock()
	_run(FRAME)
	var lines := _trial.get(&"_answers") as VBoxContainer
	assert_string_starts_with((lines.get_child(0) as Label).text, "[1]")
	InputPrompts.device = InputPrompts.Device.PAD
	_run(FRAME)
	await wait_process_frames(1)
	var told := (lines.get_child(0) as Label).text
	InputPrompts.device = InputPrompts.Device.KEYBOARD
	assert_string_starts_with(told, "[%s]" % tr("ui.key.dpad_left"))


# In the real yard: he stopped for ever where two pieces stood together, and walked
# through the carriage, where no look could hold him.
func test_he_reaches_the_player_anywhere_and_never_through_the_carriage() -> void:
	var stuck: Array[Vector2] = []
	for x: float in [-9.0, -5.0, -2.4, 0.0, 2.4, 4.5, 8.0]:
		for z: float in [-11.0, -8.5, -5.0, -2.0, 1.0, 4.0, 9.0]:
			var whom := Vector2(x, z)
			if absf(x) < 2.0 and z > -1.4 and z < 8.0 or not WreckYard.held(Vector3(x, 0.0, z)).is_equal_approx(Vector3(x, 0.0, z)):
				continue
			var him := TrialPursuer.new(Trial.HE_COMES_FROM)
			him.solids = _yard.solids
			for step: int in 700:
				him.advance(0.5, whom, false)
				assert_false(absf(him.at.x) < 1.7 and him.at.y > -0.9 and him.at.y < 4.8, "inside the carriage, at %s" % him.at)
				if him.has_reached(whom):
					break
			if not him.has_reached(whom):
				stuck.append(whom)
	assert_eq(stuck, [] as Array[Vector2])
