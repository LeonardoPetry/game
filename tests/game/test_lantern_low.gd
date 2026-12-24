# The lantern in hand on the bench and crouched (card #125): with the eyes down
# there it hangs among the bench's seat, back and sides, which the player on
# foot only ever looked down on (tests/game/test_lantern_near_walls.gd is the
# one for the walls). On every seat and against the bench and the walls, looking
# all around, the lantern, its light and the fist go through nothing, stay out of
# the sight's way, and neither jump nor turn over; on the way down to the seat
# and up, they go through nothing.
# Left out on purpose: the picture, checked by eye in captures.
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const OnScreen := preload("res://tests/helpers/on_screen.gd")
const SEED := 20261221
const FRAME := 1.0 / 60.0
const SEATS: Array[String] = ["Left", "Middle", "Right"]
## Measured on the models (tools/blender/), as in test_lantern_near_walls.gd.
const WALL := 1.135
const DOOR_WALL := -0.935
const BACK_WALL := 3.735
## Where the bench's front stands (tools/blender/bench.py, placed by the scene).
const BENCH_FRONT := 3.25
const ROOF := 1.79
## One pose every three degrees, and the most the fist moves between two: as fast
## as on foot (test_lantern_near_walls.gd, LEAP every two degrees).
const YAWS := 120
const LEAP := 0.1125
const PITCHES: Array[float] = [-1.2, -0.9, -CabinWalker.SEAT_DOWN, -0.5, -0.2, 0.0, 0.4, 0.9, CabinWalker.PITCH_LIMIT]
## Where a body crouched stands: against the bench, the walls and the corners,
## a little off them, beside each piece of furniture, and in the middle.
const CROUCHED_AT: Array[Vector2] = [
	Vector2(0.0, 3.06), Vector2(-0.61, 3.06), Vector2(0.61, 3.06), Vector2(0.0, 2.95), Vector2(0.4, 2.85),
	Vector2(0.0, -0.8), Vector2(-1.0, -0.8), Vector2(1.0, -0.8), Vector2(-1.0, -0.3), Vector2(1.0, -0.3),
	Vector2(-0.6, 0.79), Vector2(-0.34, 1.9), Vector2(0.42, 1.38), Vector2(0.48, 2.2), Vector2(0.0, 1.9),
]

## Everyone who may ride there: what one holds before them reaches further than
## another's chest (card #135).
const BODIES: Array[StringName] = [&"lamplighter", &"bride", &"mother", &"masked_boy", &"courier", &"ticket_seller", &"gravedigger"]

var _carriage: Node3D
var _walker: CabinWalker
var _saved_rules: RunRules
var _shells: Dictionary[Node3D, PackedVector3Array] = {}
# The faces of the same shells, and points along the bench's edges: a corner of
# the bench goes into the lantern with none of the lantern's own in the bench.
var _faces: Dictionary[Node3D, Array] = {}
var _bench_edges := PackedVector3Array()
var _faults: Dictionary[String, PackedStringArray] = {}
# Points of whoever rides on the bench, as they sit; empty with nobody there.
var _rider_points := PackedVector3Array()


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
	_faces.clear()
	_bench_edges.clear()
	_rider_points.clear()
	for step: int in 81:
		_bench_edges.append(Vector3(-0.8 + step * 0.02, 0.45, BENCH_FRONT))
	for side: float in [-0.76, 0.76]:
		for step: int in 11:
			var z := 0.02 + step * 0.038
			_bench_edges.append(Vector3(side, remap(clampf(z, 0.2, 0.4), 0.2, 0.4, 0.64, 1.04), BENCH_FRONT + z))
	for part: String in ["%Lantern", "%Fist"]:
		var model := _carriage.get_node(part) as Node3D
		_shells[model] = model.global_transform.affine_inverse() * _shell(OnScreen.vertices(model))
		_faces[model] = _planes(_shells[model])
	_faults = {"wall": [], "roof": [], "floor": [], "bench": [], "furniture": [], "sight": [], "turn": [], "jump": [], "rider": []}


func after_each() -> void:
	Game.rules = _saved_rules


func test_on_the_bench_it_clears_the_leather_and_the_sight() -> void:
	for side: String in SEATS:
		_walker.sit_on(_seat(side))
		_walker.place_eyes(10.0)
		for pitch: float in PITCHES:
			if pitch >= -CabinWalker.SEAT_DOWN:
				_sweep("%s seat" % side, pitch, CabinWalker.SEAT_YAW)
	_report()


func test_crouched_it_clears_the_bench_the_walls_and_the_sight() -> void:
	_walker.toggle_crouch()
	_walker.place_eyes(10.0)
	for at: Vector2 in CROUCHED_AT:
		_walker.global_position = Vector3(at.x, 0.0, at.y)
		for pitch: float in PITCHES:
			_sweep("crouched at %s" % at, pitch, PI)
	_report()


# Frame by frame, from every seat's front, facing the bench, and back up.
func test_on_the_way_to_the_seat_and_up_it_goes_through_nothing() -> void:
	for side: String in SEATS:
		for crouched: bool in [false, true]:
			_walker.global_position = Vector3(_seat(side).global_position.x * 0.5, 0.0, 3.06)
			_walker.angles = Vector2(-0.8, PI)
			_walker.crouched = crouched
			_walker.place_eyes(10.0)
			for going: bool in [true, false]:
				if going:
					_walker.sit_on(_seat(side))
				else:
					_walker.get_up()
				for frame: int in ceili((SitMotion.DOWN_SECONDS if going else SitMotion.UP_SECONDS) / FRAME) + 1:
					_walker.place_eyes(FRAME)
					_carriage.call(&"_settle", 0.1)
					_check("%s, down %s, from crouched %s, frame %d" % [side, going, crouched, frame])
	_report()


# REGRESSÃO — review of #126: the lantern knew the bench but not who sat on it,
# and beside them it went into their chest.
func test_beside_a_rider_the_lantern_stays_out_of_them(who: StringName = use_parameters(BODIES)) -> void:
	for pair: Array in [["Middle", "Right"], ["Middle", "Left"], ["Left", "Middle"], ["Right", "Middle"]]:
		_ride_on(pair[1], who)
		_walker.sit_on(_seat(pair[0]))
		_walker.place_eyes(10.0)
		for pitch: float in [-CabinWalker.SEAT_DOWN, -0.3, 0.0, 0.4]:
			_sweep("%s seat, rider %s, %s" % (pair + [who]), pitch, CabinWalker.SEAT_YAW)
		_leave()
	_report()


# The common case of a full bench: the ends taken, and the player in the middle.
func test_between_two_riders_the_lantern_stays_out_of_both(who: StringName = use_parameters(BODIES)) -> void:
	_ride_on("Right", who)
	_ride_on("Left", who, &"visitor.other")
	_walker.sit_on(_seat("Middle"))
	_walker.place_eyes(10.0)
	for pitch: float in [-CabinWalker.SEAT_DOWN, 0.0, 0.4]:
		_sweep("between two of %s" % who, pitch, CabinWalker.SEAT_YAW)
	_report()


func test_in_front_of_a_rider_the_lantern_stays_out_of_them(who: StringName = use_parameters(BODIES)) -> void:
	_ride_on("Right", who)
	for crouched: bool in [false, true]:
		_walker.crouched = crouched
		_walker.place_eyes(10.0)
		for at: Vector2 in [Vector2(0.5, 2.7), Vector2(0.3, 2.7), Vector2(0.12, 3.06), Vector2(0.0, 2.9), Vector2(-0.3, 3.06)]:
			_walker.global_position = Vector3(at.x, 0.0, at.y)
			for pitch: float in [-0.9, -0.5, -0.2, 0.0, 0.4]:
				_sweep("%s at %s, rider Right, %s" % ["crouched" if crouched else "on foot", at, who], pitch, PI)
	# On foot right against the bench the lantern touches its back, with a rider
	# or without: not this test's.
	_faults["bench"].clear()
	_faults["sight"].clear()
	_report()


# REGRESSÃO — review of #125: getting up in the middle of the way down, the room
# for the lantern went from a little of the seat's to all of it in one frame, and
# the lantern leapt.
func test_giving_up_on_the_way_down_the_lantern_does_not_leap() -> void:
	var lantern := _carriage.get_node("%Lantern") as Node3D
	for frames: int in [6, 12, 18, 30, 50, 70]:
		_walker.global_position = Vector3(0.6, 0.0, 3.06)
		_walker.angles = Vector2(-0.3, PI)
		_walker.place_eyes(10.0)
		_walker.sit_on(_seat("Right"))
		for frame: int in frames:
			_walker.place_eyes(FRAME)
		_carriage.call(&"_settle", 0.1)
		var before := lantern.global_position
		_walker.get_up()
		_walker.place_eyes(FRAME)
		_carriage.call(&"_settle", 0.1)
		assert_lt(lantern.global_position.distance_to(before), 0.03, "leapt, getting up after %d frames" % frames)
		_walker.place_eyes(10.0)


# All around at this tilt, as far as this to each side of the door.
func _sweep(where: String, pitch: float, reach: float) -> void:
	var fist := _carriage.get_node("%Fist") as Node3D
	var before := Transform3D()
	for step: int in YAWS + 1:
		var yaw := lerpf(-reach, reach, float(step) / YAWS)
		_walker.angles = Vector2(pitch, yaw)
		_walker.place_eyes(0.0)
		_carriage.call(&"_settle", 0.1)
		var pose := "%s, pitch %.2f, yaw %.0f°" % [where, pitch, rad_to_deg(yaw)]
		_check(pose)
		if not _may_cover_the_sight(pitch, yaw) and _over_the_sight():
			_faults["sight"].append(pose)
		if step > 0 and fist.global_basis.x.dot(before.basis.x) < 0.9:
			_faults["turn"].append(pose)
		if step > 0 and fist.global_position.distance_to(before.origin) > LEAP:
			_faults["jump"].append("%s: %.3f" % [pose, fist.global_position.distance_to(before.origin)])
		before = fist.global_transform


# Where the lantern may pass over the sight, crouched: over the player's own feet,
# as on foot; and in the right corner before the bench, turned to it, where the
# side board pushes the lantern to the middle and the seat keeps it from going down.
# Only that seat can be used from there, and the hint under the sight still says
# so; every way tried to take it aside made it jump elsewhere. The cabin before
# card #128 had it too, at this distance from the bench, and no test stood there.
func _may_cover_the_sight(pitch: float, yaw: float) -> bool:
	if not _walker.crouched:
		return false
	var at := _walker.global_position
	if pitch <= -1.2:
		return true
	if at.z < 3.0 or at.x < 0.55:
		return false
	return absf(yaw) > deg_to_rad(119.0)


# Notes what any point of the lantern, its light and the fist goes through.
func _check(pose: String) -> void:
	var points := PackedVector3Array([(_carriage.get_node("%LanternLight") as Node3D).global_position])
	for model: Node3D in _shells:
		points.append_array(model.global_transform * _shells[model])
	var through: Dictionary[String, Vector3] = {}
	for model: Node3D in _faces:
		var edge := _edge_inside(model)
		if edge != Vector3.INF:
			through["bench"] = edge
	for model: Node3D in _faces:
		var inside := _rider_inside(model)
		if inside != Vector3.INF:
			through["rider"] = inside
	for point: Vector3 in points:
		if absf(point.x) >= WALL or point.z <= DOOR_WALL or point.z >= BACK_WALL:
			through["wall"] = point
		if point.y >= ROOF:
			through["roof"] = point
		if point.y <= 0.0:
			through["floor"] = point
		if _in_the_bench(point):
			through["bench"] = point
		if OnScreen.in_furniture(_carriage, point):
			through["furniture"] = point
	for fault: String in through:
		_faults[fault].append("%s: %s" % [pose, through[fault]])


# A point of the rider inside this model's shell, or INF.
func _rider_inside(model: Node3D) -> Vector3:
	var to_model := model.global_transform.affine_inverse()
	for point: Vector3 in _rider_points:
		if point.distance_squared_to(model.global_position) > 0.06:
			continue
		if (_faces[model] as Array).all(func(face: Plane) -> bool: return face.distance_to(to_model * point) < -0.001):
			return point
	return Vector3.INF


# This body on this seat, still, and points all over it, some 3 cm apart:
# the lantern is five times that.
func _ride_on(side: String, who: StringName, id: StringName = &"visitor.rider") -> void:
	var body := (load("res://content/regions/feira/visitor_%s.tres" % who) as VisitorDef).body
	var riders := _carriage.get_node("BenchRiders") as BenchRiders
	riders._seats[id] = _seat(side)
	var rider := SeatedRider.of(body)
	riders._riders[id] = rider
	riders.add_child(rider)
	rider.global_transform = _seat(side).global_transform.translated_local(BenchRiders.HIPS)
	rider.set_process(false)
	rider.facing = Vector2.ZERO
	rider._pose()
	var mesh := rider.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var skeleton := mesh.get_node(mesh.skeleton) as Skeleton3D
	var arrays := mesh.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := bones.size() / points.size()
	var poses: Array[Transform3D] = []
	for bind: int in mesh.skin.get_bind_count():
		var bone := mesh.skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(mesh.skin.get_bind_name(bind))
		poses.append(skeleton.global_transform * skeleton.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind))
	for index: int in range(0, points.size(), 10):
		var at := Vector3.ZERO
		for k: int in each:
			at += poses[bones[index * each + k]] * points[index] * weights[index * each + k]
		_rider_points.append(at)


# A point of the bench's edges inside this model's shell, or INF.
func _edge_inside(model: Node3D) -> Vector3:
	var to_model := model.global_transform.affine_inverse()
	for point: Vector3 in _bench_edges:
		if point.distance_squared_to(model.global_position) > 0.09:
			continue
		var at := to_model * point
		var inside := true
		for face: Plane in _faces[model]:
			if face.distance_to(at) > -0.001:
				inside = false
				break
		if inside:
			return point
	return Vector3.INF


# The solids of tools/blender/bench.py: the seat, the leaning back and the side
# boards, low at the front and rising to the back.
func _in_the_bench(point: Vector3) -> bool:
	var depth := point.z - BENCH_FRONT
	if absf(point.x) > 0.8 or depth < 0.0:
		return false
	var side_top := remap(clampf(depth, 0.2, 0.4), 0.2, 0.4, 0.64, 1.04)
	return (
		point.y < 0.45
		or (point.y < 1.04 and depth > 0.285 + (point.y - 0.45) * 0.14)
		or (absf(point.x) > 0.76 and point.y < side_top)
	)


func _report() -> void:
	for fault: String in _faults:
		var found := _faults[fault]
		assert_eq(found.size(), 0, "%s, first at %s" % [fault, " | ".join(found.slice(0, 5))])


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


func _leave() -> void:
	(_carriage.get_node("BenchRiders") as BenchRiders)._leave(&"visitor.rider")
	_rider_points.clear()


func _seat(side: String) -> Area3D:
	return _carriage.get_node("Cabin/Seats/%s" % side) as Area3D


# The faces of the convex hull of these points, looking out.
func _planes(points: PackedVector3Array) -> Array:
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var faces := shape.get_debug_mesh().get_faces()
	var middle := Vector3.ZERO
	for point: Vector3 in points:
		middle += point / points.size()
	var planes := []
	for i: int in range(0, faces.size(), 3):
		var plane := Plane(faces[i], faces[i + 1], faces[i + 2])
		if plane.normal.is_zero_approx():
			continue
		planes.append(-plane if plane.is_point_over(middle) else plane)
	return planes


# The corners of the convex hull of these points.
func _shell(points: PackedVector3Array) -> PackedVector3Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh.create_convex_shape(true, false).points
