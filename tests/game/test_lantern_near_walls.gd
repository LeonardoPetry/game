# REGRESSÃO — card #122, the lantern in hand against the walls: it hangs 0.45 m
# ahead of the eyes and the body stops 0.18 m from a wall, so at the door the lantern,
# the fist and the light all stood outside, and the cabin went dark. The body
# goes here by its real collision to each wall and corner, and looks around:
# everything carried stays inside, out of the sight's way. The same against the
# furniture of the longer cabin (card #128).
# Left out on purpose: the light on the walls, which tests/render/
# render_test_lantern_near_walls.gd measures on the picture.
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const OnScreen := preload("res://tests/helpers/on_screen.gd")
const SEED := 20261221
## Steps of the body toward a wall, in metres: enough to cross the cabin.
const STEP := 0.02
const STEPS := 100
## The innermost relief of the side walls, of the door's and of the back one, and
## the hatch's underside, measured on the models (tools/blender/).
const WALL := 1.135
const DOOR_WALL := -0.935
const BACK_WALL := 3.735
const ROOF := 1.79
## Fine enough for what covers the sight or turns the fist over within a degree
## or two (review of #122).
const YAWS := 180
const PITCHES: Array[float] = [-CabinWalker.PITCH_LIMIT, SIGHT_FROM, -0.9, -0.4, -0.17, 0.0, 0.4, 0.9, 1.31, CabinWalker.PITCH_LIMIT]
## Leaning on a wall and looking farther down than this (69°), at the player's own
## feet, the fist may cover them: there is no room left to take it aside, and
## nothing to use there.
const SIGHT_FROM := -1.2
## The most the fist moves in one step of yaw, in metres: pulled in and down
## while the head turns beside a wall, it hurries but does not leap.
const LEAP := 0.075
## How far back from the wall the body also stands, in metres.
const BACK_OFF: Array[float] = [0.0, 0.04, 0.08, 0.2]
## The walls and corners the body can reach by the door: the furniture keeps it
## off the rest, and FURNITURE leans on that.
const WAYS: Array[Vector2] = [
	Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, -1), Vector2(1, -1),
]
## Where the body leans on each piece: the bunk's head, the bunk and its shelf,
## the stove, the workbench under its rail, and the corners before the bench.
const FURNITURE: Dictionary[String, Vector2] = {
	"bunk's head": Vector2(-0.6, 0.79), "bunk": Vector2(-0.33, 1.9), "stove": Vector2(0.41, 1.38),
	"workbench": Vector2(0.47, 2.2), "left corner": Vector2(-0.61, 3.06), "right corner": Vector2(0.61, 3.06),
}

var _carriage: Node3D
var _walker: CabinWalker
var _saved_rules: RunRules
# The outermost points of the lantern and of the fist, each in its own space:
# every vertex, in every pose, took a minute.
var _shells: Dictionary[Node3D, PackedVector3Array] = {}


func before_each() -> void:
	_saved_rules = Game.rules
	ContentFixture.start_game_at_the_door(SEED)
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


# At each wall and corner, and a little off it, all the way around at each tilt
# of the head: nothing goes through a wall or the roof, nothing stands over what
# the player walked up to use, and the fist, pulled back, does not turn over or
# jump from one turn of the head to the next. One sweep for all, with the first
# pose of each fault: an assert for each pose was too many.
func test_against_any_wall_it_stays_inside_clear_of_the_sight_and_steady() -> void:
	var faults: Dictionary[String, PackedStringArray] = {"wall": [], "roof": [], "sight": [], "turn": [], "jump": []}
	var fist := _carriage.get_node("%Fist") as Node3D
	for way: Vector2 in WAYS:
		await _walk(way)
		var touching := _walker.global_position
		for off: float in BACK_OFF:
			_walker.global_position = touching - Vector3(signf(way.x), 0.0, signf(way.y)) * off
			for pitch: float in PITCHES:
				var before := Transform3D()
				for step: int in YAWS + 1:
					_walker.angles = Vector2(pitch, TAU * step / YAWS)
					_place()
					var pose := "%s, %.2f off, pitch %.2f, yaw %.0f°" % [way, off, pitch, 360.0 * step / YAWS]
					var out := _reach_out()
					if out.x >= 0.0:
						faults["wall"].append("%s: %.3f" % [pose, out.x])
					if out.y >= ROOF:
						faults["roof"].append("%s: %.3f" % [pose, out.y])
					if pitch >= SIGHT_FROM and _over_the_sight():
						faults["sight"].append(pose)
					if step > 0 and fist.global_basis.x.dot(before.basis.x) < 0.9:
						faults["turn"].append(pose)
					if step > 0 and fist.global_position.distance_to(before.origin) > LEAP:
						faults["jump"].append(pose)
					before = fist.global_transform
	for fault: String in faults:
		assert_eq(faults[fault].size(), 0, "%s, first at %s" % [fault, "" if faults[fault].is_empty() else faults[fault][0]])


# The furniture stands in the room the lantern had: leaning on each piece, all
# around at each tilt, the lantern, its light and the fist go through none, stay
# out of the sight's way, and neither turn over nor jump. At SIGHT_FROM itself the
# sight is on the floor by the feet, where the furniture leaves nothing to use.
func test_against_the_furniture_it_goes_through_nothing_and_steady() -> void:
	var faults: Dictionary[String, PackedStringArray] = {"furniture": [], "wall": [], "roof": [], "sight": [], "turn": [], "jump": []}
	var fist := _carriage.get_node("%Fist") as Node3D
	for piece: String in FURNITURE:
		_walker.global_position = Vector3(FURNITURE[piece].x, 0.0, FURNITURE[piece].y)
		for pitch: float in PITCHES:
			var before := Transform3D()
			for step: int in YAWS + 1:
				_walker.angles = Vector2(pitch, TAU * step / YAWS)
				_place()
				var pose := "%s, pitch %.2f, yaw %.0f°" % [piece, pitch, 360.0 * step / YAWS]
				for model: Node3D in _shells:
					for point: Vector3 in model.global_transform * _shells[model]:
						if OnScreen.in_furniture(_carriage, point):
							faults["furniture"].append("%s: %s" % [pose, point])
							break
				var out := _reach_out()
				if out.x >= 0.0:
					faults["wall"].append(pose)
				if out.y >= ROOF:
					faults["roof"].append(pose)
				if pitch > SIGHT_FROM and _over_the_sight():
					faults["sight"].append(pose)
				if step > 0 and fist.global_basis.x.dot(before.basis.x) < 0.9:
					faults["turn"].append(pose)
				if step > 0 and fist.global_position.distance_to(before.origin) > LEAP:
					faults["jump"].append("%s: %.3f" % [pose, fist.global_position.distance_to(before.origin)])
				before = fist.global_transform
	for fault: String in faults:
		assert_eq(faults[fault].size(), 0, "%s, first at %s" % [fault, " | ".join(faults[fault].slice(0, 4))])


# The hatch's post looks up from close to the roof.
func test_at_the_hatch_s_post_it_stays_under_the_roof() -> void:
	Game.rules.state.post = RunState.POST_HATCH
	_walker.lock_to(_carriage.call(&"post_spot", RunState.POST_HATCH) as Node3D)
	_walker.place_eyes(10.0)
	_carriage.call(&"_settle", 1.0)
	assert_lt(_reach_out().y, ROOF, "through the roof")


# On the way to the door's post and back, from against the side wall: the eyes
# move and the body does not.
func test_going_to_a_post_and_back_it_stays_inside() -> void:
	await _walk(Vector2(-1, -1))
	_walker.angles = Vector2(0.4, 0.8)
	var spot := _carriage.call(&"post_spot", RunState.POST_DOOR) as Node3D
	for going: bool in [true, false]:
		if going:
			_walker.lock_to(spot)
		else:
			_walker.unlock()
		for frame: int in 60:
			_walker.place_eyes(1.0 / 30.0)
			_carriage.call(&"_settle", 0.1)
			assert_lt(_reach_out().x, 0.0, "through a wall, frame %d, going %s" % [frame, going])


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


# Whether the lantern or the fist covers the middle of the picture.
func _over_the_sight() -> bool:
	var to_eyes := _walker.eyes.global_transform.affine_inverse()
	for model: Node3D in _shells:
		var seen := PackedVector2Array()
		for point: Vector3 in to_eyes * model.global_transform * _shells[model]:
			if point.z < -OnScreen.NEAREST * 0.5:
				seen.append(Vector2(point.x, point.y) / -point.z)
		if seen.size() > 2 and Geometry2D.is_point_in_polygon(Vector2.ZERO, Geometry2D.convex_hull(seen)):
			return true
	return false


func _place() -> void:
	_walker.place_eyes(0.0)
	_carriage.call(&"_settle", 0.1)


# How far the lantern, its light and the fist reach: past a wall (x, under zero
# inside) and up (y).
func _reach_out() -> Vector2:
	var points := PackedVector3Array()
	for model: Node3D in _shells:
		points.append_array(model.global_transform * _shells[model])
	points.append((_carriage.get_node("%LanternLight") as Node3D).global_position)
	var out := Vector2(-INF, 0.0)
	for point: Vector3 in points:
		out = out.max(Vector2(maxf(absf(point.x) - WALL, maxf(DOOR_WALL - point.z, point.z - BACK_WALL)), point.y))
	return out


# The corners of the convex hull of these points.
func _shell(points: PackedVector3Array) -> PackedVector3Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh.create_convex_shape(true, false).points
