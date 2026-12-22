# The road and the stops in 3D (card #184; docs/brainstorm.md, "A estrada em 3D"),
# with the Feira's own content: what stands in the place of the paintings, and that
# the search and the aim stay where they were.
# Left out on purpose: how it looks, which is judged in captures
# (tools/captura/estrada.gd); the rules of the search, which the core has
# (tests/core) and the painted stops test (test_stop_scene.gd).
extends GutTest

const STAGE_SCENE := "res://game/stage/stage.tscn"
const Stage := preload("res://game/stage/stage.gd")
const RoadView := preload("res://game/stage/road_view.gd")
const REGION := &"region.feira"
const SIEGED := &"stop.feira.ferris_wheel"


func test_only_what_is_past_the_road_stays_painted() -> void:
	var def := Game.content.region(REGION).stage
	var stage := _stage(def)
	assert_true(stage.in_3d())
	assert_null(stage.get_node_or_null("Ground"), "the painted ground under the road's")
	for index: int in def.layers.size():
		assert_eq(stage.has_node("Layer%dLeft" % index), def.layers[index].distance >= Stage.PAST_ROAD, "layer %d" % index)
	assert_true(stage.has_node("Sky"))


func test_a_painted_stage_after_the_road_leaves_nothing_of_it() -> void:
	var stage := _stage(Game.content.region(REGION).stage)
	stage._show(Game.content.refuge_stage())
	assert_false(stage.in_3d())
	assert_null(stage.get_node_or_null("RoadView"))
	assert_not_null(stage.get_node_or_null("Ground"))


# The hook and the periscope aim at the panel; in 3D it is only not drawn.
func test_every_stop_stands_in_3d_with_its_finds_on_the_plane_of_the_aim() -> void:
	var seen := 0
	for stop: StopDef in _stops():
		var painting := _painting(stop)
		assert_not_null(painting.model, "%s is painted" % stop.id)
		assert_null(painting.root.get_node_or_null("Layer0"), "%s: the painting stands there too" % stop.id)
		for entry: StopFindDef in stop.finds:
			seen += 1
			painting.add_finds([entry.find.id] as Array[StringName], &"")
			var panel: MeshInstance3D = painting._finds[entry.find.id]
			assert_eq(panel.layers, 0, "%s: the flat %s shows" % [stop.id, entry.find.id])
			assert_not_null(panel.get_node_or_null("Solid"), "%s: %s has no body" % [stop.id, entry.find.id])
			assert_almost_eq(panel.position, Vector3(entry.model_at.x, Stage.GROUND_HEIGHT + entry.model_at.y, painting.plane()), Vector3.ONE * 0.001)
	assert_gt(seen, 0, "no find was looked at")


func test_the_pieces_of_a_stop_stand_on_the_relief() -> void:
	var stage := _stage(Game.content.region(REGION).stage)
	stage.traveled = 31.0
	for stop: StopDef in _stops():
		var painting := _painting(stop)
		painting.settle(stage)
		for index: int in stop.model.pieces.size():
			var piece := painting.model.get_child(index) as Node3D
			var at := painting.root.global_transform * piece.position
			var ground: float = RoadView.height_at(at.x, at.z + stage.traveled + stage.ride_left())
			assert_almost_eq(piece.position.y, Stage.GROUND_HEIGHT + ground, 0.05, "%s: piece %d" % [stop.id, index])


# A painting thins out near its place; a stop in 3D has the fog to go into.
func test_a_stop_in_3d_rides_off_into_the_fog() -> void:
	var stop := Game.content.stop(SIEGED)
	var painting := _painting(stop)
	assert_false(painting.gone(-20.0), "it vanishes in sight")
	assert_true(painting.gone(-StopView.MODEL_GONE_AT - 1.0))


func test_the_crowd_stands_in_the_flesh_and_is_still_aimed_at() -> void:
	var stop := Game.content.stop(SIEGED)
	var painting := _painting(stop)
	var crowd := Crowd.new(stop.layers[0], painting.plane(), painting.fog(), true)
	painting.root.add_child(crowd)
	var ids: Array[StringName] = [&"visitor.bride", &"visitor.mother"]
	crowd.show_named(ids)
	assert_eq(crowd._bodies.size(), Crowd.SILHOUETTES + ids.size())
	for id: StringName in ids:
		var figure: MeshInstance3D = crowd._figures[id]
		assert_eq(figure.layers, 0, "the flat %s shows" % id)
		var from := figure.global_position + figure.global_basis.z * 6.0
		assert_eq(crowd.named_at(from, -figure.global_basis.z), id)
	# Someone goes to the door: their body goes too.
	crowd.show_named([ids[0]] as Array[StringName])
	assert_eq(crowd._bodies.size(), Crowd.SILHOUETTES + 1)


func _stage(def: StageDef) -> Node3D:
	var stage: Node3D = (load(STAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(stage)
	stage._show(def)
	return stage


func _painting(stop: StopDef) -> StopView.Painting:
	var view := Node3D.new()
	add_child_autofree(view)
	var painting := StopView.Painting.new(stop, Game.content.region(REGION).stage)
	view.add_child(painting.root)
	return painting


func _stops() -> Array[StopDef]:
	var stops: Array[StopDef] = []
	for node: MapNodeDef in Game.content.region(REGION).map.nodes:
		if node.stop != null:
			stops.append(node.stop)
	return stops
