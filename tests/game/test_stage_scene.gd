# The stage outside the carriage, card #48: the layers of the region the
# carriage is in stand beside the road on both sides, at their distances, and
# ride past for a few seconds each time the carriage moves. The ride is only on
# the screen (decided by Leonardo on 16/12): the core has already put the
# carriage at the end of the road. The refuge has a stage of its own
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
	assert_almost_eq(Stage.ride_speed(0.0), 0.0, 0.001, "it starts at full speed")
	assert_almost_eq(Stage.ride_speed(Stage.RIDE_SECONDS * 0.5), Stage.TOP_SPEED, 0.001)
	assert_almost_eq(Stage.ride_speed(Stage.RIDE_SECONDS), 0.0, 0.001, "it ends at speed")
	assert_eq(Stage.ride_speed(Stage.RIDE_SECONDS + 1.0), 0.0, "it rides past its end")
	for step: int in 41:
		assert_true(Stage.ride_speed(Stage.RIDE_SECONDS * step / 40.0) >= 0.0, "it rides backwards")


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
	_ride_for(Stage.RIDE_SECONDS + 1.0)
	assert_false(_stage.riding, "the ride never ends")
	var after_setting_out: float = _stage.traveled
	assert_gt(after_setting_out, 0.0)
	_ride_for(2.0)
	assert_eq(_stage.traveled, after_setting_out, "the carriage rides while it stands")
	Game.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	_ride_for(Stage.RIDE_SECONDS + 1.0)
	assert_gt(_stage.traveled, after_setting_out, "taking a road does not ride")


# REGRESSÃO — review of #48, block 2: a road taken mid-ride dropped the speed
# to nothing for a frame and eased in again. It goes on at the speed of the
# ride under way, also when the ride was already slowing down.
func test_a_road_taken_mid_ride_keeps_its_speed() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	for into: float in [0.5, 0.9]:
		_ride_for(Stage.RIDE_SECONDS * into - _stage._ride_elapsed)
		var speed := _speed_now()
		Game.submit(TravelRoad.new(Game.rules.road_to(ContentFixture.NEAR if into < 0.7 else ContentFixture.GATE)))
		assert_almost_eq(_speed_now(), speed, Stage.TOP_SPEED * 0.05, "the ride jerked %s into it" % into)
		assert_true(_stage.riding)


# REGRESSÃO — review of #48, block 2: the sky, the ground and the dome stood at
# fixed distances, so a longer fog put the layers behind the sky and showed the
# ground's edge. They follow the stage's fog.
func test_the_sky_and_the_ground_reach_past_a_long_fog() -> void:
	var def := Game.content.region(ContentFixture.REGION).stage
	def.fog_end = 120.0
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	var skies := _stage.find_children("Sky*", "MeshInstance3D", true, false)
	assert_eq(skies.size(), 3, "a sky on each side and one down the road")
	for sky: Node3D in skies:
		# Its own plane's distance: the one down the road is slid sideways.
		assert_gt(absf(sky.global_position.dot(sky.global_basis.z)), def.fog_end, "the sky stands inside the fog")
	var ground := (_stage.get_node("Ground") as MeshInstance3D).mesh as PlaneMesh
	assert_gt(ground.size.x * 0.5, def.fog_end, "the ground ends inside the fog")
	var dome := (_stage.get_node("FogDome") as MeshInstance3D).mesh as SphereMesh
	assert_gt(dome.radius, absf((skies[0] as Node3D).global_position.x) * 1.2, "the dome cuts the sky")


# REGRESSÃO — card #141: the sky stood only on the two sides, and the open door
# looks down the road, so over it there was nothing but the fog's flat colour.
# Rays from the door's post, with the Feira's own painting, whose size decides
# how far the sky goes.
func test_the_sky_goes_on_behind_the_open_door() -> void:
	_open_in_the_feira()
	var eye := Vector3(0.0, 1.2, -0.3)
	for yaw: int in range(-60, 61, 5):
		for pitch: int in range(1, 44, 7):
			var ray := Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(pitch)).rotated(Vector3.UP, deg_to_rad(yaw))
			assert_true(_meets_a_sky(eye, ray), "no sky at yaw %d, pitch %d" % [yaw, pitch])


# The Feira's moon stays behind the sky of the side: one down the road would be
# one more, right over the visitor. It is painted from 340 of the 630 px on.
func test_the_sky_down_the_road_hides_its_moon() -> void:
	_open_in_the_feira()
	var side := (_stage.get_node("SkyRight") as Node3D).position.x
	var behind := _stage.get_node("SkyBehind") as MeshInstance3D
	var moon_left := behind.position.x + (behind.mesh as QuadMesh).size.x * (340.0 / 630.0 - 0.5)
	assert_gt(moon_left, side)


func _open_in_the_feira() -> void:
	_stage.free()
	Game.content = _saved_content
	ContentFixture.start_game_at_the_door(SEED)
	Game.submit(EnterRegion.new(&"region.feira"))
	_stage = (load(STAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(_stage)


func _meets_a_sky(from: Vector3, ray: Vector3) -> bool:
	for sky: MeshInstance3D in _stage.find_children("Sky*", "MeshInstance3D", true, false):
		var into := sky.global_transform.affine_inverse()
		var eye := into * from
		var ahead := into.basis * ray
		if is_zero_approx(ahead.z) or -eye.z / ahead.z <= 0.0:
			continue
		var at := eye - ahead * (eye.z / ahead.z)
		var half := (sky.mesh as QuadMesh).size * 0.5
		if absf(at.x) <= half.x and absf(at.y) <= half.y:
			return true
	return false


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
	assert_eq(_stage.find_children("Sky*", "MeshInstance3D", true, false).size(), 3, "the refuge has no sky")
	assert_not_null(_stage.get_node_or_null("Ground"), "the refuge has no ground")
	assert_gt(_panels_at(-4.0).size(), 0, "nothing on the left of the refuge")
	assert_gt(_panels_at(4.0).size(), 0, "nothing on the right of the refuge")
	assert_eq(_panels_at(-20.0).size(), 0, "the region shows at the refuge")


# Metres per second over the next frame.
func _speed_now() -> float:
	var before: float = _stage.traveled
	_stage._process(FRAME)
	return (_stage.traveled - before) / FRAME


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
