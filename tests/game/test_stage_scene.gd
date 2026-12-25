# The stage outside the carriage, card #48: the layers of the region the
# carriage is in stand beside the road on both sides, at their distances, and
# ride past while the carriage moves. On a road the ride follows the core's time
# (card #156); out of the refuge it is only on the screen. The refuge has a stage of its own
# (card #127), where the carriage only stands.
# The catalog is the small region of ContentFixture, whose two layers have no
# pixels to load. The Game autoload is shared by every test file, so its
# catalog and run are put back after this one.
# Left out on purpose: how the stage looks (the sizes and the fog of the Feira),
# checked by eye in captures.
extends GutTest

const STAGE_SCENE := "res://game/stage/stage.tscn"
const SEED := 20261216
const Stage := preload("res://game/stage/stage.gd")
const FRAME := 1.0 / 30.0

var _stage: Node3D
var _saved_content: ContentDB
var _saved_rules: RunRules


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


# Put back connected, as in test_map_scene.gd: start_run cut the saved run from
# Game's signals.
func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


func before_each() -> void:
	Game.content = ContentFixture.db(ContentFixture.region())
	assert_eq(Game.content.errors, PackedStringArray())
	ContentFixture.start_game_at_the_door(SEED)
	_stage = (load(STAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(_stage)


func test_panels_wrap_around_the_carriage_and_keep_their_spacing() -> void:
	for traveled: float in [0.0, 3.0, 10.0, 26.5, 400.0]:
		var at: Array[float] = []
		for index: int in 4:
			at.append(Stage.panel_offset(index, 4, 10.0, traveled))
		for z: float in at:
			assert_between(z, -20.0, 19.999, "a panel left the row at %s m" % traveled)
		at.sort()
		for index: int in 3:
			assert_almost_eq(at[index + 1] - at[index], 10.0, 0.001, "a gap in the row at %s m" % traveled)


# The carriage rides away from the door, so what it passes goes toward the
# door and away behind it.
func test_riding_moves_the_panels_toward_the_door() -> void:
	var before := Stage.panel_offset(2, 4, 10.0, 0.0)
	assert_almost_eq(Stage.panel_offset(2, 4, 10.0, 3.0), before - 3.0, 0.001)


func test_the_ride_eases_in_and_out_and_stops() -> void:
	assert_almost_eq(Stage.ride_speed(0.0, Stage.SET_OUT_SECONDS), 0.0, 0.001, "it starts at full speed")
	assert_almost_eq(Stage.ride_speed(Stage.SET_OUT_SECONDS * 0.5, Stage.SET_OUT_SECONDS), Stage.TOP_SPEED, 0.001)
	assert_almost_eq(Stage.ride_speed(Stage.SET_OUT_SECONDS, Stage.SET_OUT_SECONDS), 0.0, 0.001, "it ends at speed")
	assert_eq(Stage.ride_speed(Stage.SET_OUT_SECONDS + 1.0, Stage.SET_OUT_SECONDS), 0.0, "it rides past its end")
	for step: int in 41:
		assert_true(Stage.ride_speed(Stage.SET_OUT_SECONDS * step / 40.0, Stage.SET_OUT_SECONDS) >= 0.0, "it rides backwards")


# REGRESSÃO — review of #48, block 2: at the refuge, with no stage, the gap
# and the windows showed the void. In a catalog with no view of the refuge, the
# night stands outside it.
func test_at_a_refuge_with_no_stage_only_the_night_stands_outside() -> void:
	assert_eq(_panels().size(), 0)
	assert_not_null(_stage.get_node_or_null("FogDome"), "the void stands outside the refuge")


func test_in_a_region_each_layer_stands_on_both_sides_of_the_road() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	var layers := Game.content.region(ContentFixture.REGION).stage.layers
	for layer: StageLayerDef in layers:
		var left := _panels_at(-layer.distance)
		var right := _panels_at(layer.distance)
		assert_gt(left.size(), 0, "no layer at %s m on the left" % layer.distance)
		assert_eq(right.size(), left.size(), "the sides of the layer at %s m differ" % layer.distance)
		var size := (left[0].mesh as QuadMesh).size
		assert_almost_eq(size.y, layer.height, 0.001)
		assert_almost_eq(size.x, layer.height * 630.0 / 270.0, 0.001, "the panel is stretched")
		assert_almost_eq(left[0].global_position.y - size.y * 0.5, Stage.GROUND_HEIGHT + layer.rise, 0.001, "the panel floats")


# A row must reach past the fog both ways, or its end would show.
func test_every_row_reaches_past_the_fog() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	var def := Game.content.region(ContentFixture.REGION).stage
	for layer: StageLayerDef in def.layers:
		var row := _panels_at(-layer.distance)
		var width := (row[0].mesh as QuadMesh).size.x
		assert_gt(row.size() * width * 0.5, def.fog_end, "the row at %s m ends inside the fog" % layer.distance)


func test_setting_out_and_taking_a_road_each_ride_a_while() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	assert_true(_stage.riding, "setting out does not ride")
	_ride_for(Stage.SET_OUT_SECONDS + 1.0)
	assert_false(_stage.riding, "the ride never ends")
	var after_setting_out: float = _stage.traveled
	assert_gt(after_setting_out, 0.0)
	_ride_for(2.0)
	assert_eq(_stage.traveled, after_setting_out, "the carriage rides while it stands")
	_road_of(12)
	Game.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	assert_true(_stage.riding, "taking a road does not ride")
	_ride_for(20.0)
	assert_true(_stage.riding, "the ride ended before the road")
	assert_lt(_stage.traveled - after_setting_out, 1.0, "the screen left the core behind")
	Ride.arrive(Game)
	assert_false(_stage.riding, "it rides on after the arrival")
	assert_almost_eq(_stage.traveled, after_setting_out + Stage.ridden(12.0, 12.0), 0.001)


# Card #156: the time in the core and the frames on the screen, side by side, as
# the game plays them. No frame jumps, and the halt comes with the arrival.
func test_the_ride_follows_the_road_s_time() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_ride_for(Stage.SET_OUT_SECONDS + 1.0)
	_road_of(12)
	Game.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	var start: float = _stage.traveled
	for step: int in 119:
		for frame: int in 3:
			var before: float = _stage.traveled
			_stage._process(FRAME)
			assert_between(_stage.traveled - before, 0.0, Stage.TOP_SPEED * FRAME * 1.01, "a jump at step %d" % step)
		Game.submit(PassTime.new(1))
		assert_almost_eq(_stage.traveled - start, Stage.ridden((step + 1) * 0.1, 12.0), 0.05)
	assert_lt(_stage.pace(), 0.05, "it does not slow down to the stop")
	Game.submit(PassTime.new(1))
	assert_false(_stage.riding)


# A run loaded on the road opens where it was: the stop ahead at its distance.
func test_a_run_loaded_on_the_road_goes_on_from_there() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_road_of(12)
	Game.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	Game.submit(PassTime.new(60))
	_stage = (load(STAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(_stage)
	assert_true(_stage.riding)
	assert_almost_eq(_stage.ride_left(), Stage.ridden(6.0, 12.0), 0.001)
	assert_eq(_stage.pace(), 1.0)


# REGRESSÃO — review of #48, block 2: a road taken mid-ride dropped the speed
# to nothing for a frame and eased in again. It goes on at the speed of the
# ride under way, also when the ride was already slowing down.
func test_a_road_taken_mid_ride_keeps_its_speed() -> void:
	_road_of(45)
	for into: float in [0.5, 0.9]:
		Game.submit(EnterRegion.new(ContentFixture.REGION))
		_ride_for(Stage.SET_OUT_SECONDS * into)
		var speed := _speed_now()
		Game.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
		assert_almost_eq(_speed_now(), speed, Stage.TOP_SPEED * 0.05, "the ride jerked %s into it" % into)
		assert_true(_stage.riding)
		Ride.arrive(Game)
		Ride.take(Game, ContentFixture.GATE_NEAR)
		Game.submit(ReturnToRefuge.new())


# REGRESSÃO — review of #48, block 2: the sky and the ground stood at
# fixed distances, so a longer fog put the layers behind the sky and showed the
# ground's edge. They follow the stage's fog.
func test_the_sky_and_the_ground_reach_past_a_long_fog() -> void:
	var def := Game.content.region(ContentFixture.REGION).stage
	def.fog_end = 120.0
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	var sky := (_stage.get_node("Sky") as MeshInstance3D).mesh as SphereMesh
	assert_gt(sky.radius, def.fog_end, "the sky stands inside the fog")
	var ground := (_stage.get_node("Ground") as MeshInstance3D).mesh as PlaneMesh
	assert_gt(ground.size.x * 0.5, def.fog_end, "the ground ends inside the fog")


# The first panel of each row stands half a panel from the carriage, so a
# short ride moves it without wrapping it around.
func test_the_panels_on_both_sides_follow_the_ride_toward_the_door() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	var distance := ContentFixture.stage().layers[0].distance
	var panels: Array[MeshInstance3D] = [_panels_at(-distance)[0], _panels_at(distance)[0]]
	var before: Array[float] = [panels[0].global_position.z, panels[1].global_position.z]
	_stage._process(FRAME * 30.0)
	for side: int in 2:
		assert_lt(panels[side].global_position.z, before[side], "a side does not ride toward the door")


func test_going_back_to_the_refuge_clears_the_stage() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	Game.submit(ReturnToRefuge.new())
	assert_eq(_panels().size(), 0)
	assert_not_null(_stage.get_node_or_null("FogDome"), "the void stands outside the refuge")
	assert_false(_stage.riding, "it rides into the refuge")


# REGRESSÃO — card #127: a run begins at the refuge, and nothing stood outside
# its windows. Its stage is there from the start, and it stands still.
func test_the_refuge_shows_its_own_stage_from_the_start() -> void:
	_open_with_refuge()
	_assert_shows_refuge()
	assert_false(_stage.riding, "the refuge rides")


func test_setting_out_and_coming_back_trades_the_stages() -> void:
	_open_with_refuge()
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	assert_gt(_panels_at(-20.0).size(), 0, "the region's far layer does not show")
	assert_true(_stage.riding, "setting out does not ride")
	_ride_for(2.0)
	Game.submit(ReturnToRefuge.new())
	_assert_shows_refuge()
	assert_false(_stage.riding, "it rides into the refuge")
	assert_eq(_stage.traveled, 0.0)


func _open_with_refuge() -> void:
	Game.content = ContentFixture.db(ContentFixture.with_refuge_stage())
	assert_eq(Game.content.errors, PackedStringArray())
	ContentFixture.start_game_at_the_door(SEED)
	_stage = (load(STAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(_stage)


# The refuge of the fixture has the region's nearer layer alone, on both sides.
func _assert_shows_refuge() -> void:
	assert_not_null(_stage.get_node_or_null("Sky"), "the refuge has no sky")
	assert_not_null(_stage.get_node_or_null("Ground"), "the refuge has no ground")
	assert_gt(_panels_at(-4.0).size(), 0, "nothing on the left of the refuge")
	assert_gt(_panels_at(4.0).size(), 0, "nothing on the right of the refuge")
	assert_eq(_panels_at(-20.0).size(), 0, "the region shows at the refuge")


# Metres per second over the next frame.
func _speed_now() -> float:
	var before: float = _stage.traveled
	_stage._process(FRAME)
	return (_stage.traveled - before) / FRAME


func _road_of(seconds: int) -> void:
	Game.content.road(ContentFixture.GATE_NEAR).seconds = seconds


func _ride_for(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_stage._process(FRAME)


func _panels() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for child: Node in _stage.find_children("Panel*", "MeshInstance3D", true, false):
		found.append(child as MeshInstance3D)
	return found


func _panels_at(x: float) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for panel: MeshInstance3D in _panels():
		if absf(panel.global_position.x - x) < 0.001:
			found.append(panel)
	return found
