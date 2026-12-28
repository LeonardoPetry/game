# Who rides on the step in the flesh (card #229): every visitor with a model hangs on
# there, hands and feet where they hold and stand however the road throws them, and
# goes through nobody at the window. Whoever has no model is the portrait
# (tests/game/test_step_riders.gd, whose people have none).
# Real catalog, on StepRiders alone or in the carriage; the run is put back after.
# Left out on purpose: what the bodies hide of the view (test_window_framing.gd), and
# whether the pose is good to look at, which the captures of tools/captura/gente.gd show.
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const OnScreen := preload("res://tests/helpers/on_screen.gd")
const Portrait := preload("res://game/door/portrait.gd")
const SEED := 20261227
const REGION := &"region.feira"
## How far the wrist is from what the hand holds, and the sole from the board, at most.
const AT_HAND := 0.075
const AT_FOOT := 0.02
## Two skirts side by side brush each other under this height; the rest of two people never.
const SKIRTS := 0.65

var _saved_rules: RunRules
var _riders: StepRiders


func before_each() -> void:
	_saved_rules = Game.rules
	Game.start_run(SEED)
	_riders = StepRiders.new()
	add_child_autofree(_riders)


func after_each() -> void:
	Game.rules = _saved_rules


func test_whoever_has_a_model_rides_in_the_flesh() -> void:
	var seen := 0
	for visitor: VisitorDef in Game.content.visitors():
		if visitor.body == null:
			continue
		seen += 1
		Game.start_run(SEED)
		_ride([visitor.id])
		assert_true(_riders.figure_of(visitor.id) is StepFigure, "%s is a portrait" % visitor.id)
	assert_gt(seen, 0)


func test_the_hands_hold_and_the_feet_stand_however_the_road_throws_them() -> void:
	for visitor: VisitorDef in Game.content.visitors():
		for place: int in StepRiders.FEET.size() if visitor.body != null else 0:
			var figure := _riders._body(visitor.body, place)
			_riders.add_child(figure)
			var worst_hand := 0.0
			var worst_foot := 0.0
			var hips: Array[Vector3] = []
			for frame: int in 60:
				figure.advance(0.25, 1.0)
				hips.append(figure.bone_at("hips"))
				for side: int in 2:
					var foot := figure.bone_at("foot." + StepFigure.SIDES[side])
					# The ankle of the model at rest is this high over its sole.
					var ankle: float = figure._rest(figure._bone("foot." + StepFigure.SIDES[side])).y
					worst_foot = maxf(worst_foot, absf(foot.y - ankle - StepRiders.FEET[place].y))
					assert_true(StepRiders.BOARD.grow(0.02).has_point(Vector3(foot.x, StepRiders.BOARD.get_center().y, foot.z)), "%s at %d: a foot in the air, at %s" % [visitor.id, place, foot])
					if figure.grips(side):
						worst_hand = maxf(worst_hand, figure.bone_at("hand." + StepFigure.SIDES[side]).distance_to(figure.holds[side]))
			assert_lt(worst_hand, AT_HAND, "%s at %d lets go" % [visitor.id, place])
			assert_lt(worst_foot, AT_FOOT, "%s at %d: off the board" % [visitor.id, place])
			assert_gt(hips[0].distance_to(hips[7]), 0.0, "%s: the road does not throw them" % visitor.id)
			figure.free()


# The picture tells nothing the core keeps to itself.
func test_a_human_and_an_impostor_hang_on_alike() -> void:
	var id := &"visitor.mother"
	var poses: Array[Array] = []
	for nature: StringName in [VisitorInstance.HUMAN, VisitorInstance.IMPOSTOR]:
		Game.start_run(SEED)
		Game.rules.state.visitors[id].nature = nature
		_ride([id])
		var figure := _riders.figure_of(id) as StepFigure
		figure.set(&"_time", 0.0)
		_riders._process(0.5)
		var pose: Array[Vector3] = [figure.position]
		for bone: String in ["hips", "chest", "head", "hand.L", "hand.R", "foot.L", "foot.R"]:
			pose.append(figure.bone_at(bone))
		poses.append(pose)
	for index: int in poses[0].size():
		assert_almost_eq(poses[0][index], poses[1][index], Vector3.ONE * 0.0001)


# At the door they are a portrait, which takes its time to go: the same person is not
# on the step meanwhile.
func test_whoever_climbs_is_on_the_step_only_once_gone_from_the_door() -> void:
	var id := &"visitor.mother"
	Game.rules.state.visitors[id].place = VisitorInstance.ON_STEP
	var fact := Game.rules.state.facts.record(FactTypes.VISITOR_CLIMBED, 1, {"visitor": id})
	Game.fact_recorded.emit(fact)
	Game.state_changed.emit()
	var figure := _riders.figure_of(id)
	var going := Portrait.departure_seconds(Game.rules, id)
	assert_gt(going, 0.0)
	assert_false(figure.visible, "in two places")
	_riders._process(going - 0.05)
	assert_false(figure.visible, "in two places")
	_riders._process(0.1)
	assert_true(figure.visible)
	assert_ne(figure.position, StepRiders.FEET[0], "out of nowhere")
	_riders._process(StepRiders.COMES_SECONDS)
	assert_eq(figure.position, StepRiders.FEET[0])


func test_who_falls_goes_down_with_the_body_turning() -> void:
	var id := &"visitor.courier"
	_ride([id])
	var camera := Camera3D.new()
	_riders.add_child(camera)
	camera.position = StepRiders.FACING
	camera.look_at(StepRiders.FEET[0] + Vector3.UP)
	camera.make_current()
	var figure := _riders.figure_of(id) as StepFigure
	var head := figure.bone_at("head")
	Game.rules.state.visitors[id].place = VisitorInstance.LOST
	Game.rules.state.facts.record(FactTypes.VISITOR_FELL, 1, {"visitor": id})
	Game.state_changed.emit()
	assert_false(figure.is_queued_for_deletion(), "gone in sight")
	_riders._process(0.3)
	assert_lt(figure.bone_at("head").y, head.y - 0.3)
	_riders._process(StepRiders.FALL_SECONDS)
	assert_true(figure.is_queued_for_deletion())


# Someone at the window's glass, or at the door, is a portrait: no body on the step
# passes through it, nor through the other on the step.
func test_the_bodies_pass_through_nobody() -> void:
	var carriage: Node3D = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(carriage)
	var flat: Array[Node3D] = []
	for path: String in ["WindowFace", "Portrait", "PortraitBeside"]:
		flat.append(carriage.get_node(path) as Node3D)
	var bodies: Array[Array] = [[], []]
	for visitor: VisitorDef in Game.content.visitors():
		for place: int in StepRiders.FEET.size() if visitor.body != null else 0:
			var figure := _riders._body(visitor.body, place)
			_riders.add_child(figure)
			figure.pose()
			var points := OnScreen.posed_faces(figure)
			figure.free()
			bodies[place].append([visitor.id, points])
			for face: Node3D in flat:
				var half := visitor.portrait.texture.get_width() * Portrait.PIXEL_SIZE * 0.5
				var into := face.global_transform.affine_inverse()
				var through := 0
				for point: Vector3 in points:
					var near := into * point
					if absf(near.x) < half and absf(near.z) < 0.02 and near.y > 0.0:
						through += 1
				assert_eq(through, 0, "%s at %d goes through the %s" % [visitor.id, place, face.name])
	for second: Array in bodies[1]:
		var solid := TriangleMesh.new()
		solid.create_from_faces(second[1])
		for first: Array in bodies[0]:
			if first[0] != second[0]:
				assert_eq(_edges_through(first[1], solid), 0, "%s goes through %s" % [first[0], second[0]])


# REGRESSÃO — review of #229: the second one to climb came along the step through the
# first, whom the still poses of the test above never meet.
# With the other at the rail, who goes over to the strap for them, or on it already.
func test_whoever_climbs_passes_through_nobody_on_the_way() -> void:
	var ids := _with_bodies()
	for index: int in ids.size() * 2:
		var first := ids[index % ids.size()]
		var second := ids[(index + 1) % ids.size()]
		if index < ids.size():
			Game.start_run(SEED)
			_ride([first])
		else:
			var left := ids[(index + 2) % ids.size()]
			_second(first, left)
			_lose(left, &"")
		_climb(second)
		var met := 0
		var worst := 0
		# Past the longest departure.
		for frame: int in 160:
			_riders._process(0.1)
			var there := _riders.figure_of(first)
			var comes := _riders.figure_of(second)
			if not comes.visible:
				continue
			if met > 0 and not _riders._coming.has(second):
				break
			met += 1
			var solid := TriangleMesh.new()
			solid.create_from_faces(OnScreen.posed_faces(there))
			worst = maxi(worst, _edges_through(OnScreen.posed_faces(comes), solid))
		assert_gt(met, 5, "%s was not seen on the way" % second)
		assert_eq(worst, 0, "%s goes through %s" % [second, first])
		assert_almost_eq((_riders.figure_of(first) as Node3D).position, StepRiders.FEET[1], Vector3.ONE * 0.001)
		assert_almost_eq((_riders.figure_of(second) as Node3D).position, StepRiders.FEET[0], Vector3.ONE * 0.001)


# Going over to the strap, one hand always has hold of something.
func test_who_makes_room_is_never_without_a_hold() -> void:
	for id: StringName in _with_bodies():
		Game.start_run(SEED)
		_ride([id])
		_climb(&"visitor.bride" if id != &"visitor.bride" else &"visitor.courier")
		var figure := _riders.figure_of(id) as StepFigure
		var worst := 0.0
		while figure.over < 1.0:
			_riders._process(0.05)
			var nearest := INF
			for side: int in 2:
				if figure.grips(side):
					var hand := figure.bone_at("hand." + StepFigure.SIDES[side])
					var rail := Geometry3D.get_closest_point_to_segment(hand, StepRiders.RAIL_FROM, StepRiders.RAIL_TO)
					nearest = minf(nearest, minf(_from_the_strap(hand), rail.distance_to(hand)))
			worst = maxf(worst, nearest)
		assert_lt(worst, 0.12, "%s: both hands in the air" % id)


# REGRESSÃO — review of #229: the strap was tied to the right hand, which in the Mãe has
# the doll: it hung from nothing, and she held nothing.
func test_the_second_holds_the_strap_with_every_free_hand() -> void:
	for id: StringName in _with_bodies():
		var figure := _second(id)
		var free := 0
		for side: int in 2:
			if figure.grips(side):
				free += 1
				assert_lt(_from_the_strap(figure.bone_at("hand." + StepFigure.SIDES[side])), AT_HAND, "%s, %s: the hand holds nothing" % [id, StepFigure.SIDES[side]])
		assert_gt(free, 0)


# REGRESSÃO — review of #229: an impostor who lets go in sight, or whom the
# Apresentador takes, stays as they are until nobody looks. The strap went at once, from
# under their hand, and told it.
func test_who_goes_unseen_keeps_the_strap_until_then() -> void:
	for taken: bool in [false, true]:
		var id := &"visitor.courier"
		var figure := _second(id)
		var camera := _watch()
		_lose(id, FactTypes.RINGMASTER_TOOK if taken else &"")
		_riders._process(0.1)
		assert_false(figure.is_queued_for_deletion(), "gone in sight")
		assert_lt(_from_the_strap(figure.bone_at("hand.L")), AT_HAND, "taken: %s, the strap tells it" % taken)
		camera.rotate_y(PI)
		_riders._process(0.1)
		assert_true(figure.is_queued_for_deletion())
		camera.free()


# With their hands off it, the strap hangs from the rail, whoever is or was there.
func test_nobody_s_strap_hangs_from_the_rail() -> void:
	var hanging := _strap_ends()
	var figure := _second(&"visitor.courier")
	assert_ne(_strap_ends(), hanging, "nobody pulls it")
	var camera := _watch()
	_lose(&"visitor.courier", FactTypes.VISITOR_FELL)
	_riders._process(StepRiders.FALL_SECONDS)
	assert_true(figure.is_queued_for_deletion())
	_riders._process(2.0)
	assert_almost_eq(_strap_ends().position, hanging.position, Vector3.ONE * 0.001)
	assert_almost_eq(_strap_ends().size, hanging.size, Vector3.ONE * 0.001)
	camera.free()


func _edges_through(points: PackedVector3Array, solid: TriangleMesh) -> int:
	var through := 0
	for index: int in range(0, points.size(), 3):
		if maxf(points[index].y, points[index + 1].y) > SKIRTS and not solid.intersect_segment(points[index], points[index + 1]).is_empty():
			through += 1
	return through


func _ride(ids: Array[StringName]) -> void:
	for id: StringName in ids:
		Game.rules.state.visitors[id].place = VisitorInstance.ON_STEP
		Game.rules.state.facts.record(FactTypes.VISITOR_CLIMBED, 1, {"visitor": id})
	Game.rules.state.region = REGION
	Game.state_changed.emit()


func _climb(id: StringName) -> void:
	Game.rules.state.visitors[id].place = VisitorInstance.ON_STEP
	Game.fact_recorded.emit(Game.rules.state.facts.record(FactTypes.VISITOR_CLIMBED, 1, {"visitor": id}))
	Game.state_changed.emit()


# This one in the second place, on the strap, with another in the first.
func _second(id: StringName, first: StringName = &"") -> StepFigure:
	Game.start_run(SEED)
	if first == &"":
		first = &"visitor.bride" if id != &"visitor.bride" else &"visitor.courier"
	_ride([first])
	_ride([id])
	_riders._process(0.1)
	return _riders.figure_of(id) as StepFigure


func _lose(id: StringName, how: StringName) -> void:
	Game.rules.state.visitors[id].place = VisitorInstance.LOST
	if how != &"":
		Game.rules.state.facts.record(how, 1, {"visitor": id})
	Game.state_changed.emit()


func _watch() -> Camera3D:
	var camera := Camera3D.new()
	_riders.add_child(camera)
	camera.position = StepRiders.FACING
	camera.look_at(StepRiders.FEET[1] + Vector3.UP)
	camera.make_current()
	return camera


func _with_bodies() -> Array[StringName]:
	var ids: Array[StringName] = []
	for visitor: VisitorDef in Game.content.visitors():
		if visitor.body != null:
			ids.append(visitor.id)
	assert_gt(ids.size(), 1)
	return ids


# How far this point is from the strap as it is drawn, or INF with none to see.
func _from_the_strap(point: Vector3) -> float:
	if not _riders._strap.visible:
		return INF
	var nearest := INF
	var faces := _riders._strap.mesh.get_faces()
	for index: int in range(0, faces.size(), 3):
		for corner: int in 3:
			var from := _riders._strap.transform * faces[index + corner]
			var to := _riders._strap.transform * faces[index + (corner + 1) % 3]
			nearest = minf(nearest, Geometry3D.get_closest_point_to_segment(point, from, to).distance_to(point))
	return nearest


func _strap_ends() -> AABB:
	return _riders._strap.transform * _riders._strap.mesh.get_aabb()
