# The crossroads outside the side windows (card #168, game/stage/crossroads_view.gd): which
# road each window shows, that it is the one the rope by it takes, and what it leaves behind.
# On the Feira's own content, in the real cabin.
# Left out on purpose: how it looks, judged in captures, and the rules of the choice
# (tests/core/test_branch_maps.gd).
extends GutTest

const FEIRA := &"region.feira"

var _saved_content: ContentDB
var _saved_rules: RunRules
var _cabin: Node3D
var _view: CrossroadsView
var _stage: Node3D


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


# Put back connected, as in test_map_scene.gd.
func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


func before_each() -> void:
	Game.start_run(7)
	Game.rules.state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": FEIRA})
	Game.submit(EnterRegion.new(FEIRA))
	_cabin = (load("res://game/carriage/carriage.tscn") as PackedScene).instantiate()
	add_child_autofree(_cabin)
	_cabin.set_process(false)
	_view = _cabin.get_node("CrossroadsView")
	_stage = _cabin.get_node("Stage")
	_view._process(0.0)


func test_each_window_shows_the_road_its_rope_takes() -> void:
	for left: bool in [true, false]:
		var road := Game.content.road(Game.rules.way_by(left))
		var model := _view.sign_by(left)
		assert_not_null(model)
		assert_eq(_pieces(model), road.sign_model.pieces.size())
		for piece: Node in model.get_children():
			if piece.has_meta(&"piece"):
				var x := (piece as Node3D).global_position.x
				assert_lt(x if left else -x, -4.0, "%s is not out of its window" % piece.name)
		var heard := model.get_parent().get_node("Sound") as AudioStreamPlayer3D
		assert_eq(heard.stream, road.sign_sound)
		assert_eq(heard.bus, &"Exterior")
		assert_lt(heard.global_position.distance_to((_first_light(model)).global_position), 1.0, "it sounds away from what is seen")


# No sound is a clue alone (docs/hud.md): each comes with a light, and the two sides of a
# choice never show the same.
func test_no_two_sides_of_a_choice_look_alike() -> void:
	for map: MapDef in Game.content.region(FEIRA).every_map():
		for node: MapNodeDef in map.nodes:
			var signs: Array[StopModelDef] = []
			for road: RoadDef in map.roads:
				if road.from == node:
					signs.append(road.sign_model)
			if signs.size() == 2:
				assert_ne(_models(signs[0]), _models(signs[1]), node.id)


# What is ahead stands where the carriage will halt; what is behind goes away with the road.
func test_it_comes_with_the_road_and_goes_with_it() -> void:
	assert_almost_eq(_view.sign_by(true).global_position.z, 0.0, 0.01)
	_ride(&"road.feira.to_wreck")
	assert_null(_view.sign_by(true), "the wreck is no crossroads")
	assert_eq(_view._leaving.size(), 1)
	_arrive()
	assert_eq(_view._leaving.size(), 0, "the gate's crossroads stayed")
	_ride(&"road.feira.wreck_turnoff")
	var coming := _view.sign_by(false)
	assert_not_null(coming, "it pops in on arrival")
	assert_gt(coming.global_position.z, 5.0)
	_arrive()
	assert_almost_eq(coming.global_position.z, 0.0, 0.05)
	assert_eq(_view.sign_by(false), coming, "raised again on arrival")


func test_the_ground_of_the_side_roads_is_clear() -> void:
	var road: Node3D = _stage.get_node("RoadView")
	road._shares.clear()
	road.slide(_stage.get("traveled"))
	for thing: Array in road._things:
		var node: Node3D = thing[0]
		if thing.size() > 3 and thing[3]:
			assert_false(absf(node.position.z) < 2.0 and absf(node.position.x) > 4.0 and absf(node.position.x) < 9.0, "%s stands on a side road" % node.name)


# REGRESSÃO — review of #168: the strips of grass, kept with no distance from the road,
# went away whole by every stop and crossroads.
func test_the_grass_along_the_road_stays() -> void:
	var road: Node3D = _stage.get_node("RoadView")
	for index: int in 24:
		road.slide(index * 3.0)
		for thing: Array in road._things:
			if thing[0] is MultiMeshInstance3D:
				assert_true(thing[3], "a strip of grass went at %d m" % (index * 3))


# The game only logs what the catalog refuses: an empty piece shows nothing, and is no crash.
func test_a_sign_the_catalog_refuses_shows_nothing() -> void:
	var road := Game.content.road(&"road.feira.to_wreck")
	var whole := road.sign_model
	road.sign_model = StopModelDef.new()
	road.sign_model.pieces.append(StopPieceDef.new())
	_view._clear_all()
	_view._process(0.0)
	assert_null(_view.sign_by(true))
	assert_not_null(_view.sign_by(false))
	road.sign_model = whole


func test_the_night_swings_to_each_side_and_comes_back() -> void:
	_ride(&"road.feira.to_wreck")
	_view._swing.custom_step(CrossroadsView.SWING_OUT)
	assert_almost_eq(_stage.rotation.y, CrossroadsView.SWING, 0.001)
	_view._swing.custom_step(CrossroadsView.SWING_BACK)
	assert_almost_eq(_stage.rotation.y, 0.0, 0.001)
	assert_almost_eq(_view.rotation.y, 0.0, 0.001)


# REGRESSÃO: back at the refuge in the middle of a swing, the camp would stand crooked.
func test_nothing_of_it_follows_to_the_refuge() -> void:
	_ride(&"road.feira.to_wreck")
	_view._swing.custom_step(1.0)
	Game.start_run(8)
	_view._process(0.0)
	assert_eq(_stage.rotation.y, 0.0)
	assert_null(_view.sign_by(true))
	assert_eq(_view._leaving.size(), 0)


func _ride(road: StringName) -> void:
	assert_true(Game.submit(TravelRoad.new(road)), road)
	_view._process(0.0)


func _arrive() -> void:
	Ride.arrive(Game)
	_view._process(0.0)


func _pieces(model: StopModel) -> int:
	return model.get_children().filter(func(node: Node) -> bool: return node.has_meta(&"piece")).size()


func _first_light(model: StopModel) -> OmniLight3D:
	return model.get_children().filter(func(node: Node) -> bool: return node is OmniLight3D)[0]


func _models(sign_model: StopModelDef) -> Array:
	return sign_model.pieces.map(func(piece: StopPieceDef) -> String: return piece.model.resource_path)
