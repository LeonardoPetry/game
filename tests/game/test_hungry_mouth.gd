# The mouth in the cabin's floor (card #218): that it opens while the meal is owed, shows
# to who is there, and leaves the floor as it was. What it costs is in tests/core.
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const FRAME := 1.0 / 60.0
## The top of the carriage's own belly under the floor (tools/blender/exterior.py).
const BELLY := -0.24

var _mouth: HungryMouth
var _walker: CabinWalker
var _floor: MeshInstance3D
var _screen: HungerScreen


func before_each() -> void:
	Game.start_run(5)
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	var carriage := main.get_node("WorldView/World/Carriage")
	_mouth = carriage.get_node("Cabin/Mouth") as HungryMouth
	_walker = carriage.get_node("Walker") as CabinWalker
	_floor = carriage.get_node("Cabin/Floor") as MeshInstance3D
	_screen = main.get_node("Interface/Hunger") as HungerScreen
	_screen.set_process(false)
	_mouth.set_process(false)


# The end of a run pauses the tree (game/refuge/morning.gd), and the next file would wait
# for ever.
func after_each() -> void:
	get_tree().paused = false
	Game.start_run(5)


func _starve(expedition: String, keepsake := "x") -> void:
	Game.rules.hunger = Fact.new(FactTypes.HUNGER_DUE, 1, {"expedition": expedition, "keepsake": keepsake, "owner": "", "place": "door"})
	Game.state_changed.emit()
	# The screen that asks comes up a frame later.
	await wait_process_frames(2)


func _feed() -> void:
	Game.rules.hunger = null
	Game.state_changed.emit()


func _let(seconds: float) -> void:
	for step: int in ceili(seconds / FRAME):
		_mouth._process(FRAME)


func _mesh() -> MeshInstance3D:
	return _mouth.find_children("Mouth*", "MeshInstance3D", true, false)[0] as MeshInstance3D


func test_it_opens_with_the_hunger_and_gives_the_floor_back() -> void:
	assert_false(_mouth.visible)
	assert_null(_floor.material_override)
	await _starve("1")
	_let(2.0)
	assert_true(_mouth.visible)
	assert_eq(_mouth._opening, 1.0)
	assert_eq(_floor.material_override, _mouth._hole, "the floor has a hole under it")
	_feed()
	_let(0.1)
	assert_true(_mouth.visible, "it is seen biting")
	_let(0.5)
	assert_false(_mouth.visible)
	assert_null(_floor.material_override, "the floor is whole again")


# Card #182: with what is seen, each time, and not again as the screen is redrawn.
func test_the_floor_is_heard_each_time_it_opens() -> void:
	var heard: Array[StringName] = []
	(_mouth.get_parent().get_parent().get_node("Sounds") as GameSounds).played.connect(func(sound: StringName) -> void: heard.append(sound))
	await _starve("2")
	assert_eq(heard.count(GameSounds.FLOOR_OPENS), 1)
	Game.state_changed.emit()
	_let(2.0)
	assert_eq(heard.count(GameSounds.FLOOR_OPENS), 1)
	_screen.hide()
	await wait_process_frames(2)
	_let(0.5)
	assert_eq(heard.count(GameSounds.FLOOR_OPENS), 1, "it opened with nobody asked")
	_screen.warn()
	await wait_process_frames(2)
	assert_eq(heard.count(GameSounds.FLOOR_OPENS), 2)


# Matheus, 26/12: it is open only while it asks.
func test_put_off_it_shuts_and_opens_again_when_it_asks_again() -> void:
	await _starve("2")
	_let(2.0)
	assert_true(_mouth.visible)
	_screen.hide()
	_let(0.5)
	assert_not_null(Game.rules.hunger, "the meal is still owed")
	assert_false(_mouth.visible, "put off, it shuts")
	assert_null(_floor.material_override)
	# Only the state changing does not open it.
	Game.state_changed.emit()
	_let(0.5)
	assert_false(_mouth.visible, "it opened with nobody asked")
	_screen.warn()
	_let(2.0)
	assert_true(_mouth.visible, "asked again, it opens")
	assert_eq(_mouth._opening, 1.0)


func test_another_run_shuts_the_mouth_of_the_last_one() -> void:
	await _starve("2")
	_let(2.0)
	Game.start_run(6)
	Game.state_changed.emit()
	await wait_process_frames(2)
	_let(0.5)
	assert_false(_mouth.visible)
	assert_null(_floor.material_override)


func test_with_nothing_to_give_it_shuts_as_the_run_ends() -> void:
	await _starve("2", "")
	_let(2.0)
	assert_true(Game.submit(FeedCarriage.new("2", "", true)))
	assert_true(Game.rules.run_ended())
	await wait_process_frames(2)
	_let(0.5)
	assert_false(_mouth.visible)


func test_a_seated_head_is_left_alone() -> void:
	_walker.global_position = Vector3(0.0, 0.0, 0.8)
	_walker.angles = Vector2(0.0, 1.0)
	_walker.seated = true
	await _starve("1")
	_walker.covered = true
	_let(2.0)
	assert_eq(_walker.angles, Vector2(0.0, 1.0))


func test_the_later_meals_open_a_larger_one() -> void:
	await _starve("1")
	var first := _mouth.scale.x
	_feed()
	_let(1.0)
	await _starve("2")
	assert_gt(_mouth.scale.x, first)


# The provisional one opened under the rug, where nobody saw it.
func test_even_the_larger_one_is_clear_of_the_rug_and_of_the_walls() -> void:
	await _starve("2")
	var box := _mouth.global_transform * _mesh().get_aabb()
	assert_lt(box.end.z, 1.0, "the rug")
	assert_gt(box.position.z, -1.0, "the door's wall")
	assert_gt(box.position.x, -1.2)
	assert_lt(box.end.x, 1.2)


# The carriage's belly showed through the throat.
func test_the_throat_ends_over_the_belly_of_the_carriage() -> void:
	await _starve("2")
	var box := _mouth.global_transform * _mesh().get_aabb()
	assert_gt(box.position.y, BELLY)
	assert_lt(box.position.y, -0.1, "and is deep")


func test_shut_its_two_sides_meet() -> void:
	var arrays := _mesh().mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var shut: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	assert_eq(shut.size(), points.size())
	# At the middle of the opening, what is under the floor is the throat.
	var throat := 0
	var width := 0.0
	for index: int in points.size():
		if absf(points[index].x) < 0.05 and points[index].y < -0.08:
			throat += 1
			width = maxf(width, absf(points[index].z + shut[index].x))
	assert_gt(throat, 20)
	assert_lt(width, 0.05, "the throat is wide with the mouth shut")


# Review of #218: past the corners the boards slid to the seam too, up to 6 cm.
func test_shutting_moves_no_board_past_the_corners() -> void:
	var arrays := _mesh().mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var shut: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var checked := 0
	var most := 0.0
	for index: int in points.size():
		if absf(points[index].x) > 0.44:
			checked += 1
			most = maxf(most, absf(shut[index].x))
	assert_gt(checked, 20)
	assert_lt(most, 0.002)


# Review of #218: the mask saw the fangs standing while they were still flat.
func test_it_covers_the_red_only_while_the_fangs_stand() -> void:
	var cover := _mesh().get_node("AccentCover") as MeshInstance3D
	await _starve("1")
	_let(0.5)
	assert_false(cover.visible, "opening")
	_let(1.5)
	assert_true(cover.visible, "open")
	_feed()
	_let(0.1)
	assert_true(_mouth.visible)
	assert_false(cover.visible, "biting")


func test_the_head_goes_down_to_it_only_while_the_screen_holds_it() -> void:
	_walker.global_position = Vector3(0.0, 0.0, 0.8)
	_walker.angles = Vector2(0.0, 1.0)
	await _starve("1")
	_walker.covered = true
	_let(4.0)
	assert_lt(_walker.angles.x, -0.4, "it looks down")
	assert_almost_eq(_walker.angles.y, 0.0, 0.05, "and to it")
	_walker.covered = false
	_let(0.1)
	_walker.angles = Vector2.ZERO
	_walker.covered = true
	_let(1.0)
	assert_eq(_walker.angles, Vector2.ZERO, "once let go, the head is the player's")


func test_a_head_at_the_camp_is_left_alone() -> void:
	_walker.set_physics_process(false)
	_walker.global_position = Vector3(0.0, 0.0, -4.0)
	_walker.angles = Vector2(0.0, 1.0)
	await _starve("1")
	_walker.covered = true
	_let(2.0)
	assert_eq(_walker.angles, Vector2(0.0, 1.0))


# As the grafts' (#165): the fire of the camp is right behind it.
func test_it_hides_the_marked_red_and_keeps_its_tones() -> void:
	assert_not_null(_mesh().get_node_or_null("AccentCover"))
	var settings := ConfigFile.new()
	assert_eq(settings.load("res://assets/graphics/mouth/mouth_albedo.png.import"), OK)
	assert_eq(settings.get_value("params", "detect_3d/compress_to"), 0)
	assert_eq(settings.get_value("params", "compress/mode"), 0)
	assert_false(settings.get_value("params", "mipmaps/generate"))
