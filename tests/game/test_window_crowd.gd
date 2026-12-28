# The people pressed on the two windows in the Feira's siege (card #229): some at each,
# nobody twice, and only the right window has whom to call. On the real catalog, whose
# visitors have bodies, with the old ring's map (tests/helpers/old_ring.gd).
# Left out on purpose: a painted road's flat ones (test_siege_scene.gd), the gap where
# the named are aimed at (test_road_in_3d.gd), and how it looks, which the captures of
# tools/captura/gente.gd show.
extends GutTest

const OnScreen := preload("res://tests/helpers/on_screen.gd")
const SEED := 5
const REGION := &"region.feira"
const SIEGED := &"stop.feira.ferris_wheel"
const RIDER := &"visitor.mother"
## The windows' opening, as the cabin has it on each side: its middle and half its size.
const OPENING := Vector3(1.225, 1.15, 0.175)
const OPENING_HALF := Vector2(0.29, 0.28)

var _saved_content: ContentDB
var _saved_rules: RunRules
var _crowd: WindowCrowd


func before_each() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules
	Game.content = OldRing.content()
	Game.start_run(SEED)
	_crowd = WindowCrowd.new()
	add_child_autofree(_crowd)


func after_each() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules


func test_people_press_on_both_windows_only_in_the_siege() -> void:
	assert_false(_crowd.visible)
	_besiege()
	assert_true(_crowd.visible)
	await wait_process_frames(2)
	for side: float in [-1.0, 1.0]:
		assert_gt(_seen_through(side, Vector3(side * 0.45, 1.2, 0.3)), 0, "nobody at the window on %s" % side)
	Ride.take(Game, &"road.feira.ferris_wheel_camp")
	assert_false(_crowd.visible)


# One person at both windows, or here and out there with a name, would be in two places.
func test_no_body_is_seen_twice_and_none_shows_whose_it_is() -> void:
	_besiege()
	var of: Array[StringName] = []
	for figure: Node3D in _crowd.get_children():
		var id: StringName = figure.get_meta(&"of")
		assert_does_not_have(of, id, "twice at the windows")
		of.append(id)
		for mesh: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
			if mesh.layers == WorldView.ACCENT_LAYER:
				continue
			var material := mesh.material_override as ShaderMaterial
			assert_not_null(material, "%s wears their own paint" % id)
			if material != null:
				assert_lt((material.get_shader_parameter(&"dark") as Color).get_luminance(), 0.2, "%s: the face can be told" % id)
	assert_eq(of.size(), WindowCrowd.EYES.size() + WindowCrowd.EYES_LEFT.size())


# The light reaches the hands alone: no face comes as far ahead as the shader's reach.
func test_no_face_comes_up_to_the_light() -> void:
	_besiege()
	# The bodies take their pose once they are in the tree.
	await wait_process_frames(2)
	var reach: Vector2 = WindowCrowd.AHEAD
	for figure: Node3D in _crowd.get_children():
		var bones := figure.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var hand := bones.get_bone_global_pose(bones.find_bone("hand.L")).origin
		assert_gt(-hand.z, reach.y - 0.01, "%s: the hands stay in the dark" % figure.name)
		var chin := bones.get_bone_global_pose(bones.find_bone("head")).origin
		var ahead := 0.0
		var into := figure.global_transform.affine_inverse()
		for point: Vector3 in OnScreen.posed_faces(figure):
			var at := into * point
			if at.y > chin.y and absf(at.x) < 0.1:
				ahead = maxf(ahead, -at.z)
		assert_lt(ahead, reach.x, "%s: the face is lit" % figure.name)


func test_who_stands_by_the_step_leaves_it_to_its_riders() -> void:
	Game.rules.state.visitors[RIDER].place = VisitorInstance.ON_STEP
	_besiege()
	var by_the_step := _crowd.get_node("Right%d" % WindowCrowd.ON_THE_STEP) as Node3D
	assert_true(by_the_step.visible)
	Game.rules.state.facts.record(FactTypes.VISITOR_CLIMBED, 1, {"visitor": RIDER})
	Game.state_changed.emit()
	assert_eq(Game.rules.travellers(VisitorInstance.ON_STEP), [RIDER] as Array[StringName])
	assert_false(by_the_step.visible, "two people in one place")


# REGRESSÃO — review of #229: whoever rides inside, or stands at the door, was left out of
# account, and their own shape could press on the glass meanwhile.
func test_only_who_is_out_there_presses_on_the_glass() -> void:
	var places := {&"visitor.bride": VisitorInstance.INSIDE, &"visitor.courier": VisitorInstance.OUTSIDE, &"visitor.gravedigger": VisitorInstance.BESIDE, &"visitor.lamplighter": VisitorInstance.ON_ROOF, &"visitor.masked_boy": VisitorInstance.LOST}
	for id: StringName in places:
		_new_crowd()
		_besiege()
		Game.rules.state.visitors[id].place = places[id]
		_crowd.visible = false
		Game.state_changed.emit()
		assert_true(_crowd.visible)
		assert_does_not_have(_pressing(), id, "%s is %s too" % [id, places[id]])
		for side: String in ["Left", "Right"]:
			assert_gt(_crowd.find_children(side + "*", "", false, false).size(), 0, "nobody on the %s" % side)


# The same for one called out of the crowd in the siege: their shape goes, unseen.
func test_the_shape_of_who_is_called_goes_once_nobody_looks() -> void:
	_besiege()
	var id := _pressing()[0]
	var at := (_crowd.get_child(0) as Node3D).global_position + Vector3.UP
	var camera := Camera3D.new()
	add_child_autofree(camera)
	camera.look_at_from_position(WindowCrowd.FACING, at)
	camera.make_current()
	Game.rules.state.visitors[id].knock_again()
	Game.state_changed.emit()
	_crowd._process(0.1)
	assert_has(_pressing(), id, "gone in sight")
	camera.rotate_y(PI)
	_crowd._process(0.1)
	assert_does_not_have(_pressing(), id, "at the door and at the glass")


# REGRESSÃO — review of #229: a road loses one as the carriage comes to the siege, and they
# are still in sight on the step: the shape by it came up inside them.
func test_nobody_presses_where_one_just_lost_is_still_in_sight() -> void:
	var riders := StepRiders.new()
	add_child_autofree(riders)
	_new_crowd(riders)
	assert_true(Game.submit(EnterRegion.new(REGION)))
	Game.rules.state.visitors[RIDER].place = VisitorInstance.ON_STEP
	Game.rules.state.facts.record(FactTypes.VISITOR_CLIMBED, 1, {"visitor": RIDER})
	Game.state_changed.emit()
	var camera := Camera3D.new()
	add_child_autofree(camera)
	camera.look_at_from_position(StepRiders.FACING, StepRiders.FEET[0] + Vector3.UP)
	camera.make_current()
	Game.rules.state.visitors[RIDER].place = VisitorInstance.LOST
	Game.state_changed.emit()
	assert_eq(riders.shown(), [] as Array[StringName])
	var figure := riders.find_child("visitor_mother", true, false) as Node3D
	assert_false(figure.is_queued_for_deletion(), "gone in sight")
	_besiege(false)
	var by_the_step := _crowd.get_node_or_null("Right%d" % WindowCrowd.ON_THE_STEP) as Node3D
	assert_true(by_the_step == null or not by_the_step.visible, "two people in one place")


# The dark ones on the left ride in with the crowd, and are nobody to call.
func test_nobody_on_the_left_is_called() -> void:
	var stop := Game.content.stop(SIEGED)
	var view := Node3D.new()
	add_child_autofree(view)
	var painting := StopView.Painting.new(stop, Game.content.region(REGION).stage)
	view.add_child(painting.root)
	var crowd := Crowd.new(stop.layers[0], painting.plane(), painting.fog(), true)
	painting.root.add_child(crowd)
	crowd.show_named([&"visitor.bride", RIDER] as Array[StringName])
	var left := crowd.find_children("Left*", "Node3D", false, false)
	assert_eq(left.size(), Crowd.LEFT_SIDE.size())
	var eye := Vector3(0.0, 1.2, 0.2)
	for body: Node3D in left:
		assert_lt(body.global_position.x, -2.5, "in the carriage, or on its right")
		assert_gt(-body.global_basis.z.x, 0.7, "their back to the carriage")
		for up: float in [0.4, 0.9, 1.4]:
			assert_eq(crowd.named_at(eye, (body.global_position + Vector3.UP * up - eye).normalized()), &"")


func _new_crowd(riders: StepRiders = null) -> void:
	_crowd.free()
	Game.start_run(SEED)
	_crowd = WindowCrowd.new()
	_crowd.set(&"riders", riders)
	add_child_autofree(_crowd)


# Whose shapes press on the two windows now.
func _pressing() -> Array[StringName]:
	var of: Array[StringName] = []
	for figure: Node3D in _crowd.get_children():
		if not figure.is_queued_for_deletion():
			of.append(figure.get_meta(&"of"))
	return of


func _besiege(from_the_refuge := true) -> void:
	if from_the_refuge:
		assert_true(Game.submit(EnterRegion.new(REGION)))
	Game.rules.state.regions[REGION].siege_stop = SIEGED
	_quiet()
	assert_true(Ride.take(Game, &"road.feira.gate_camp"))
	_quiet()
	assert_true(Ride.take(Game, &"road.feira.ferris_wheel_camp"))
	assert_true(Game.rules.siege_active())


func _quiet() -> void:
	Game.rules.state.next_knock = RunState.NO_KNOCK
	Game.rules.state.pursuit = Pursuit.new()


# How many of the people a ray from the eye through the opening on this side meets.
func _seen_through(side: float, eye: Vector3) -> int:
	var met := 0
	for figure: Node3D in _crowd.get_children():
		var solid := TriangleMesh.new()
		solid.create_from_faces(OnScreen.posed_faces(figure))
		var hit := false
		for index: int in 64:
			var share := Vector2(index % 8, index / 8) / 3.5 - Vector2.ONE
			var at := Vector3(side * OPENING.x, OPENING.y + share.y * OPENING_HALF.y, OPENING.z + share.x * OPENING_HALF.x)
			hit = hit or not solid.intersect_ray(eye, (at - eye).normalized()).is_empty()
		met += int(hit)
	return met
