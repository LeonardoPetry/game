# Whoever climbed onto the roof unseen, through the periscope (card #99): not in
# its first look, never over a find, within the lens's reach at every stop of the
# Feira, and called to the door by aiming at them, with the real scene, the real
# content and the player's own key.
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261222
const FRAME := 1.0 / 30.0
const Stage := preload("res://game/stage/stage.gd")
const CLINGING := &"visitor.mother"

var _window: SubViewport
var _main: Node
var _view: StopView
var _stop: Control
var _saved_rules: RunRules
var _saved_content: ContentDB


func before_all() -> void:
	_saved_rules = Game.rules
	_saved_content = Game.content


func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


func before_each() -> void:
	# Every stop on one map: the carriage is put at each, whatever expedition has it.
	Game.content = OldRing.content()
	Game.content.region(&"region.feira").map.nodes = _saved_content.region(&"region.feira").every_node()
	Game.start_run(SEED)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	_window = SubViewport.new()
	_window.size = WorldView.WORLD_SIZE
	_window.add_child(_main)
	add_child_autofree(_window)
	_view = _main.get_node("WorldView/World/Carriage/StopView")
	_stop = _main.get_node("Interface/Stop")
	(_main.get_node("Posts") as CabinPosts).drives_mouse = false


func test_at_every_stop_the_lens_finds_them_only_by_turning_and_clear_of_the_finds() -> void:
	assert_true(Game.submit(EnterRegion.new(&"region.feira")))
	var stops := 0
	for node: MapNodeDef in _nodes():
		if node.stop == null:
			continue
		stops += 1
		_stand_at(node)
		_look()
		var camera := _periscope()
		var figure := _view.roof_figure().figure()
		assert_not_null(figure, "%s: nobody on the roof" % node.stop.id)
		if figure == null:
			continue
		camera._process(0.0)
		var box := _box_on(camera, figure)
		assert_false(_opening().intersects(box), "%s: seen at the first look" % node.stop.id)
		# The aim reaches them at the far end of the lens.
		camera.angles = Vector2(clampf(-0.24, camera.limits.position.x, camera.limits.end.x), camera.limits.end.y)
		camera._process(0.0)
		assert_eq(_view.named_at(camera, Vector2(0.5, 0.5)), CLINGING, "%s: out of the lens's reach" % node.stop.id)
		# Looking straight at each find, they do not cover it.
		for entry: StopFindDef in node.stop.finds:
			camera.angles = _view.angles_to(_view._here.spot_of(entry.find.id)) if _view._here._finds.has(entry.find.id) else Vector2.ZERO
			camera._process(0.0)
			assert_eq(_view.named_at(camera, Vector2(0.5, 0.5)), &"", "%s: over %s" % [node.stop.id, entry.find.id])
	assert_gt(stops, 2)


# REGRESSÃO — review of #99: turned all the way down, the lens showed the ground
# under the portrait's cut waist, half a body floating in the air.
func test_the_lens_never_sees_under_them() -> void:
	_go()
	var camera := _periscope()
	camera.angles = Vector2(camera.limits.position.x, camera.limits.end.y)
	for id: StringName in Game.rules.state.visitors:
		for other: VisitorInstance in Game.rules.state.visitors.values():
			other.place = VisitorInstance.AWAY
		Game.rules.state.visitors[id].place = VisitorInstance.ON_ROOF
		Game.state_changed.emit()
		camera._process(0.0)
		var box := _box_on(camera, _view.roof_figure().figure())
		assert_gte(box.end.y, _opening().end.y, "%s floats" % id)


func test_aimed_at_the_key_calls_them_to_the_door() -> void:
	_go()
	_step()
	assert_false((_stop.get_node("%Call") as Control).is_visible_in_tree(), "offered before they are found")
	_turn_to_them()
	assert_true((_stop.get_node("%Call") as Control).is_visible_in_tree(), "no hint to call them")
	_press_key(KEY_E)
	assert_eq(Game.rules.visitor_at_door(), CLINGING)
	assert_false(_view.periscope_up)
	assert_null(_view.roof_figure().figure(), "still on the roof")


func test_with_the_periscope_down_or_the_lantern_out_nobody_shows() -> void:
	_go()
	assert_not_null(_view.roof_figure().figure())
	Game.submit(PutOutLantern.new())
	assert_null(_view.roof_figure().figure(), "seen in the dark")
	Game.submit(LightLantern.new())
	assert_not_null(_view.roof_figure().figure())
	_view.lower_periscope()
	assert_null(_view.roof_figure().figure(), "seen from the window")


func _go() -> void:
	assert_true(Game.submit(EnterRegion.new(&"region.feira")))
	for node: MapNodeDef in _nodes():
		if node.stop != null:
			_stand_at(node)
			break
	_look()


func _nodes() -> Array[MapNodeDef]:
	return Game.content.region(&"region.feira").every_node()


# The carriage put at this point of the map, with nobody on their way to it.
func _stand_at(node: MapNodeDef) -> void:
	_view.lower_periscope()
	var state := Game.rules.state
	state.map_node = node.id
	state.regions[&"region.feira"].siege_stop = &""
	state.next_knock = RunState.NO_KNOCK
	state.post = RunState.WALKING
	for id: StringName in state.visitors:
		state.visitors[id].place = VisitorInstance.AWAY
	state.visitors[CLINGING].place = VisitorInstance.ON_ROOF
	state.next_noise = state.time_of_day + 1000
	Game.state_changed.emit()
	for frame: int in roundi((Stage.SET_OUT_SECONDS + 1.0) / FRAME):
		_view.stage._process(FRAME)
		_view._process(FRAME)
	assert_true(_view.halted())


func _look() -> void:
	assert_true(Game.submit(EnterPost.new(RunState.POST_PERISCOPE)))
	_stop.call(&"look_through_periscope")
	assert_true(_view.periscope_up)


func _turn_to_them() -> void:
	var camera := _periscope()
	camera.angles = Vector2(clampf(-0.24, camera.limits.position.x, camera.limits.end.x), camera.limits.end.y)
	camera._process(0.0)
	_step()


func _step() -> void:
	_stop._process(FRAME)


# What the eyepiece leaves open of the view.
func _opening() -> Rect2:
	var radius := WorldView.WORLD_SIZE.y * StopView.EYEPIECE_RADIUS
	return Rect2(Vector2(WorldView.WORLD_SIZE) * 0.5 - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)


func _box_on(camera: Camera3D, figure: MeshInstance3D) -> Rect2:
	var half := (figure.mesh as QuadMesh).size * 0.5
	var box := Rect2(camera.unproject_position(figure.global_transform * Vector3(half.x, half.y, 0.0)), Vector2.ZERO)
	for corner: Vector2 in [Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		box = box.expand(camera.unproject_position(figure.global_transform * Vector3(half.x * corner.x, half.y * corner.y, 0.0)))
	return box


func _periscope() -> SeatedCamera:
	return _view.get_node("Mount/Periscope") as SeatedCamera


func _press_key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = pressed
		_window.push_input(event, true)
