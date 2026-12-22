# The refuge's camp (card #97; docs/brainstorm.md, "O acampamento em 3D"): at the
# refuge the door stands open and the player walks down into a clearing with a
# fire; on the road there is no camp, no open door and nobody left outside.
# Left out on purpose: how the camp looks, which is judged in screenshots.
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const SEED := 20261214
const TEST_VISITOR := &"visitor.test_knocker"
const Carriage := preload("res://game/carriage/carriage.gd")
const DOOR_CONTENT: Array[String] = ["res://content/door", "res://content/balance"]
const FRAME := 1.0 / 30.0
## The ground's height in the cabin's space.
const GROUND := -0.9

var _carriage: Node3D
var _saved_content: ContentDB
var _saved_rules: RunRules


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules


func before_each() -> void:
	var defs: Array[Resource] = [
		load("res://tests/fixtures/visitor_test_knocker.tres"),
		load("res://tests/fixtures/portrait_hat_man.tres"),
	]
	for folder: String in DOOR_CONTENT:
		for file: String in ResourceLoader.list_directory(folder):
			defs.append(load(folder.path_join(file)))
	Game.content = ContentDB.from_defs(defs, load("res://i18n/pt_BR.po") as Translation)
	Game.start_run(SEED)
	Game.rules.state.visitors[TEST_VISITOR].place = VisitorInstance.AWAY
	_carriage = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(_carriage)
	await wait_physics_frames(2)


func after_each() -> void:
	for action: StringName in CabinWalker.MOVE_ACTIONS:
		Input.action_release(action)


func test_at_the_refuge_the_door_stands_open_to_the_camp() -> void:
	simulate(_carriage, 60, FRAME)
	assert_almost_eq(_door_angle(), Carriage.OPEN_ANGLE, 0.01)
	assert_true(_camp().standing())
	assert_true(_camp().visible)
	assert_false((_carriage.get_node("Stage") as Node3D).visible, "the painted stage shows with the camp")


func test_the_player_walks_out_of_the_door_and_down_to_the_ground() -> void:
	await _walk(&"move_forward", 150)
	assert_true(_walker().outside(), "never left the cabin")
	assert_almost_eq(_walker().position.y, GROUND, 0.08, "not on the camp's ground")


func test_the_player_walks_back_up_into_the_cabin() -> void:
	_walker().position = Vector3(0.0, GROUND + 0.05, -3.2)
	await _walk(&"move_back", 150)
	assert_false(_walker().outside(), "the steps do not lead back in")
	assert_almost_eq(_walker().position.y, 0.0, 0.02, "not on the cabin's floor")


func test_a_knock_shuts_the_way_out() -> void:
	Game.rules.state.visitors[TEST_VISITOR].place = VisitorInstance.OUTSIDE
	Game.state_changed.emit()
	simulate(_carriage, 90, FRAME)
	assert_almost_eq(_door_angle(), 0.0, 0.001)
	await _walk(&"move_forward", 90)
	assert_false(_walker().outside(), "walked through the shut door")


func test_on_the_road_there_is_no_camp() -> void:
	_set_out()
	simulate(_carriage, 90, FRAME)
	assert_almost_eq(_door_angle(), 0.0, 0.001)
	assert_false(_camp().visible)
	assert_true((_carriage.get_node("Stage") as Node3D).visible)
	assert_false(_environment().fog_enabled, "the camp's fog went along")
	assert_false(_environment().volumetric_fog_enabled, "the camp's fog went along")
	await _walk(&"move_forward", 90)
	assert_false(_walker().outside(), "walked out of the moving carriage")


# The camp and its ground are gone on the road: whoever stood on it would fall
# for ever.
func test_setting_out_never_leaves_the_player_behind() -> void:
	_walker().position = Vector3(0.5, GROUND + 0.05, -3.5)
	await wait_physics_frames(3)
	assert_true(_walker().outside())
	_set_out()
	await wait_physics_frames(40)
	assert_false(_walker().outside(), "left behind at the refuge")
	assert_almost_eq(_walker().position.y, 0.0, 0.02, "not on the cabin's floor")


func test_the_refuge_brings_the_camp_back() -> void:
	_set_out()
	Game.rules.state.region = &""
	Game.state_changed.emit()
	assert_true(_camp().visible)
	assert_true(_environment().fog_enabled)
	await _walk(&"move_forward", 150)
	assert_true(_walker().outside(), "the door never opened again")


# The fence, its gap and the bank hold the player in: nobody walks off the ground.
func test_the_camp_has_no_way_out() -> void:
	for turn: int in 12:
		_walker().position = Vector3(-1.5, GROUND + 0.1, -4.5)
		_walker().angles = Vector2(0.0, TAU * turn / 12.0)
		await _walk(&"move_forward", 60)
		_walker().velocity = Vector3.ZERO
		var at := _walker().position
		assert_lt(Vector2(at.x - 0.5, at.z + 6.5).length(), 16.5, "walked off, heading %d of 12" % turn)
		assert_gt(at.y, GROUND - 0.3, "fell under the ground, heading %d of 12" % turn)


func _set_out() -> void:
	Game.rules.state.region = &"region.test"
	Game.state_changed.emit()


func _walk(action: StringName, frames: int) -> void:
	Input.action_press(action)
	await wait_physics_frames(frames)
	Input.action_release(action)


func _walker() -> CabinWalker:
	return _carriage.get_node("Walker")


func _camp() -> RefugeCamp:
	return _carriage.get_node("Camp")


func _environment() -> Environment:
	return (_carriage.get_node("WorldEnvironment") as WorldEnvironment).environment


func _door_angle() -> float:
	return (_carriage.find_child("DoorHinge") as Node3D).rotation.y


# The palette's red passes only where it is marked (docs/arquitetura.md, section
# 9), and shows through what stands in front unless that covers it.
func test_only_the_camps_reds_are_marked_and_the_cabin_covers_them() -> void:
	var reds := 0
	for node: Node in _camp().find_children("red_*", "MeshInstance3D", true, false):
		reds += 1
		assert_true((node as MeshInstance3D).layers & WorldView.ACCENT_LAYER != 0, "%s is not marked" % node.name)
	assert_gt(reds, 5, "the camp has no red cloth")
	for path: String in ["Cabin/CabinWalls", "Cabin/DoorHinge/DoorLeaf"]:
		var covers := _carriage.get_node(path).find_children("AccentCover", "MeshInstance3D", true, false)
		assert_gt(covers.size(), 0, "%s lets the camp's red through" % path)


func test_on_the_road_the_cabin_drops_its_covers() -> void:
	_set_out()
	for node: Node in _carriage.get_node("Cabin/CabinWalls").find_children("AccentCover", "MeshInstance3D", true, false):
		assert_false((node as MeshInstance3D).visible, "a cover stays on the road")


# The seats and the way to them: from the steps to the fire nothing is in the way.
func test_the_way_from_the_door_to_the_fire_is_open() -> void:
	await _walk(&"move_forward", 240)
	var at := _walker().position
	assert_lt(Vector2(at.x - 0.5, at.z + 6.525).length(), 2.6, "stopped at %s" % at)
