# A stop on the screen (card #55): the painting rides in and stands behind the
# carriage, each find shows only under the search that reveals it, the periscope
# is a second camera the player raises by stopping at its post, and the window's
# plaque offers the searches while the carriage stands there with nobody at the
# door (card #88). The lightning is the weather (card #90): no plaque calls it,
# it flashes as the time comes, and its find shows to whoever looked.
# The catalog is the small region of ContentFixture with its stop. The Game
# autoload is shared by every test file, so its catalog and run are put back.
# Left out on purpose: how a stop looks (the light, the sizes), checked by eye
# in captures; what the core decides (tests/core/test_stop_rules.gd).
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261217
const FRAME := 1.0 / 30.0
const ROAD_SECONDS := 8
const Stage := preload("res://game/stage/stage.gd")
const Portrait := preload("res://game/door/portrait.gd")
const StopScreen := preload("res://game/stop/stop.gd")
const KNOCKER := &"visitor.knocker"
const PERISCOPE := ContentFixture.PERISCOPE
const LANTERN := ContentFixture.LANTERN

var _clock := 0.0
var _window: SubViewport
var _main: Node
var _stage: Node3D
var _view: StopView
var _stop: Control
var _saved_content: ContentDB
var _saved_rules: RunRules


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
	_start(ContentFixture.region_with_stop())


# The device is a static shared by the test files (game/ui/input_prompts.gd).
func after_each() -> void:
	InputPrompts.device = InputPrompts.Device.KEYBOARD


func test_a_painting_stands_only_at_a_point_with_a_stop() -> void:
	assert_eq(_paintings().size(), 0, "a painting at the refuge")
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	assert_eq(_paintings().size(), 0, "a painting at the gate")
	_ride_out()
	Ride.take(Game, ContentFixture.GATE_NEAR)
	_ride_out()
	assert_eq(_paintings().size(), 1)
	assert_almost_eq(_paintings()[0].position.z, 0.0, 0.001, "it does not stand in its place")
	assert_eq(_presence(_layer()), 1.0)


# Card #156: the stop comes nearer on the road, with what lies in plain sight on
# it, and nothing can be done there before the arrival.
func test_the_stop_ahead_is_seen_and_not_used_from_the_road() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_ride_out()
	Game.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	assert_eq(_paintings().size(), 1)
	assert_not_null(_find_panel(ContentFixture.FIND_PLAIN), "the find comes out of nowhere at the halt")
	assert_false(_view.halted())
	for post: StringName in [RunState.POST_WINDOW, RunState.POST_PERISCOPE, RunState.POST_HATCH]:
		assert_false((_main.get_node("Posts") as CabinPosts).usable(post), "%s has a use on the road" % post)


# Card #108: the painted earth ended in a straight cut on the bare ground, at the
# painting's end and its foot. Those edges thin out into the ground; the finds
# painted on it do not.
func test_the_painting_s_edges_thin_out_and_its_finds_do_not() -> void:
	_go_to_stop()
	Game.submit(SearchStop.new(LANTERN))
	var edges: Variant = (_layer().material_override as ShaderMaterial).get_shader_parameter(&"edge_fade")
	assert_eq(edges, StopView.EDGE_FADE)
	assert_gt(minf(StopView.EDGE_FADE.x, StopView.EDGE_FADE.y), 0.0)
	var panel := _find_panel(ContentFixture.FIND_DARK)
	assert_not_null(panel, "no find to look at")
	if panel != null:
		var find_edges: Variant = (panel.material_override as ShaderMaterial).get_shader_parameter(&"edge_fade")
		assert_true(find_edges == null or find_edges == Vector2.ZERO, "the find thins out with the painting")


# Card #119: the ground takes the stop's earth while its painting stands there,
# and the bank past its end comes and goes with it. What they look like is in
# tests/render/render_test_stage_ground.gd.
func test_the_ground_takes_the_stop_s_earth_only_while_the_painting_stands_there() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_ride_out()
	assert_eq(_earth_there(), 0.0, "the gate has the earth of a stop")
	_set_off(ContentFixture.GATE_NEAR)
	_step(FRAME)
	assert_eq(_earth_there(), 0.0, "the earth came before the painting")
	assert_eq(_bank().get_shader_parameter(&"presence"), 0.0)
	_ride_out()
	assert_eq(_earth_there(), 1.0)
	assert_eq(_bank().get_shader_parameter(&"presence"), 1.0)
	_set_off(ContentFixture.GATE_NEAR)
	_ride_out()
	assert_eq(_earth_there(), 0.0, "the earth of the stop left behind stayed")


# The painting's shader multiplies its image by its light in linear light: the
# ground beside it is as light as it is, in the night and in the flash.
func test_the_ground_beside_the_painting_has_its_light() -> void:
	_go_to_stop()
	var stop := Game.content.stop(ContentFixture.STOP)
	var night := StopView.NIGHT.srgb_to_linear()
	var want := stop.ground_color.srgb_to_linear() * night
	var tone: Vector3 = _ground(&"stop_tones")[0]
	assert_almost_eq(tone.x, want.r, 0.001)
	assert_almost_eq(tone.z, want.b, 0.001)
	assert_eq(_bank().get_shader_parameter(&"stop_tones")[0], tone, "the bank and the ground differ")


# REGRESSÃO — review of #119: the bank kept the night's tone in the flash, and
# the dark cut came back for as long as it lasted.
func test_the_bank_flashes_with_the_ground() -> void:
	_go_to_stop()
	var night: Color = _bank().get_shader_parameter(&"tint")
	assert_eq(night, _ground(&"tint"))
	_view._since_strike = 0.0
	_step(FRAME)
	assert_gt(_view.flash, 0.0, "no flash to look at")
	assert_gt((_ground(&"tint") as Color).r, night.r)
	assert_eq(_bank().get_shader_parameter(&"tint"), _ground(&"tint"))


# REGRESSÃO — review of #119: with two paintings near their place, the ground
# took the tone of the nearest alone, and jumped from one to the other.
func test_two_paintings_on_the_way_both_tone_the_ground() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_ride_out()
	Ride.take(Game, ContentFixture.GATE_NEAR)
	_ride_out()
	var both := 0
	var left := _view._here
	_view._here = StopView.Painting.new(left.stop, left.fog())
	_view.add_child(_view._here.root)
	left.leave(_stage)
	left._left_at = -2.5
	_view._leaving.append(left)
	_step(FRAME)
	for presence: float in _ground(&"stop_presences"):
		both += int(presence > 0.5)
	assert_eq(both, 2)


func test_the_bank_goes_from_the_painting_s_faded_side_down_to_the_ground() -> void:
	_go_to_stop()
	var layer := Game.content.stop(ContentFixture.STOP).layers[0]
	var width := StopView.Painting.size_of(layer).x
	var box := (_paintings()[0].get_node("Bank") as MeshInstance3D).mesh.get_aabb()
	assert_lte(box.position.x, width * (0.5 - StopView.EDGE_FADE.x) + 0.001, "it leaves a gap behind the faded side")
	assert_gte(box.end.x, width * 0.5 + StopView.BANK_LENGTH - 0.001)
	assert_almost_eq(box.position.y, Stage.GROUND_HEIGHT + layer.rise, 0.001)
	assert_almost_eq(box.size.y, 1.0, StopView.BANK_ROUGH + 0.001)


# It would cross the cabin on its way in, so it is not there until it is close.
func test_the_painting_rides_in_with_the_stage() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_ride_out()
	_set_off(ContentFixture.GATE_NEAR)
	_step(FRAME)
	assert_gt(_paintings()[0].position.z, StopView.GONE_AT)
	assert_eq(_presence(_layer()), 0.0)
	assert_false(_view.halted())
	var last := _paintings()[0].position.z
	for frame: int in ROAD_SECONDS * 30:
		_step(FRAME)
		assert_true(_paintings()[0].position.z <= last, "it rode backwards")
		last = _paintings()[0].position.z
	assert_true(_view.halted())


func test_the_painting_goes_away_behind_the_carriage() -> void:
	_go_to_stop()
	_set_off(ContentFixture.GATE_NEAR)
	for frame: int in 45:
		_step(FRAME)
	assert_lt(_paintings()[0].position.z, 0.0)
	_ride_out()
	assert_eq(_paintings().size(), 0, "it never goes away")


# The halt and the road taken right after it: the painting goes on from where it
# was. No other road can be taken on the way in (card #156).
func test_the_painting_does_not_jump_at_the_halt_nor_setting_off_again() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_ride_out()
	_set_off(ContentFixture.GATE_NEAR)
	for frame: int in ROAD_SECONDS * 30 - 6:
		_step(FRAME)
	var before := _paintings()[0].position.z
	Ride.arrive(Game)
	_step(FRAME)
	assert_almost_eq(_paintings()[0].position.z, before, Stage.TOP_SPEED * FRAME * 1.1)
	before = _paintings()[0].position.z
	_set_off(ContentFixture.GATE_NEAR)
	_step(FRAME)
	assert_almost_eq(_paintings()[0].position.z, before, Stage.TOP_SPEED * FRAME * 1.1)


func test_going_back_to_the_refuge_takes_the_painting_away() -> void:
	_go_to_stop()
	Ride.take(Game, ContentFixture.GATE_NEAR)
	Game.submit(ReturnToRefuge.new())
	assert_eq(_paintings().size(), 0)


# The near layer would stand in front of the painting. The left side, which no
# painting reaches, keeps it.
func test_the_near_layer_makes_room_on_the_right_only() -> void:
	_go_to_stop()
	assert_eq(_row_presence("Layer0Right"), 0.0)
	assert_eq(_row_presence("Layer0Left"), 1.0)
	assert_eq(_row_presence("Layer1Right"), 1.0, "a layer behind the painting went away")
	_set_off(ContentFixture.GATE_NEAR)
	_ride_out()
	assert_eq(_row_presence("Layer0Right"), 1.0, "it never came back")


func test_a_find_hangs_where_the_content_put_it() -> void:
	_go_to_stop()
	var entry := (Game.content.stop(ContentFixture.STOP)).finds[0]
	var layer := _layer()
	var size := (layer.mesh as QuadMesh).size
	var at := _find_panel(ContentFixture.FIND_PLAIN).position - layer.position
	assert_almost_eq(at.x, (entry.at.x / 630.0 - 0.5) * size.x, 0.001)
	assert_almost_eq(at.y, (0.5 - entry.at.y / 270.0) * size.y, 0.001)
	assert_gt(at.z, 0.0, "the find hangs behind the painting")


func test_each_find_shows_only_under_its_search() -> void:
	_go_to_stop()
	assert_eq(_visible_finds(), [ContentFixture.FIND_PLAIN])
	_enter(RunState.POST_WINDOW)
	_lightning()
	_step(FRAME)
	assert_eq(_visible_finds(), [ContentFixture.FIND_FLASH, ContentFixture.FIND_PLAIN])
	_step(Portrait.FLASH_STEPS[-1].x)
	assert_eq(_visible_finds(), [ContentFixture.FIND_PLAIN], "it stayed after the flash")
	Game.submit(SearchStop.new(LANTERN))
	_step(FRAME)
	assert_eq(_visible_finds(), [ContentFixture.FIND_DARK, ContentFixture.FIND_PLAIN, ContentFixture.FIND_TOLD])


func test_every_lightning_flashes() -> void:
	_go_to_stop()
	_enter(RunState.POST_WINDOW)
	for time: int in 2:
		_lightning()
		_step(FRAME)
		assert_gt(_view.flash, 0.0, "no flash the time %d" % time)
		_step(1.0)
		assert_eq(_view.flash, 0.0)


# REGRESSÃO — review of #90: every lightning flashed the stage, so walking past
# the window the player saw the painting lit without the find the core counts
# only from the window or the periscope.
func test_walking_a_lightning_does_not_light_the_stop() -> void:
	_go_to_stop()
	_lightning()
	_step(FRAME)
	assert_eq(_view.flash, 0.0)
	assert_eq(_visible_finds(), [ContentFixture.FIND_PLAIN])


func test_a_find_only_the_periscope_makes_out_shows_only_through_it() -> void:
	var defs := ContentFixture.region_with_stop()
	(ContentFixture.find(defs, ContentFixture.STOP) as StopDef).finds[0].in_plain_sight = false
	_start(defs)
	_go_to_stop()
	assert_eq(_visible_finds(), [])
	_enter(RunState.POST_PERISCOPE)
	_step(FRAME)
	assert_eq(_visible_finds(), [ContentFixture.FIND_PLAIN])
	_posts().leave()
	_step(FRAME)
	assert_eq(_visible_finds(), [])


# Card #57: the periscope sees by the lantern's light, so with the lantern out
# the eyepiece shows nothing, but for the lightning's flash.
func test_without_oil_the_periscope_is_blind_but_for_the_flash() -> void:
	var defs := ContentFixture.region_with_stop()
	(ContentFixture.find(defs, PERISCOPE) as InvestigationDef).needs_light = true
	var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
	balance.lantern_oil = balance.oil_per_length
	_start(defs)
	_go_to_stop()
	_enter(RunState.POST_PERISCOPE)
	_step(FRAME)
	assert_true((_stop as StopScreen).periscope_blind())
	_lightning()
	_step(FRAME)
	assert_false((_stop as StopScreen).periscope_blind(), "the flash shows nothing through it")
	_step(1.0)
	assert_true((_stop as StopScreen).periscope_blind())


# REGRESSÃO — review of #57: the eyepiece asks the core whether the periscope sees, so a
# periscope the content lets see in the dark shows what the hook is offered.
func test_a_periscope_that_needs_no_light_sees_with_the_lantern_out() -> void:
	var defs := ContentFixture.region_with_stop()
	var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
	balance.lantern_oil = balance.oil_per_length
	_start(defs)
	_go_to_stop()
	assert_false(Game.rules.lantern_burns())
	_enter(RunState.POST_PERISCOPE)
	_step(FRAME)
	assert_false((_stop as StopScreen).periscope_blind())


func test_with_oil_the_periscope_sees() -> void:
	_go_to_stop()
	_enter(RunState.POST_PERISCOPE)
	_step(FRAME)
	assert_false((_stop as StopScreen).periscope_blind())


# Card #88: the periscope is a post. Stopping there searches and raises it,
# getting up lowers it, and looking again is the same search.
func test_the_periscope_post_raises_and_lowers_it() -> void:
	_go_to_stop()
	_enter(RunState.POST_PERISCOPE)
	assert_true(_periscope().current)
	assert_true((_stop.get_node("%Eyepiece") as Control).visible)
	# Card #103: the eyepiece says how to get up, and the place's name shows.
	assert_true(_stop.get_node("%Eyepiece/Leave").is_visible_in_tree(), "the periscope does not say how to get up")
	assert_true(_stop.get_node("%Eyepiece/Look").is_visible_in_tree(), "the periscope does not say how to look")
	assert_true(_plaque().visible, "the periscope does not name the place")
	assert_false((_stop.get_node("%Leave") as Control).is_visible_in_tree(), "two hints of how to get up")
	_posts().leave()
	assert_true(_seat().current)
	assert_false((_stop.get_node("%Eyepiece") as Control).visible)
	_enter(RunState.POST_PERISCOPE)
	assert_eq(Game.rules.state.facts.count(FactTypes.STOP_SEARCHED), 1, "looking again is the same search")


# Was: the periscope button lowered it again; the periscope has no button since
# card #88, and a walk to its post is the only way up.
func test_the_periscope_has_no_button_at_the_window() -> void:
	_go_to_stop()
	_enter(RunState.POST_WINDOW)
	assert_null(_button(PERISCOPE))
	assert_not_null(_button(LANTERN))
	assert_eq(_stop.find_children("*", "InvestigationButton", true, false).size(), 1, "a plaque calls the lightning")


func test_only_the_camera_in_use_turns() -> void:
	_go_to_stop()
	_enter(RunState.POST_PERISCOPE)
	var walker := _walker()
	var facing := walker.angles
	Input.action_press(&"look_left")
	walker._process(0.5)
	_periscope()._process(0.5)
	Input.action_release(&"look_left")
	assert_eq(walker.angles, facing, "the player turned at the periscope")
	assert_gt(_periscope().angles.y, 0.0)


# Card #109: the mouse reaches the stop's lens through the engine, past the
# screen of the stop, and only while it is up.
func test_the_mouse_turns_the_stop_s_periscope() -> void:
	_go_to_stop()
	# The engine tells a real window that the mouse is over it; without that the
	# world inside this one gets no motion.
	_window.notify_mouse_entered()
	_push_mouse(Vector2(-40.0, 0.0))
	assert_eq(_periscope().angles, Vector2.ZERO, "it turned while it was down")
	_enter(RunState.POST_PERISCOPE)
	_push_mouse(Vector2(-40.0, 0.0))
	assert_gt(_periscope().angles.y, 0.0, "the mouse does not turn it")


func _push_mouse(by: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(_window.size) * 0.5
	motion.global_position = motion.position
	motion.relative = by
	motion.screen_relative = by
	_window.push_input(motion, true)


# Was: Esc lowered the periscope. Since card #88 leave_post gets the player up
# from any post, and Esc stays the pause's.
func test_leave_post_lowers_the_periscope() -> void:
	_go_to_stop()
	_enter(RunState.POST_PERISCOPE)
	var leave := InputEventAction.new()
	leave.action = &"leave_post"
	leave.pressed = true
	_posts()._unhandled_input(leave)
	assert_false(_view.periscope_up)
	assert_eq(Game.rules.state.post, RunState.WALKING)


# Sent as a real click on the middle of the window: the right click is leave_post.
func test_a_right_click_gets_up_from_the_periscope() -> void:
	_go_to_stop()
	_enter(RunState.POST_PERISCOPE)
	await _right_click()
	assert_false(_view.periscope_up)
	assert_eq(Game.rules.state.post, RunState.WALKING)


# The map lowers the periscope, so nothing turns under it (#54), but it is a key
# and not a post (docs/arquitetura.md, section 7): closing it finds the player
# at the periscope again, raised. REGRESSÃO — checklist of #88: the map stood
# the player up from it, against the comment and the document.
func test_leaving_a_knock_and_the_map_each_lower_the_periscope() -> void:
	_go_to_stop()
	_enter(RunState.POST_PERISCOPE)
	(_main.get_node("Interface/Map") as Control).show()
	assert_false(_view.periscope_up, "it stayed up under the map")
	assert_false(_plaque().is_visible_in_tree())
	_step(FRAME)
	assert_eq(Game.rules.state.post, RunState.POST_PERISCOPE, "the map stood the player up")
	(_main.get_node("Interface/Map") as Control).hide()
	_step(FRAME)
	assert_eq(Game.rules.state.post, RunState.POST_PERISCOPE, "the map stood the player up")
	assert_true(_view.periscope_up, "the periscope stayed down after the map")
	Ride.take(Game, ContentFixture.GATE_NEAR)
	assert_false(_view.periscope_up, "it rode away up")
	_step(FRAME)
	assert_eq(Game.rules.state.post, RunState.WALKING, "the player stayed at a periscope with nothing to see")
	_ride_out()
	Ride.take(Game, ContentFixture.GATE_NEAR)
	_ride_out()
	_enter(RunState.POST_PERISCOPE)
	_knock()
	assert_false(_view.periscope_up, "it stayed up over the knocking")


# Card #88: the searches show at the window, and walking nothing shows.
func test_the_plaque_shows_at_the_window_while_the_carriage_stands_at_a_stop() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_ride_out()
	assert_false(_posts().usable(RunState.POST_WINDOW), "searches at the gate")
	_set_off(ContentFixture.GATE_NEAR)
	_step(FRAME)
	assert_false(_posts().usable(RunState.POST_WINDOW), "searches on the road")
	_ride_out()
	assert_false(_plaque().visible, "the plaque shows to a player walking")
	_enter(RunState.POST_WINDOW)
	_step(FRAME)
	assert_true(_plaque().visible)
	assert_eq((_stop.get_node("%Place") as Label).text, Game.content.map_node(ContentFixture.NEAR).name_key)
	assert_false((_stop.get_node("%Pull") as Control).visible, "the hook is the hatch's")
	assert_eq((_stop.get_node("%Leave") as KeyPrompt).verb_key, "ui.prompt.stand_up", "the window does not say how to get up")


# From a stop straight to another, where the search is open again at once.
func test_riding_from_a_stop_to_another_lowers_the_periscope() -> void:
	var defs := ContentFixture.region_with_stop()
	var other := StopDef.new()
	other.id = &"stop.test.far"
	other.layers = [ContentFixture.stage().layers[0]]
	(ContentFixture.find(defs, ContentFixture.FAR) as MapNodeDef).stop = other
	defs.append(other)
	_start(defs)
	_go_to_stop()
	_enter(RunState.POST_PERISCOPE)
	_set_off(ContentFixture.NEAR_FAR)
	assert_eq(Game.rules.stop_in_view(), other.id)
	assert_false(_view.periscope_up)
	_step(FRAME)
	assert_eq(_paintings().size(), 2, "one goes away while the other comes")
	_ride_out()
	assert_eq(_paintings().size(), 1)
	assert_eq(Game.rules.current_stop(), other.id)


# A knock interrupts the stop (section 7): the player is stood up from the
# window and walks to the door; the window is there again once it is answered.
func test_a_knock_gets_the_player_up_from_the_window() -> void:
	var door := _main.get_node("Interface/Door") as Control
	var door_plaque := door.get_node("Plaque") as Control
	_go_to_stop()
	_enter(RunState.POST_WINDOW)
	_step(FRAME)
	assert_true(_plaque().visible)
	_knock()
	_step(FRAME)
	assert_false(_plaque().visible)
	assert_eq(Game.rules.state.post, RunState.WALKING)
	_enter(RunState.POST_DOOR)
	assert_true(door_plaque.visible)
	Game.submit(HoldDoor.new(KNOCKER))
	# The door holds whoever it answered for a while (card #94).
	door._process(Portrait.departure_seconds(Game.rules, KNOCKER))
	_step(FRAME)
	assert_false(door_plaque.visible)
	assert_eq(Game.rules.state.post, RunState.WALKING)
	assert_true(_posts().usable(RunState.POST_WINDOW))


func test_the_controller_takes_the_focused_search() -> void:
	_go_to_stop()
	_take_lantern()
	_enter(RunState.POST_WINDOW)
	await wait_process_frames(2)
	_button(LANTERN).grab_focus()
	var press := InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_A
	press.pressed = true
	_window.push_input(press)
	assert_eq(Game.rules.state.facts.count(FactTypes.STOP_SEARCHED, {"action": LANTERN}), 1)


func test_the_lantern_is_offered_once_a_visit() -> void:
	_go_to_stop()
	_take_lantern()
	_enter(RunState.POST_WINDOW)
	assert_true(_button(LANTERN).get_parent().is_visible_in_tree())
	_button(LANTERN).pressed.emit()
	_step(FRAME)
	assert_true(_button(LANTERN).disabled)
	# Card #103, rule 2 of docs/hud.md: a search taken this visit serves no
	# more, and leaves the screen with its key.
	assert_false(_button(LANTERN).get_parent().is_visible_in_tree(), "a search taken still shows")
	_step(1.0)
	assert_true(_button(LANTERN).disabled)


# Card #103, rule 2 of docs/hud.md: a search taken this visit serves no more and
# leaves the window with its key. Not the lantern's: its search hangs it at the
# window, out of the hand, which already hides it.
func test_a_search_taken_this_visit_leaves_the_window() -> void:
	var defs := ContentFixture.region_with_stop()
	var listen := ContentFixture.investigation(&"investigation.listen")
	listen.searches_stop = true
	defs.append(listen)
	_start(defs)
	_go_to_stop()
	_enter(RunState.POST_WINDOW)
	_step(FRAME)
	var row := _button(&"investigation.listen").get_parent() as Control
	assert_true(row.is_visible_in_tree(), "the search is not offered at the window")
	await wait_process_frames(2)
	_click_at(_button(&"investigation.listen").get_global_rect().get_center())
	_step(FRAME)
	assert_eq(Game.rules.state.facts.count(FactTypes.STOP_SEARCHED, {"action": &"investigation.listen"}), 1)
	assert_false(row.is_visible_in_tree(), "a search taken still shows")


# Card #88: the lantern is raised at the window only from the hand, and its
# search hangs it there.
func test_the_lantern_is_raised_at_the_window_only_from_the_hand() -> void:
	_go_to_stop()
	_enter(RunState.POST_WINDOW)
	_step(FRAME)
	assert_true(_button(LANTERN).disabled, "raised from its hook across the cabin")
	_posts().leave()
	_take_lantern()
	_enter(RunState.POST_WINDOW)
	_step(FRAME)
	assert_false(_button(LANTERN).disabled)
	_button(LANTERN).pressed.emit()
	assert_false(_posts().lantern_in_hand(), "the lantern hangs at the window and is in hand too")


# REGRESSÃO — review of #55, block 2: a knock took the lantern off the window and
# its finds out of the painting. Only raising it at the visitor does.
func test_a_knock_leaves_the_lantern_at_the_window_until_it_is_raised_at_the_door() -> void:
	_go_to_stop()
	var carriage := _main.get_node("WorldView/World/Carriage")
	var lantern := carriage.get_node("%Lantern") as Node3D
	Game.submit(SearchStop.new(LANTERN))
	_knock()
	carriage._process(5.0)
	_step(FRAME)
	assert_almost_eq(lantern.global_position, (carriage.get_node("%LanternWindow") as Node3D).global_position, Vector3.ONE * 0.01)
	assert_has(_visible_finds(), ContentFixture.FIND_DARK)
	Game.submit(Investigate.new(KNOCKER, LANTERN))
	carriage._process(5.0)
	_step(FRAME)
	assert_almost_eq(lantern.global_position, (carriage.get_node("%LanternAtDoor") as Node3D).global_position, Vector3.ONE * 0.01)
	assert_does_not_have(_visible_finds(), ContentFixture.FIND_DARK, "the lantern lights two places")


func test_the_lantern_goes_to_the_window_and_back_to_its_hook() -> void:
	_go_to_stop()
	var carriage := _main.get_node("WorldView/World/Carriage")
	var lantern := carriage.get_node("%Lantern") as Node3D
	Game.submit(SearchStop.new(LANTERN))
	carriage._process(5.0)
	assert_almost_eq(lantern.global_position, (carriage.get_node("%LanternWindow") as Node3D).global_position, Vector3.ONE * 0.01)
	Ride.take(Game, ContentFixture.GATE_NEAR)
	carriage._process(5.0)
	assert_almost_eq(lantern.global_position, (carriage.get_node("%LanternRest") as Node3D).global_position, Vector3.ONE * 0.01)


# A button shortcut never takes a mouse button, so the button listens for those
# itself (review of #45). No action of the catalog has one since card #88, but
# content may bind one, so the button keeps it: checked with leave_post's click.
func test_a_click_on_a_button_that_is_off_is_left_alone() -> void:
	var action := ContentFixture.investigation(&"investigation.clicked")
	action.input_action = &"leave_post"
	var button := InvestigationButton.make(action)
	add_child_autofree(button)
	watch_signals(button)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	button.disabled = true
	button._unhandled_input(click)
	assert_signal_not_emitted(button, "pressed")
	button.disabled = false
	button._unhandled_input(click)
	assert_signal_emitted(button, "pressed")


# The searches' keys and leave_post rest under the map with the plaque.
func test_under_the_map_no_search_answers() -> void:
	var defs := ContentFixture.region_with_stop()
	(ContentFixture.find(defs, LANTERN) as InvestigationDef).input_action = &"lantern"
	_start(defs)
	_go_to_stop()
	_take_lantern()
	_enter(RunState.POST_WINDOW)
	await wait_process_frames(2)
	var map := _main.get_node("Interface/Map") as Control
	map.show()
	_press_key(KEY_Q)
	assert_eq(Game.rules.state.facts.count(FactTypes.STOP_SEARCHED), 0)
	# It hangs the map back (card #170), and that is all it does.
	await _right_click()
	assert_false(map.visible)
	assert_eq(Game.rules.state.post, RunState.POST_WINDOW, "the right click got up under the map")
	await wait_process_frames(2)
	_press_key(KEY_Q)
	assert_eq(Game.rules.state.facts.count(FactTypes.STOP_SEARCHED), 1, "the key never reached the window")


func test_the_periscope_turns_within_its_painting_and_slowly() -> void:
	_go_to_stop()
	assert_eq(_periscope().turn_speed, StopView.PERISCOPE_TURN_SPEED)
	assert_lt(_periscope().limits.size.y, SeatedCamera.SEAT_LIMITS.size.y)


func test_the_painting_is_whole_close_to_its_place_and_gone_far_from_it() -> void:
	for side: float in [-1.0, 1.0]:
		assert_eq(StopView.presence_at(side * StopView.WHOLE_WITHIN), 1.0)
		assert_lt(StopView.presence_at(side * (StopView.WHOLE_WITHIN + 0.5)), 1.0)
		assert_gt(StopView.presence_at(side * (StopView.GONE_AT - 0.5)), 0.0)
		assert_eq(StopView.presence_at(side * StopView.GONE_AT), 0.0)


func test_the_lens_reaches_every_edge_of_the_painting() -> void:
	var lens := deg_to_rad(9.0)
	var limits := StopView.lens_limits(Vector2(16.0, 7.0), 8.0, 4.0, lens)
	assert_almost_eq(limits.position.x - lens, -atan(4.0 / 8.0), 0.0001)
	assert_almost_eq(limits.end.x + lens, atan(3.0 / 8.0), 0.0001)
	assert_almost_eq(limits.end.y + lens, atan(1.0), 0.0001)
	assert_almost_eq(limits.position.y, -limits.end.y, 0.0001)


# A painting smaller than the lens is held in the middle of it.
func test_a_small_painting_holds_the_lens_still() -> void:
	var lens := deg_to_rad(20.0)
	var limits := StopView.lens_limits(Vector2(1.0, 1.0), 8.0, 1.5, lens)
	assert_almost_eq(limits.size, Vector2.ZERO, Vector2.ONE * 0.0001)
	assert_almost_eq(limits.position.x, (atan(-0.5 / 8.0) - atan(1.5 / 8.0)) * 0.5, 0.0001)


func test_the_distance_of_a_ride_is_the_sum_of_its_speed() -> void:
	var sum := 0.0
	for step: int in 800:
		sum += Stage.ride_speed((step + 0.5) * 0.01, 8.0) * 0.01
		if step % 100 == 99:
			assert_almost_eq(Stage.ridden((step + 1) * 0.01, 8.0), sum, 0.001)


func _start(defs: Array[Resource]) -> void:
	if is_instance_valid(_window):
		_window.free()
	defs.append(ContentFixture.visitor(KNOCKER))
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	Game.submit(HoldDoor.new(KNOCKER))
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	# A window of its own: GUT's panel covers the real one and takes the clicks.
	_window = SubViewport.new()
	_window.size = WorldView.WORLD_SIZE
	_window.add_child(_main)
	add_child_autofree(_window)
	_stage = _main.get_node("WorldView/World/Carriage/Stage")
	_view = _main.get_node("WorldView/World/Carriage/StopView")
	_stop = _main.get_node("Interface/Stop")
	_posts().drives_mouse = false


# Time runs to the next lightning of the day's weather (card #90).
func _lightning() -> void:
	Game.submit(PassTime.new(Game.rules.state.next_lightning - Game.rules.state.time_of_day))


# Card #98: with the cloth down the window shows nothing of the stop, so its
# post has no use, until the cloth goes back up.
func test_the_cloth_down_closes_the_window_s_post_at_a_stop() -> void:
	_go_to_stop()
	assert_true(_posts().usable(RunState.POST_WINDOW))
	Game.submit(CoverWindow.new())
	assert_false(_posts().usable(RunState.POST_WINDOW), "searches through the cloth")
	Game.submit(UncoverWindow.new())
	assert_true(_posts().usable(RunState.POST_WINDOW))


func _go_to_stop() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_ride_out()
	Ride.take(Game, ContentFixture.GATE_NEAR)
	_ride_out()


# Someone comes to the door now. The core has every visitor of the catalog
# knock from the start, until the pressure clock brings them, so this one was
# held when the run began (_start) and comes back.
func _knock() -> void:
	Game.rules.state.visitors[KNOCKER].place = VisitorInstance.OUTSIDE
	Game.state_changed.emit()


func _ride_out() -> void:
	for frame: int in roundi((Stage.SET_OUT_SECONDS + 1.0) / FRAME):
		_step(FRAME)


# A road long enough to be looked at, ridden by _step.
func _set_off(road_id: StringName) -> void:
	Game.content.road(road_id).seconds = ROAD_SECONDS
	assert_true(Game.submit(TravelRoad.new(road_id)))
	_clock = 0.0


# The core's time goes with the frames only on a road, as game/clock.gd does.
func _step(delta: float) -> void:
	if Game.rules.on_road():
		_clock += delta * PassTime.STEPS_PER_SECOND
		var steps := int(_clock + 0.001)
		if steps > 0:
			_clock -= steps
			Game.submit(PassTime.new(steps))
	_stage._process(delta)
	_view._process(delta)
	_stop._process(delta)
	_posts()._process(delta)


func _enter(post: StringName) -> void:
	assert_true(_posts().enter(post), "could not stop at the %s" % post)


func _take_lantern() -> void:
	assert_true(_posts().use(_main.get_node("WorldView/World/Carriage").get_node("%LanternPick") as Area3D), "the lantern was not taken")


func _click_at(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		_window.push_input(click, true)


# A key, not an InputEventAction: pushed into a SubViewport, an action event
# never reaches a button's shortcut.
func _press_key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = pressed
		_window.push_input(event, true)


# The plaques take their place on the next frame; before it they cover the middle.
func _right_click() -> void:
	await wait_process_frames(2)
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		click.pressed = pressed
		click.position = Vector2(_window.size) * 0.5
		click.global_position = click.position
		_window.push_input(click, true)


func _paintings() -> Array[Node3D]:
	var found: Array[Node3D] = []
	for child: Node in _view.get_children():
		if child.name.begins_with("Painting") and not child.is_queued_for_deletion():
			found.append(child as Node3D)
	return found


func _layer() -> MeshInstance3D:
	return _paintings()[0].get_node("Layer0") as MeshInstance3D


func _ground(parameter: StringName) -> Variant:
	return ((_stage.get_node("Ground") as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter(parameter)


# How much of the stops' earth the ground has.
func _earth_there() -> float:
	var most := 0.0
	for presence: float in _ground(&"stop_presences"):
		most = maxf(most, presence)
	return most


func _bank() -> ShaderMaterial:
	return (_paintings()[0].get_node("Bank") as MeshInstance3D).material_override as ShaderMaterial


func _find_panel(id: StringName) -> MeshInstance3D:
	return _paintings()[0].get_node_or_null(String(id).replace(".", "_")) as MeshInstance3D


func _visible_finds() -> Array:
	var shown := []
	for entry: StopFindDef in Game.content.stop(ContentFixture.STOP).finds:
		var panel := _find_panel(entry.find.id)
		if panel != null and panel.visible:
			shown.append(entry.find.id)
	shown.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return shown


func _presence(panel: MeshInstance3D) -> float:
	return (panel.material_override as ShaderMaterial).get_shader_parameter(&"presence")


# The default of the shader, 1, until someone sets it.
func _row_presence(row: String) -> float:
	var material := (_stage.get_node(row).get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	var value: Variant = material.get_shader_parameter(&"presence")
	return 1.0 if value == null else value as float


func _plaque() -> Control:
	return _stop.get_node("%Plaque") as Control


func _button(action_id: StringName) -> Button:
	for button: Node in _stop.find_children("*", "Button", true, false):
		if button is InvestigationButton and (button as InvestigationButton).action_id == action_id:
			return button as Button
	return null


func _seat() -> Camera3D:
	return _walker().eyes


func _walker() -> CabinWalker:
	return _main.get_node("WorldView/World/Carriage/Walker") as CabinWalker


func _posts() -> CabinPosts:
	return _main.get_node("Posts") as CabinPosts


func _periscope() -> SeatedCamera:
	return _view.get_node("Mount/Periscope") as SeatedCamera


