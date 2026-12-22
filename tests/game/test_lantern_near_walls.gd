# The lantern in hand against the walls (card #122): it hangs 0.45 m ahead of
# the eyes and the body stops 0.18 m from a wall, so at the door the lantern,
# the fist and the light all stood outside, and the cabin went dark. The body
# goes here by its real collision to each wall and corner, and looks around: everything carried stays inside, out of the sight's way.
# Left out on purpose: the light on the walls, which tests/render/
# render_test_lantern_near_walls.gd measures on the picture.
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const OnScreen := preload("res://tests/helpers/on_screen.gd")
const SEED := 20261221
## Steps of the body toward a wall, in metres: enough to cross the cabin.
const STEP := 0.02
const STEPS := 100
## The innermost relief of the walls (the door's frame) and the hatch's
## underside, measured on the models (tools/blender/).
const WALL := 0.935
const ROOF := 1.79
const YAWS := 16
const PITCHES: Array[float] = [-1.3, -0.6, 0.0, 0.6, 1.3]
## The walls and corners the body can reach: the bench keeps it off the back.
const WAYS: Array[Vector2] = [
	Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1),
]

var _carriage: Node3D
var _walker: CabinWalker
var _saved_rules: RunRules
# The outermost points of the lantern and of the fist, each in its own space:
# every vertex, in every pose, took a minute.
var _shells: Dictionary[Node3D, PackedVector3Array] = {}


func before_each() -> void:
	_saved_rules = Game.rules
	Game.start_run(SEED)
	var window := SubViewport.new()
	window.size = WorldView.WORLD_SIZE
	add_child_autofree(window)
	_carriage = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	window.add_child(_carriage)
	_walker = _carriage.get_node("Walker")
	_carriage.set(&"lantern_in_hand", true)
	_shells.clear()
	for part: String in ["%Lantern", "%Fist"]:
		var model := _carriage.get_node(part) as Node3D
		_shells[model] = model.global_transform.affine_inverse() * _shell(OnScreen.vertices(model))


func after_each() -> void:
	Game.rules = _saved_rules


func test_against_any_wall_the_lantern_and_the_fist_stay_inside() -> void:
	for way: Vector2 in WAYS:
		await _walk(way)
		_look_around(func(pose: String) -> void:
			var out := _reach_out()
			assert_lt(out.x, WALL, "through a wall, %s, %s" % [way, pose])
			assert_lt(out.y, ROOF, "through the roof, %s, %s" % [way, pose]))


# Pulled back at the height of the eyes, the fist would stand in the middle of
# the picture, over what the player walked up to use.
func test_against_any_wall_the_sight_stays_clear() -> void:
	var center := Vector2(WorldView.WORLD_SIZE) / 2.0
	for way: Vector2 in WAYS:
		await _walk(way)
		_look_around(func(pose: String) -> void:
			for model: Node3D in _shells:
				var seen := PackedVector2Array()
				for point: Vector3 in model.global_transform * _shells[model]:
					if not _walker.eyes.is_position_behind(point):
						seen.append(_walker.eyes.unproject_position(point))
				var hull := Geometry2D.convex_hull(seen)
				assert_false(hull.size() > 2 and Geometry2D.is_point_in_polygon(center, hull), "%s over the sight, %s, %s" % [model.name, way, pose]))


# Pulled back, the fist comes close to its shoulder, where its turn could flip.
func test_turning_against_a_wall_the_fist_does_not_jump() -> void:
	var fist := _carriage.get_node("%Fist") as Node3D
	for way: Vector2 in WAYS:
		await _walk(way)
		var before := Transform3D()
		for step: int in 181:
			_walker.angles = Vector2(0.0, TAU * step / 180.0)
			_place()
			if step > 0:
				assert_gt(fist.global_basis.x.dot(before.basis.x), 0.9, "the fist turns over, %s, step %d" % [way, step])
				assert_lt(fist.global_position.distance_to(before.origin), 0.05, "the fist jumps, %s, step %d" % [way, step])
			before = fist.global_transform


# The hatch's post looks up from close to the roof.
func test_at_the_hatch_s_post_it_stays_under_the_roof() -> void:
	Game.rules.state.post = RunState.POST_HATCH
	_walker.lock_to(_carriage.call(&"post_spot", RunState.POST_HATCH) as Node3D)
	_walker.place_eyes(10.0)
	_carriage.call(&"_settle", 1.0)
	assert_lt(_reach_out().y, ROOF, "through the roof")


# The oil is read on the flame: half a metre from the door it is still in sight.
func test_half_a_metre_from_the_door_the_flame_is_still_in_sight() -> void:
	_walker.global_position = Vector3(0.0, 0.0, -0.5)
	_walker.angles = Vector2.ZERO
	_place()
	assert_true(_walker.eyes.is_position_in_frustum((_carriage.get_node("%LanternFlame") as Node3D).global_position))


# From the middle of the cabin this way (facing the door), sliding along the
# walls, until the body stops.
func _walk(way: Vector2) -> void:
	_walker.global_position = Vector3(0.0, 0.0, 0.1)
	_walker.angles = Vector2.ZERO
	await wait_physics_frames(2)
	for step: int in STEPS:
		var hit := _walker.move_and_collide(Vector3(way.x, 0.0, way.y) * STEP)
		if hit != null:
			_walker.move_and_collide(hit.get_remainder().slide(hit.get_normal()))
	var at := _walker.global_position
	assert_gt(maxf(absf(at.x), -at.z), 0.75, "the body did not reach the wall, %s: %s" % [way, at])


func _look_around(check: Callable) -> void:
	for pitch: float in PITCHES:
		for step: int in YAWS:
			_walker.angles = Vector2(pitch, TAU * step / YAWS)
			_place()
			check.call("pitch %.1f, yaw %d°" % [pitch, step * 360 / YAWS])


func _place() -> void:
	_walker.place_eyes(0.0)
	_carriage.call(&"_settle", 0.1)


# How far from the middle of the cabin the lantern, its light and the fist reach
# (x: toward a wall; y: up).
func _reach_out() -> Vector2:
	var points := PackedVector3Array()
	for model: Node3D in _shells:
		points.append_array(model.global_transform * _shells[model])
	points.append((_carriage.get_node("%LanternLight") as Node3D).global_position)
	var out := Vector2.ZERO
	for point: Vector3 in points:
		out = out.max(Vector2(maxf(absf(point.x), absf(point.z)), point.y))
	return out


# The corners of the convex hull of these points.
func _shell(points: PackedVector3Array) -> PackedVector3Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh.create_convex_shape(true, false).points
