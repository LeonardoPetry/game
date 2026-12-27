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
	_carriage = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(_carriage)
	await wait_physics_frames(2)


func after_each() -> void:
	for action: StringName in CabinWalker.MOVE_ACTIONS:
		Input.action_release(action)


func test_at_the_refuge_the_door_stands_open_to_the_camp() -> void:
	simulate(_carriage, 60, FRAME)
	assert_almost_eq(_door_angle(), Carriage.OPEN_ANGLE, 0.01)
	assert_true(_camp().visible)
	assert_false((_carriage.get_node("Stage") as Node3D).visible, "the painted stage shows with the camp")


# The player walks out among the fire and the talk, which sound on the Exterior bus.
func test_at_the_refuge_nothing_muffles_the_outside() -> void:
	simulate(_carriage, 60, FRAME)
	var filter := AudioServer.get_bus_effect(AudioServer.get_bus_index(&"Exterior"), 0) as AudioEffectLowPassFilter
	assert_gt(filter.cutoff_hz, Carriage.MUFFLE_OPEN_HZ * 0.95)


func test_the_player_walks_out_of_the_door_and_down_to_the_ground() -> void:
	await _walk(&"move_forward", 150)
	assert_true(_walker().outside(), "never left the cabin")
	assert_almost_eq(_walker().position.y, GROUND, 0.08, "not on the camp's ground")


func test_the_player_walks_back_up_into_the_cabin() -> void:
	_walker().position = Vector3(0.0, GROUND + 0.05, -3.2)
	await _walk(&"move_back", 150)
	assert_false(_walker().outside(), "the steps do not lead back in")
	assert_almost_eq(_walker().position.y, 0.0, 0.02, "not on the cabin's floor")


# REGRESSÃO — card #224: where the ramp met the floor past its edge, the edge
# caught the body at some strides, so one walk up proves nothing: each start is
# another stride.
func test_no_stride_is_caught_at_the_sill() -> void:
	for inward: bool in [true, false]:
		for index: int in 12:
			var shift := 0.0083 * index
			_walker().position = Vector3(0.02 * (index % 4), GROUND + 0.05, -3.0 - shift) if inward else Vector3(0.0, 0.02, 0.2 + shift)
			var action := &"move_back" if inward else &"move_forward"
			var through := false
			Input.action_press(action)
			# About twice what the walk takes: a body that is caught runs out of it.
			for frame: int in 90:
				await wait_physics_frames(1)
				through = _walker().position.z > -0.6 if inward else _walker().position.z < -2.0
				if through:
					break
			Input.action_release(action)
			assert_true(through, "caught at %s going %s" % [_walker().position, "in" if inward else "out"])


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


# REGRESSÃO — revisão do #97: between the fence's ends and the wall across the
# road the player could walk off, and fall for ever past the ground. Every place
# a body fits, step by step from the foot of the stairs.
func test_the_camp_has_no_way_out() -> void:
	var body := CapsuleShape3D.new()
	body.radius = 0.18
	body.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = CabinWalker.WALLS
	query.exclude = [_walker().get_rid()]
	var space := _walker().get_world_3d().direct_space_state
	# Closer together than the body is wide, so no wall is stepped over.
	var step := 0.3
	var seen: Dictionary[Vector2i, bool] = {Vector2i(0, -8): true}
	var ahead: Array[Vector2i] = [Vector2i(0, -8)]
	var farthest := 0.0
	while not ahead.is_empty() and farthest < 22.0:
		var cell: Vector2i = ahead.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + way
			if seen.has(next):
				continue
			seen[next] = true
			var at := Vector2(next) * step
			query.transform.origin = _camp().to_global(Vector3(at.x, _camp().height_at(at.x, at.y) + 0.95, at.y))
			if not space.intersect_shape(query, 1).is_empty():
				continue
			farthest = maxf(farthest, at.distance_to(Vector2(RefugeCamp.FIRE.x, RefugeCamp.FIRE.z)))
			ahead.append(next)
	assert_gt(seen.size(), 1500, "the search never left the steps")
	assert_lt(farthest, 18.0, "a way out of the camp")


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
	var parts: Array[Node] = [_camp()]
	for path: String in ["Cabin/CabinWalls", "Cabin/DoorHinge/DoorLeaf", "Cabin/FurnitureModel", "Cabin/Bench", "Cabin/Periscope/Body", "Cabin/Hatch", "Cabin/Lantern", "Cabin/WindowCloth", "Cabin/LeftWindowCloth", "Fist", "Walker/Eyes/ReachingHand"]:
		parts.append(_carriage.get_node(path))
	for part: Node in parts:
		var found := 0
		for node: Node in part.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			# The mark and the covers themselves, and the flame, which no hand hides.
			if mesh.layers & WorldView.ACCENT_LAYER != 0 or mesh.name == &"LanternFlame" or mesh.mesh is BoxMesh or mesh.mesh is SphereMesh:
				continue
			found += 1
			assert_not_null(mesh.get_node_or_null("AccentCover"), "%s/%s lets the camp's red through" % [part.name, mesh.name])
		assert_gt(found, 0, "%s has nothing to check" % part.name)


# REGRESSÃO — Matheus, 22/12: the Feira's ground was level and its hill is
# round, so the houses at both ends hung in the air.
func test_the_feira_stands_on_its_hill() -> void:
	var fair := _camp().get_node("Feira")
	var mound: MeshInstance3D = null
	var model: MeshInstance3D = null
	for mesh: MeshInstance3D in fair.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh is SphereMesh and mesh.name != &"AccentCover":
			mound = mesh
		elif mesh.mesh is ArrayMesh and mesh.name != &"AccentCover":
			model = mesh
	var hill := TriangleMesh.new()
	hill.create_from_faces(mound.mesh.get_faces())
	var to_hill := mound.global_transform.affine_inverse() * model.global_transform
	# The lowest point of what stands in each strip of the fair, as wide as a house.
	var lowest: Dictionary[int, Vector3] = {}
	for point: Vector3 in model.mesh.get_faces():
		# The Ferris wheel and the fence's rails, in front, hang over by right.
		if (point.x > -2.0 and point.x < 12.0) or point.z > 4.95:
			continue
		var strip := floori(point.x / 6.0)
		if not lowest.has(strip) or point.y < lowest[strip].y:
			lowest[strip] = point
	assert_gt(lowest.size(), 7)
	for strip: int in lowest:
		var at := to_hill * lowest[strip]
		var under := hill.intersect_ray(Vector3(at.x, 100.0, at.z), Vector3.DOWN)
		assert_false(under.is_empty(), "past the hill at %d" % (strip * 6))
		if not under.is_empty():
			assert_lt(at.y, (under["position"] as Vector3).y, "in the air at %d" % (strip * 6))


func test_on_the_road_the_cabin_drops_its_covers() -> void:
	_set_out()
	for node: Node in _carriage.get_node("Cabin/CabinWalls").find_children("AccentCover", "MeshInstance3D", true, false):
		assert_false((node as MeshInstance3D).visible, "a cover stays on the road")


# Card #184: the road in 3D has reds of its own, which the cabin's walls have to
# cover; the painted one has none.
func test_on_the_road_in_3d_the_cabin_keeps_its_covers() -> void:
	_set_out()
	var stage: Node3D = _carriage.get_node("Stage")
	for in_3d: bool in [true, false]:
		var region := _saved_content.region(&"region.feira").stage.duplicate() as StageDef
		region.in_3d = in_3d
		stage._show(region)
		var covers := _carriage.get_node("Cabin/CabinWalls").find_children("AccentCover", "MeshInstance3D", true, false)
		assert_gt(covers.size(), 0, "no cover to look at")
		for node: Node in covers:
			assert_eq((node as MeshInstance3D).visible, in_3d, "in 3D: %s" % in_3d)


# The seats and the way to them: from the steps to the fire nothing is in the way.
func test_the_way_from_the_door_to_the_fire_is_open() -> void:
	await _walk(&"move_forward", 240)
	var at := _walker().position
	assert_lt(Vector2(at.x - 0.5, at.z + 6.525).length(), 2.6, "stopped at %s" % at)


# REGRESSÃO — card #97: the lantern in hand keeps inside the cabin's walls, and
# whoever walked out carrying it left it hanging in the air by the door.
func test_the_lantern_in_hand_goes_out_with_the_player() -> void:
	_carriage.set(&"lantern_in_hand", true)
	_walker().position = Vector3(0.5, GROUND + 0.05, -4.0)
	await wait_physics_frames(3)
	simulate(_carriage, 5, FRAME)
	var lantern := _carriage.get_node("%Lantern") as Node3D
	for at: Vector3 in [Vector3(0.5, GROUND, -4.0), Vector3(3.0, GROUND, 1.0), Vector3(0.0, GROUND, 9.5)]:
		_walker().position = at
		_walker().place_eyes(0.0)
		_carriage.call(&"_settle", 1.0)
		assert_lt(lantern.global_position.distance_to(_walker().eyes.global_position), 1.0, "left behind at %s" % at)


# The lantern follows the hand through the doorway with no jump.
func test_the_lantern_does_not_jump_through_the_doorway() -> void:
	_carriage.set(&"lantern_in_hand", true)
	var lantern := _carriage.get_node("%Lantern") as Node3D
	var before := Vector3.INF
	for step: int in 41:
		_walker().position = Vector3(0.0, 0.0, -0.3 - 0.03 * step)
		_walker().place_eyes(0.0)
		_carriage.call(&"_settle", 1.0)
		if before != Vector3.INF:
			assert_lt(lantern.global_position.distance_to(before), 0.12, "jumped at step %d" % step)
		before = lantern.global_position


func test_the_player_sits_on_a_log_facing_the_fire() -> void:
	var seats := _camp().find_children("LogSeat*", "Area3D", true, false)
	assert_gt(seats.size(), 1)
	_walker().position = Vector3(0.5, GROUND + 0.05, -4.0)
	await wait_physics_frames(10)
	for seat: Node in seats:
		_walker().sit_on(seat as Node3D)
		_walker().place_eyes(5.0)
		var eyes := _walker().eyes.global_transform
		var fire := _camp().to_global(RefugeCamp.FIRE) - eyes.origin
		fire.y = 0.0
		assert_lt((-eyes.basis.z).angle_to(fire.normalized()), 0.1, "%s does not face the fire" % seat.name)
		_walker().get_up()
		await wait_physics_frames(20)
		assert_almost_eq(_walker().position.y, GROUND, 0.08, "got up off the ground from %s" % seat.name)
		_walker().place_eyes(5.0)


# REGRESSÃO — review of #192: with a fifth visitor the logs stood inside each other.
func test_no_log_stands_in_another() -> void:
	# Everyone the game has: the other tests have a single visitor.
	Game.content = _saved_content
	var carriage := (load(CARRIAGE_SCENE) as PackedScene).instantiate() as Node3D
	add_child_autofree(carriage)
	var boxes: Array[PackedVector2Array] = []
	for seat: Node3D in carriage.get_node("Camp").find_children("LogSeat*", "Area3D", true, false):
		var size := ((seat.get_node("Pick") as CollisionShape3D).shape as BoxShape3D).size * 0.5
		var corners := PackedVector2Array()
		for corner: Vector3 in [Vector3(-size.x, 0, -size.z), Vector3(size.x, 0, -size.z), Vector3(size.x, 0, size.z), Vector3(-size.x, 0, size.z)]:
			var at := seat.transform * corner
			corners.append(Vector2(at.x, at.z))
		for other: PackedVector2Array in boxes:
			assert_eq(Geometry2D.intersect_polygons(corners, other).size(), 0, "%s stands in another" % seat.name)
		boxes.append(corners)
	assert_eq(boxes.size(), Game.content.visitors().size() + 1)


func test_setting_out_gets_the_player_up_from_the_log() -> void:
	_walker().sit_on(_camp().find_children("LogSeat*", "Area3D", true, false)[0] as Node3D)
	_set_out()
	assert_false(_walker().seated, "still on a log that is gone")
	_walker().place_eyes(1.0)
	assert_false(_walker().outside())
	assert_almost_eq(_walker().eyes.global_position.y, CabinWalker.EYE_HEIGHT, 0.05)


# The step's figures are cut at the waist for the window's view: seen from the
# camp they would float beside the carriage.
func test_nobody_floats_by_the_carriage_at_the_refuge() -> void:
	assert_false((_carriage.get_node("StepRiders") as Node3D).visible)
	_set_out()
	assert_true((_carriage.get_node("StepRiders") as Node3D).visible)


# REGRESSÃO — revisão do #97: every change of state, on the road too, put a
# player leaning on the shut door back in the middle of the cabin.
func test_leaning_on_the_shut_door_moves_nobody() -> void:
	_set_out()
	await wait_physics_frames(3)
	_walker().position = Vector3(0.1, 0.0, -0.84)
	Game.state_changed.emit()
	assert_eq(_walker().position, Vector3(0.1, 0.0, -0.84))


func test_setting_out_from_the_doorway_brings_the_player_in() -> void:
	_walker().position = Vector3(0.1, 0.0, -0.95)
	_set_out()
	assert_gt(_walker().position.z, -0.8, "left in the shut door")


func test_the_player_walks_faster_outside() -> void:
	assert_eq(_walker().speed(), CabinWalker.SPEED)
	_walker().position = Vector3(0.5, GROUND + 0.05, -4.0)
	assert_gt(_walker().speed(), CabinWalker.SPEED)


# A scene loaded on the road shows no camp, without having been at the refuge.
func test_a_carriage_loaded_on_the_road_has_no_camp() -> void:
	_set_out()
	var fresh := (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(fresh)
	assert_false((fresh.get_node("Camp") as Node3D).visible)
	assert_true((fresh.get_node("Stage") as Node3D).visible)
	for node: Node in fresh.get_node("Cabin/CabinWalls").find_children("AccentCover", "MeshInstance3D", true, false):
		assert_false((node as MeshInstance3D).visible, "a cover stands on the road")


# The models wear their surface as the game loads it: hard pixels, over the tone.
func test_the_camp_s_models_wear_their_surfaces() -> void:
	var folder := "res://assets/graphics/refuge/"
	var checked := 0
	for file: String in DirAccess.get_files_at(folder):
		if not file.ends_with(".glb"):
			continue
		var scene := (load(folder + file) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			for surface: int in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(surface) as BaseMaterial3D
				# The dropped mask and the dark of its eyes are plain tones, no grain.
				if material.resource_name in ["mask", "hollow"]:
					continue
				checked += 1
				assert_not_null(material.albedo_texture, "%s, %s is bare" % [file, material.resource_name])
				assert_eq(material.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST, file)
		scene.free()
	assert_gt(checked, 25)
