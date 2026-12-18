# The carriage interior of card #42: the cabin shows what the core decided at
# the door. The gap opens and the lantern is raised toward the door while the
# visitor there has been investigated with them in this encounter, and both go
# back when the visitor leaves the door. The cabin lives in the world's
# SubViewport of the main scene, seen through the seated camera.
#
# The catalog is the test visitor plus the door's actions and the balance, as
# in test_door_scene.gd, so new visitors in content/ do not move these tests.
# The Game autoload is shared by every test file, so its catalog and run are
# put back after this file.
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261214
const TEST_VISITOR := &"visitor.test_knocker"
const DOOR_GAP := &"investigation.door_gap"
const LANTERN := &"investigation.lantern"
const LIGHTNING := &"investigation.lightning"
const Carriage := preload("res://game/carriage/carriage.gd")
const Portrait := preload("res://game/door/portrait.gd")
const DOOR_CONTENT: Array[String] = ["res://content/door", "res://content/balance"]
# Long enough for the door and the lantern to settle where the core put them.
const SETTLE_FRAMES := 60
const FRAME := 1.0 / 30.0

var _carriage: Node3D
var _saved_content: ContentDB
var _saved_rules: RunRules


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules


func before_each() -> void:
	var defs: Array[Resource] = [
		load("res://tests/fixtures/visitor_test_knocker.tres"),
		load("res://tests/fixtures/portrait_hat_man.tres"),
	]
	_add_door_content(defs)
	Game.content = ContentDB.from_defs(defs, load("res://i18n/pt_BR.po") as Translation)
	assert_eq(Game.content.errors, PackedStringArray())
	Game.start_run(SEED)
	_carriage = _new_carriage()


func test_the_door_starts_shut_and_the_lantern_hanging() -> void:
	_settle()
	assert_almost_eq(_door_angle(), 0.0, 0.001)
	assert_lantern_at("LanternRest")


func test_the_gap_opens_when_the_core_records_it() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	_settle()
	assert_gt(_door_angle(), 0.1, "the door did not swing out")
	assert_lantern_at("LanternRest")


func test_the_gap_shuts_when_the_visitor_leaves_the_door() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	_settle()
	Game.submit(HoldDoor.new(TEST_VISITOR))
	_settle()
	assert_almost_eq(_door_angle(), 0.0, 0.001)


func test_the_lantern_is_raised_toward_the_door_and_lowered_after() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	_settle()
	assert_lantern_at("LanternRaised")
	assert_almost_eq(_door_angle(), 0.0, 0.001, "the lantern opened the gap")
	Game.submit(IgnoreVisitor.new(TEST_VISITOR))
	_settle()
	assert_lantern_at("LanternRest")


# REGRESSÃO — card #74: the portrait keeps the visitor the lightning sent away
# until the flash is over, but the gap shut and the lantern went down at once,
# so the second strike showed through a gap a third open.
func test_the_gap_and_lantern_wait_for_the_flash_of_a_visitor_the_lightning_sent_away() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	Game.submit(Investigate.new(TEST_VISITOR, &"investigation.ask"))
	_settle()
	# Patience 5: the gap and the lantern cost 1 each, asking 1 + 1 of
	# insistence, then the lightning 1 + 2.
	Game.submit(Investigate.new(TEST_VISITOR, LIGHTNING))
	assert_eq(Game.rules.visitor_at_door(), &"", "the lightning sent the visitor away")
	simulate(_carriage, 9, FRAME)
	assert_almost_eq(_door_angle(), Carriage.GAP_ANGLE, 0.01, "the gap shut during the flash")
	assert_lantern_at("LanternRaised")
	simulate(_carriage, ceili(Portrait.departure_seconds(Game.rules, TEST_VISITOR) / FRAME) + SETTLE_FRAMES, FRAME)
	assert_almost_eq(_door_angle(), 0.0, 0.001, "the gap stayed open")
	assert_lantern_at("LanternRest")


# REGRESSÃO — card #86: the cabin held the door only for the lightning, so the
# gap the last patience paid for never opened: the visitor was gone before it.
# The visitor is a copy: the .tres is cached and shared with the other tests.
func test_the_gap_that_sends_the_visitor_away_opens_while_they_go() -> void:
	var visitor := (load("res://tests/fixtures/visitor_test_knocker.tres") as VisitorDef).duplicate() as VisitorDef
	visitor.patience = 1
	var defs: Array[Resource] = [visitor, load("res://tests/fixtures/portrait_hat_man.tres")]
	_add_door_content(defs)
	Game.content = ContentDB.from_defs(defs, load("res://i18n/pt_BR.po") as Translation)
	Game.start_run(SEED)
	_carriage.free()
	_carriage = _new_carriage()
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	assert_eq(Game.rules.visitor_at_door(), &"", "the gap sent the visitor away")
	var departure := Portrait.departure_seconds(Game.rules, TEST_VISITOR)
	simulate(_carriage, floori(departure * 0.8 / FRAME), FRAME)
	assert_almost_eq(_door_angle(), Carriage.GAP_ANGLE, 0.01, "the gap never opened as they went")
	simulate(_carriage, ceili(departure / FRAME) + SETTLE_FRAMES, FRAME)
	assert_almost_eq(_door_angle(), 0.0, 0.001, "the gap stayed open after they went")


func test_a_new_run_shuts_the_gap() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	_settle()
	Game.start_run(SEED + 1)
	_settle()
	assert_almost_eq(_door_angle(), 0.0, 0.001)


# Card #57: the flame is where the player reads the oil. The catalog here has
# no map, so the roads are put in the log by hand: a road gone from the catalog
# still burns one length (tests/core/test_oil_rules.gd).
func test_the_flame_shrinks_with_the_oil_and_goes_out() -> void:
	_settle()
	var flame := _carriage.find_child("LanternFlame") as MeshInstance3D
	var light := _carriage.find_child("LanternLight") as OmniLight3D
	var full_size := flame.scale.x
	var full_light := light.light_energy
	assert_true(flame.visible)
	var balance := Game.content.balance()
	var roads_to_low := ceili(balance.lantern_oil * balance.flame_low_from / balance.oil_per_length)
	_burn_roads(roads_to_low)
	assert_eq(Game.rules.flame(), RunRules.FLAME_LOW)
	assert_lt(flame.scale.x, full_size * 0.9, "the flame did not shrink")
	assert_lt(light.light_energy, full_light * 0.9, "the cabin did not dim")
	_burn_roads(ceili(float(balance.lantern_oil) / balance.oil_per_length) - roads_to_low)
	assert_eq(Game.rules.flame(), RunRules.FLAME_OUT)
	assert_false(flame.visible, "the flame burns with no oil")
	assert_eq(light.light_energy, 0.0)


# REGRESSÃO — review of #57: the flash of a visitor the lightning sent away holds the door
# and the lantern, but not the flame.
func test_the_flame_follows_the_oil_during_a_visitor_s_flash() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	Game.submit(Investigate.new(TEST_VISITOR, &"investigation.ask"))
	_settle()
	Game.submit(Investigate.new(TEST_VISITOR, LIGHTNING))
	simulate(_carriage, 2, FRAME)
	for i: int in ceili(float(Game.content.balance().lantern_oil) / Game.content.balance().oil_per_length):
		Game.rules.state.facts.record(FactTypes.ROAD_TRAVELLED, 1, {"road": &"road.test.gone", "from": &"", "to": &""})
	Game.state_changed.emit()
	simulate(_carriage, 2, FRAME)
	assert_false((_carriage.find_child("LanternFlame") as MeshInstance3D).visible, "the flame waited for the flash")


# The cabin is loaded the whole game (section 7), also before any run starts.
func test_without_a_run_the_cabin_shows_nothing_open() -> void:
	Game.rules = null
	var carriage := _new_carriage()
	simulate(carriage, SETTLE_FRAMES, FRAME)
	assert_almost_eq((carriage.find_child("DoorHinge") as Node3D).rotation.y, 0.0, 0.001)


func test_the_main_scene_shows_the_cabin_through_the_seated_camera() -> void:
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	var world := main.find_child("World") as SubViewport
	var carriage := main.find_child("Carriage")
	assert_not_null(carriage, "the main scene has no cabin")
	if carriage != null:
		assert_true(world.is_ancestor_of(carriage), "the cabin is outside the world's SubViewport")
	assert_true(world.get_camera_3d() is SeatedCamera, "the world is not seen through the seated camera")


# Card #83: the player goes to the door. The camera leaves the bench for the
# door's spot and holds still there, and the hand rises from below the screen,
# its sleeve still cut by the bottom edge; back on the bench, all of it returns.
func test_at_the_door_the_camera_stands_at_the_door_and_holds_still() -> void:
	var camera := _carriage.find_child("SeatedCamera") as SeatedCamera
	var seat := camera.position
	_carriage.call(&"approach_door", true)
	_settle()
	assert_almost_eq(camera.position, (_carriage.find_child("DoorSpot") as Node3D).position, Vector3.ONE * 0.01)
	assert_true(camera.still, "the cursor still turns the view at the door")
	_carriage.call(&"approach_door", false)
	_settle()
	assert_almost_eq(camera.position, seat, Vector3.ONE * 0.01)
	assert_false(camera.still)


func test_the_hand_rises_from_below_the_screen_at_the_door() -> void:
	var hand := _carriage.find_child("Hand") as Control
	var bottom := hand.get_viewport_rect().size.y
	_settle()
	assert_gte(hand.position.y, bottom - 0.5, "the hand shows on the bench")
	_carriage.call(&"approach_door", true)
	_settle()
	assert_lt(hand.position.y, bottom - hand.size.y * 0.5, "the hand did not rise")
	assert_gt(hand.position.y + hand.size.y, bottom, "the sleeve ends above the bottom edge")
	_carriage.call(&"approach_door", false)
	_settle()
	assert_gte(hand.position.y, bottom - 0.5)


# Raised where it hangs from the bench, the lantern would fill the view at the
# door (seen in the captures of #83).
func test_the_lantern_raised_at_the_door_hangs_beside_it() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	_carriage.call(&"approach_door", true)
	_settle()
	assert_lantern_at("LanternAtDoor")
	_carriage.call(&"approach_door", false)
	_settle()
	assert_lantern_at("LanternRaised")


func test_a_click_on_the_door_asks_to_go_there_once() -> void:
	watch_signals(_carriage)
	var pick := _carriage.find_child("DoorPick") as Area3D
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	pick.input_event.emit(null, click, Vector3.ZERO, Vector3.ZERO, 0)
	assert_signal_emit_count(_carriage, "door_pressed", 1)
	_carriage.call(&"approach_door", true)
	pick.input_event.emit(null, click, Vector3.ZERO, Vector3.ZERO, 0)
	assert_signal_emit_count(_carriage, "door_pressed", 1, "a click at the door went to the door again")


func test_the_main_scene_ties_the_door_screen_to_the_cabin() -> void:
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	var world := main.find_child("World") as SubViewport
	var carriage := main.find_child("Carriage")
	var door := main.get_node("Interface/Door")
	var plaque := door.get_node("Plaque") as Control
	var camera := carriage.find_child("SeatedCamera") as SeatedCamera
	assert_true(world.physics_object_picking, "the world does not pick the door under the cursor")
	carriage.emit_signal(&"door_pressed")
	assert_true(plaque.visible, "the click on the door did not reach the door's screen")
	assert_true(camera.still, "the door's screen did not take the cabin to the door")
	door.call(&"leave_door")
	assert_false(camera.still)


func assert_lantern_at(marker: String) -> void:
	var lantern := _carriage.find_child("Lantern") as Node3D
	var at := _carriage.find_child(marker) as Node3D
	assert_almost_eq(lantern.global_position, at.global_position, Vector3.ONE * 0.01, "lantern not at %s" % marker)


func test_the_visitor_stands_outside_the_door() -> void:
	# Card #44: the portrait is seen through the gap, so it stands past the
	# door, on the side the gap opens to, with the visitor's own portrait.
	var portrait := _carriage.get_node("Portrait") as Node3D
	var door := _carriage.get_node("%DoorHinge") as Node3D
	assert_lt(portrait.global_position.z, door.global_position.z, "the portrait is inside the cabin")
	var figure := portrait.get_node("Figure") as MeshInstance3D
	assert_true(figure.visible)
	var texture: Texture2D = (figure.material_override as ShaderMaterial).get_shader_parameter(&"portrait")
	assert_eq(texture, (Game.content.visitor(TEST_VISITOR).portrait as PortraitDef).texture)


# Card #48: the door is at the back and the carriage rides away from it
# (decided by Leonardo on 16/12), so the layers pass on its sides. From the
# bench, a look out to each side, a little toward the door, crosses no part of
# the cabin, and the stage stands outside.
func test_each_side_wall_has_a_window_onto_the_stage() -> void:
	var eye := (_carriage.get_node("SeatedCamera") as Node3D).global_position
	for side: float in [-1.0, 1.0]:
		var outside := Vector3(side * 3.0, eye.y, eye.z - 1.3)
		for part: Node in _carriage.get_node("Cabin").find_children("*", "MeshInstance3D", true, false):
			var mesh := part as MeshInstance3D
			var box := mesh.global_transform * mesh.get_aabb()
			assert_null(box.intersects_segment(eye, outside), "%s shuts the window on the %s" % [mesh.name, "left" if side < 0.0 else "right"])
	assert_not_null(_carriage.get_node_or_null("Stage"), "nothing stands outside")


func test_the_lightning_shadow_falls_where_the_gap_shows_it() -> void:
	# Card #77: the shadow sat to the visitor's right, behind the door's edge,
	# and at 26° the hooded woman showed 0 px of it: a human looked like a
	# creature. The gap shows the visitor's left side from the seat.
	var camera := _carriage.get_node("SeatedCamera") as Camera3D
	var portrait := _carriage.get_node("Portrait") as Node3D
	var figure := camera.unproject_position((portrait.get_node("Figure") as Node3D).global_position)
	var shadow := camera.unproject_position((portrait.get_node("Shadow") as Node3D).global_position)
	# Pixels of the 480×270 screen: the shadow must stand clear of the figure
	# toward the gap, not hide behind it (6 cm to the right gave under 1 px).
	assert_gt(figure.x - shadow.x, 8.0, "the shadow hides behind the visitor or the door")


func _new_carriage() -> Node3D:
	var carriage: Node3D = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(carriage)
	return carriage


func _settle() -> void:
	simulate(_carriage, SETTLE_FRAMES, FRAME)


func _burn_roads(count: int) -> void:
	for i: int in count:
		Game.rules.state.facts.record(FactTypes.ROAD_TRAVELLED, 1, {"road": &"road.test.gone", "from": &"", "to": &""})
	Game.state_changed.emit()
	_settle()


func _door_angle() -> float:
	return (_carriage.find_child("DoorHinge") as Node3D).rotation.y


# The door's real actions and questions, after the defs a test brings.
func _add_door_content(defs: Array[Resource]) -> void:
	for folder: String in DOOR_CONTENT:
		for file: String in ResourceLoader.list_directory(folder):
			defs.append(load(folder.path_join(file)))
