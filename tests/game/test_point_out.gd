# The player points out who goes with the Apresentador (card #160), through the
# whole main scene and the real input: what it puts away and gives back, the press
# that does not count, and which scene of the taken plays, once.
# The rule is in tests/core/test_taken_rules.gd and the scene's beats in
# test_taken_scene.gd. The Game autoload is shared by every test file, so its
# catalog and run are put back.
# Left out on purpose: how it looks (tools/captura/quem_ele_leva.gd).
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const Stage := preload("res://game/stage/stage.gd")
const SEED := 20261227
const FRAME := 1.0 / 30.0
const A := &"visitor.a"
const B := &"visitor.b"
const C := &"visitor.c"
const IN := VisitorInstance.INSIDE
const STEP := VisitorInstance.ON_STEP

var _main: Node
var _saved_content: ContentDB
var _saved_rules: RunRules


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


# GUT runs inside the tree: never left paused.
func after_each() -> void:
	get_tree().paused = false


func test_he_comes_and_the_screen_asks_who_goes() -> void:
	_ride({A: IN, B: STEP})
	assert_false(_screen().visible)
	_reach()
	assert_true(_screen().visible)
	assert_eq(_names(), ["visitor.a.name ui.who_goes.inside", "visitor.b.name ui.who_goes.on_step"])
	assert_true(_button(A).has_focus(), "a controller has nothing to press")
	assert_false(_door().visible)
	assert_eq(_posts().mouse_mode_wanted(), Input.MOUSE_MODE_VISIBLE)
	assert_false((_main.get_node("Interface/Crosshair") as Control).lit)


func test_the_press_points_only_after_a_quiet_moment() -> void:
	_ride({A: IN, B: IN})
	_reach()
	_press(&"interact")
	assert_true(Game.rules.ringmaster_waits(), "the key held since before gave them away")
	# Hammering, the player is still not choosing.
	for time: int in 5:
		_screen()._process(PointOutScreen.QUIET_SECONDS * 0.8)
		_press(&"interact")
	assert_true(Game.rules.ringmaster_waits())
	_be_quiet()
	_press(&"interact")
	assert_eq(_place(A), VisitorInstance.LOST)
	assert_eq(_place(B), IN)
	assert_false(_screen().visible)


func test_a_key_held_down_repeats_and_never_points() -> void:
	_ride({A: IN})
	_reach()
	_be_quiet()
	_press(&"interact", true)
	assert_true(Game.rules.ringmaster_waits())


func test_down_moves_to_the_next_one_and_the_mouse_points_too() -> void:
	_ride({A: IN, B: STEP})
	_reach()
	_be_quiet()
	# Laid out, or down leads nowhere.
	await wait_process_frames(2)
	_press(&"ui_down")
	assert_true(_button(B).has_focus())
	_press(&"interact")
	assert_eq(_place(B), VisitorInstance.LOST)
	assert_eq(_place(A), IN)
	# In a window of its own: GUT's lies over the game's in this one.
	var window := SubViewport.new()
	window.size = Vector2i(480, 270)
	add_child_autofree(window)
	_main.free()
	_ride({A: IN, B: IN}, window)
	_reach()
	_be_quiet()
	await wait_process_frames(2)
	window.notify_mouse_entered()
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = _button(B).get_global_rect().get_center()
		click.global_position = click.position
		window.push_input(click, true)
	assert_eq(_place(B), VisitorInstance.LOST)
	assert_eq(_place(A), IN)


func test_a_controller_moves_and_points() -> void:
	_ride({A: IN, B: STEP})
	_reach()
	_be_quiet()
	await wait_process_frames(2)
	for index: JoyButton in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A]:
		var button := InputEventJoypadButton.new()
		button.button_index = index
		button.pressed = true
		get_viewport().push_input(button, true)
	assert_eq(_place(B), VisitorInstance.LOST)
	assert_eq(_place(A), IN)


func test_it_says_what_is_asked_and_what_happens_with_nobody_pointed_at() -> void:
	_ride({A: IN})
	_reach()
	var lines := _screen().get_node("List/Lines")
	for line: Array in [["Title", "ui.point_out.title"], ["OrYou", "ui.point_out.or_you"]]:
		var label := lines.get_node(NodePath(line[0])) as Label
		assert_eq(label.text, line[1])
		assert_true(label.is_visible_in_tree())


func test_who_was_speaking_at_the_door_falls_silent() -> void:
	_ride({A: IN})
	Game.rules.state.visitors[B].knock_again()
	Game.state_changed.emit()
	assert_true(_posts().enter(RunState.POST_DOOR))
	var voice := _door().get(&"_voice") as VisitorVoice
	voice.say("palavras ".repeat(100), ContentFixture.voice(), 0.05)
	voice.advance(1.0)
	assert_true(voice.murmuring())
	_reach()
	voice.advance(1.0)
	assert_false(voice.murmuring(), "the line goes on over his silence")


func test_the_map_hint_is_not_beside_the_list() -> void:
	_ride({A: IN})
	var hint := _main.find_child("MapHint", true, false)
	hint.set(&"learned", false)
	hint._process(FRAME)
	assert_true(hint.visible, "nothing to compare with")
	_reach()
	hint._process(FRAME)
	assert_false(hint.visible)


func test_nothing_under_it_answers_a_key() -> void:
	_ride({A: IN})
	(_main.get_node("Interface/Map") as Control).show()
	_reach()
	var map := _main.get_node("Interface/Map") as Control
	assert_false(map.visible, "the map stays over the choice")
	assert_false(_carriage().get(&"hands_on_map"))
	_press(&"map_toggle")
	assert_false(map.visible)
	_press(&"crouch")
	assert_false(_walker().crouched)
	_be_quiet()
	_press(&"interact")
	assert_true(_scene().playing())
	_press(&"map_toggle")
	assert_false(map.visible, "the map opened over the scene")


func test_the_pause_still_opens_over_it() -> void:
	_ride({A: IN})
	_reach()
	_press(&"pause")
	assert_true((_main.get_node("Pause") as PauseScreen).visible)
	assert_true(get_tree().paused)
	assert_false(_screen().can_process(), "his time runs in the pause")
	_press(&"pause")
	assert_false(get_tree().paused)
	assert_true(_button(A).has_focus())


func test_the_first_one_is_taken_before_the_players_eyes_and_all_comes_back() -> void:
	_ride({A: IN, B: IN})
	_reach()
	_be_quiet()
	_press(&"interact")
	assert_true(_scene().playing())
	assert_eq(_riders().shown(), [A, B] as Array[StringName], "gone before the hand came")
	assert_true(_clock().held)
	assert_true(_carriage().get(&"held"))
	assert_false(_door().visible)
	assert_eq(_posts().mouse_mode_wanted(), Input.MOUSE_MODE_CAPTURED)
	var before := Game.rules.state.time_of_day
	_clock().advance(3.0)
	assert_eq(Game.rules.state.time_of_day, before, "the run went on without the player")
	_scene().advance(TakenScene.END + 0.1)
	assert_eq(_riders().shown(), [B] as Array[StringName])
	_assert_all_back()
	assert_string_contains(_caption().text, tr("visitor.a.name"))
	assert_true(_caption().visible)


func test_from_the_step_the_scene_stays_at_the_door() -> void:
	_ride({A: STEP, B: IN})
	_reach()
	_be_quiet()
	# Laid out, or down leads nowhere.
	await wait_process_frames(2)
	_press(&"ui_down")
	_press(&"interact")
	var scene := _scene()
	assert_true(scene.playing())
	var farthest := -INF
	while scene.playing():
		scene.advance(FRAME)
		if scene.playing() and scene.arm_shown() and scene._time > TakenScene.ARM_COMES:
			farthest = maxf(farthest, scene.hand_at().z)
	assert_between(farthest, TakenScene.THROUGH.z - 0.3, TakenScene.THROUGH.z + 0.1)
	assert_eq(_riders().shown(), [B] as Array[StringName])
	_assert_all_back()


func test_only_the_first_one_takes_the_eyes() -> void:
	_ride({A: IN, B: IN})
	_reach()
	_be_quiet()
	_press(&"interact")
	_scene().advance(TakenScene.END + 0.1)
	_reach()
	_be_quiet()
	_press(&"interact")
	assert_eq(_place(B), VisitorInstance.LOST)
	assert_false(_scene().playing())
	assert_true(_carriage().get(&"blackout"), "they vanished in the light")
	assert_eq(_riders().shown(), [])
	_scene().advance(TakenScene.DIM_SECONDS)
	_assert_all_back()


func test_one_with_no_body_goes_in_the_dark() -> void:
	_ride({C: IN})
	_reach()
	_be_quiet()
	_press(&"interact")
	assert_false(_scene().playing())
	assert_true(_carriage().get(&"blackout"))
	_scene().advance(TakenScene.DIM_SECONDS)
	_assert_all_back()


# REGRESSÃO — card #160: with somebody aboard, the bench seated them before the player
# was ready in the scene, and the loaded run broke the cabin.
# Closed in the middle of the choice, the game opens on it; closed after it, the
# scene is not seen again.
func test_a_run_loaded_opens_on_the_choice_and_never_on_the_scene() -> void:
	_ride({A: IN, B: IN})
	Game.rules.state.pursuit.come(1)
	Game.submit(PassTime.new(1))
	_load()
	_screen()._process(FRAME)
	assert_true(_screen().visible)
	_be_quiet()
	_press(&"interact")
	assert_true(_scene().playing())
	_load()
	_screen()._process(FRAME)
	assert_false(_scene().playing())
	assert_false(_screen().visible)
	assert_eq(_riders().shown(), [B] as Array[StringName])
	assert_true(_door().visible)


func test_who_holds_the_door_stops_and_answers_nothing() -> void:
	_ride({A: IN})
	(Game.content.visitor(B)).held_reaction = VisitorDef.HELD_FORCES
	Game.rules.state.visitors[B].knock_again()
	Game.state_changed.emit()
	assert_true(_posts().enter(RunState.POST_DOOR))
	(_door().get_node("%HoldButton") as Button).pressed.emit()
	var contest := _door().get_node("HoldContest")
	assert_true(contest.running())
	_reach()
	assert_false(contest.running())
	assert_eq(Game.rules.state.post, RunState.WALKING)
	assert_eq(Game.rules.visitor_at_door(), B, "the contest was settled while he waits")
	assert_false((_carriage().get_node("Portrait") as Node3D).visible, "their face shows for free")
	_be_quiet()
	_press(&"interact")
	_scene().advance(TakenScene.END + 0.1)
	_assert_all_back()
	assert_true((_carriage().get_node("Portrait") as Node3D).visible)
	assert_true(_posts().enter(RunState.POST_DOOR))
	assert_true((_door().get_node("Plaque") as Control).visible)


func test_a_held_rope_is_there_afterwards_as_it_was() -> void:
	var view := _hold_a_rope()
	_reach()
	assert_eq(Game.rules.state.post, RunState.WALKING)
	assert_true(view.hook().covered)
	assert_eq(get_viewport().get_camera_3d() == view.hook().get_node("Lens"), false)
	_be_quiet()
	_press(&"interact")
	_scene().advance(TakenScene.END + 0.1)
	assert_eq(Game.rules.held_by(), RunRules.SNAG)
	_posts()._process(FRAME)
	assert_eq(Game.rules.state.post, RunState.POST_HATCH)
	assert_eq(view.hook().phase, HookView.Phase.HELD)


# REGRESSÃO — review of #160: the rope's struggle ended in the frame he came in, the
# core refused it and the screen dropped the find.
func test_a_struggle_that_ends_as_he_comes_is_not_lost() -> void:
	var hook := _hold_a_rope().hook()
	Game.rules.state.pursuit.come(1)
	Game.submit(PassTime.new(1))
	# The tug begins with the first pull and lasts four seconds.
	hook._play.step(RopePlay.LONGEST_STEP, true)
	for tenth: int in 60:
		hook._process(RopePlay.LONGEST_STEP)
	assert_eq(hook.phase, HookView.Phase.HELD)
	assert_eq(Game.rules.held_by(), RunRules.SNAG)


# REGRESSÃO — review of #160: a frame of 15 s took him to the carriage and ran his
# patience out at once, and the run ended with the list never seen.
func test_a_long_frame_never_chooses_for_the_player() -> void:
	_ride({A: IN})
	Game.rules.state.pursuit.come(50)
	_clock().advance(15.0)
	assert_true(Game.rules.ringmaster_waits())
	assert_eq(Game.rules.ringmaster_patience(), 1.0)
	_clock().advance(15.0)
	assert_gt(Game.rules.ringmaster_patience(), 0.9)
	for frame: int in 300:
		_clock().advance(FRAME)
	assert_true(Game.rules.run_ended(), "he waits for ever")


# REGRESSÃO — review of #160: the plank answered on the release, so a press of the
# quiet moment, let go after it, gave somebody away.
func test_a_press_of_the_quiet_moment_let_go_later_points_at_nobody() -> void:
	_ride({A: IN})
	_reach()
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.physical_keycode = KEY_ENTER
	key.pressed = true
	get_viewport().push_input(key, true)
	_be_quiet()
	var up := key.duplicate() as InputEventKey
	up.pressed = false
	get_viewport().push_input(up, true)
	assert_true(Game.rules.ringmaster_waits())
	assert_eq(_place(A), IN)
	get_viewport().push_input(key, true)
	assert_eq(_place(A), VisitorInstance.LOST, "Enter points at nobody")


# REGRESSÃO — review of #160: a caption already up lay over the list, and those
# waiting came after it.
func test_no_caption_lies_over_the_list() -> void:
	_ride({A: IN, B: IN})
	Game.rules.state.facts.record(FactTypes.RINGMASTER_TOOK, 1, {"visitor": C, "place": IN})
	Game.fact_recorded.emit(Fact.new(FactTypes.VISITOR_FELL, 1, {"visitor": C}))
	Game.fact_recorded.emit(Fact.new(FactTypes.SIEGE_BEGAN, 1, {}))
	assert_eq(_caption().text, JourneyCaption.SCREAM_KEY)
	_reach()
	_caption().wear(60.0)
	assert_false(_caption().visible)
	_be_quiet()
	_press(&"interact")
	assert_false(_caption().visible, "said in the dark")
	_scene().advance(TakenScene.DIM_SECONDS)
	assert_true(_caption().visible)
	assert_string_contains(_caption().text, "visitor.a.name")
	_caption().wear(60.0)
	assert_eq(_caption().text, JourneyCaption.SCREAM_KEY, "what waited was lost")
	_caption().wear(60.0)
	assert_eq(_caption().text, JourneyCaption.SIEGE_KEY)


# REGRESSÃO — review of #160: the one taken from the step held on to it in sight
# until the player looked away.
func test_who_is_taken_from_the_step_goes_with_the_light() -> void:
	_ride({B: STEP})
	Game.rules.state.facts.record(FactTypes.RINGMASTER_TOOK, 1, {"visitor": C, "place": IN})
	var step := _carriage().get_node("StepRiders") as StepRiders
	var camera := Camera3D.new()
	step.add_child(camera)
	camera.position = Vector3(1.0, 1.2, 0.42)
	camera.look_at(step.to_global(StepRiders.SPOTS[0] + Vector3.UP * 0.7))
	_reach()
	camera.make_current()
	var figure := step.figure_of(B)
	_be_quiet()
	_press(&"interact")
	assert_eq(_place(B), VisitorInstance.LOST)
	assert_false(figure.is_queued_for_deletion(), "gone before the dark")
	step._process(FRAME)
	assert_true(figure.is_queued_for_deletion(), "still there in the dark")


# REGRESSÃO — review of #160: he may come with the player at the road's post, and the
# way of the hand, laid to the eyes still there, ended at the door.
func test_the_hand_comes_as_near_to_who_was_watching_the_road() -> void:
	_ride({A: IN})
	_walker().global_position = Vector3(0.0, 0.0, 0.9)
	_walker().eyes.global_position = _carriage().to_global(Vector3(0.0, 1.5, -0.62))
	_scene().ask(1.0)
	_scene().advance(5.0)
	var head := _carriage().to_local(_walker().head().origin)
	assert_lt(_scene().hand_at().distance_to(head), 0.8)


func _hold_a_rope() -> StopView:
	_ride({A: IN})
	Ride.take(Game, ContentFixture.GATE_NEAR)
	Game.rules.state.next_knock = RunState.NO_KNOCK
	var view := _carriage().get_node("StopView") as StopView
	var stage := _carriage().get_node("Stage") as Stage
	stage._process(60.0)
	assert_true(view.halted())
	Game.rules.state.facts.record(FactTypes.HOOK_HELD, 1, {"stop": Game.rules.current_stop(), "find": ContentFixture.FIND_DARK, "by": RunRules.SNAG})
	Game.state_changed.emit()
	_posts()._process(FRAME)
	assert_eq(Game.rules.state.post, RunState.POST_HATCH)
	assert_eq(view.hook().phase, HookView.Phase.HELD)
	return view


func test_pointing_at_nobody_ends_on_the_players_own_page() -> void:
	_ride({A: IN})
	_reach()
	Game.submit(PassTime.new(1000))
	assert_true(Game.rules.run_ended())
	assert_false(_screen().visible)
	var page := _main.get_node("Morning") as MorningScreen
	assert_true(page.visible)
	assert_eq((page.get_node("%Title") as Label).text, "ui.defeat.taken")
	var rows := page.get_node("%Rows")
	assert_eq(rows.get_child_count(), 1)
	assert_eq((rows.get_child(0) as Label).text, "ui.defeat.taken_line")


# The hand is the clock: farther in as his patience goes, and gone with him.
func test_the_hand_comes_in_with_his_patience_and_goes_back() -> void:
	_ride({A: IN})
	_reach()
	var scene := _scene()
	scene.advance(2.0)
	var early := scene.hand_at().z
	assert_true(scene.arm_shown())
	assert_gt(_carriage().call(&"door_swing"), 0.0)
	Game.submit(PassTime.new(70))
	_screen()._process(FRAME)
	scene.advance(2.0)
	assert_gt(scene.hand_at().z, early + 0.1)
	assert_lt(scene.hand_at().z, _carriage().to_local(_walker().eyes.global_position).z - 0.2, "through the player's eyes")
	scene.stop_asking()
	scene.advance(1.0)
	assert_false(scene.arm_shown())


func test_the_carriage_stands_still_while_he_has_it() -> void:
	_ride({A: IN})
	Game.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	Game.submit(PassTime.new(100))
	var stage := _carriage().get_node("Stage") as Stage
	stage._process(FRAME)
	assert_gt(stage.pace(), 0.0)
	_reach()
	var at := stage.traveled
	stage._process(1.0)
	assert_eq(stage.traveled, at)
	assert_eq(stage.pace(), 0.0)
	_be_quiet()
	_press(&"interact")
	_scene().advance(TakenScene.END + 0.1)
	assert_gt(stage.pace(), 0.0)


func _assert_all_back() -> void:
	assert_false(_screen().holding())
	assert_true(_door().visible)
	assert_true((_main.get_node("Interface/Stop") as Control).visible)
	assert_true(_walker().walking)
	assert_false(_walker().covered)
	assert_false(_posts().covered)
	assert_false(_clock().held)
	for borrowed: StringName in [&"held", &"staged_door", &"staged_gap", &"staged_flame", &"blackout"]:
		assert_false(_carriage().get(borrowed), borrowed)
	assert_eq(_posts().mouse_mode_wanted(), Input.MOUSE_MODE_CAPTURED)


func _reach() -> void:
	Game.rules.state.pursuit.come(1)
	Game.submit(PassTime.new(1))
	assert_true(Game.rules.ringmaster_waits())
	_screen()._process(0.0)


func _be_quiet() -> void:
	_screen()._process(PointOutScreen.QUIET_SECONDS)


# Out in the second expedition, with these riding where told, and the game open.
# A and B have a body on the bench, and C none.
func _ride(riders: Dictionary, into: Node = self) -> void:
	var defs := ContentFixture.region_with_stop()
	for id: StringName in [A, B, C]:
		var visitor := ContentFixture.visitor(id, 0.0)
		visitor.portrait = ContentFixture.portrait(StringName("portrait.%s" % id))
		if id != C:
			visitor.body = BodyDef.new()
			visitor.body.model = load("res://assets/graphics/visitors/lamplighter.glb")
			visitor.body.albedo = load("res://assets/graphics/visitors/lamplighter_albedo.png")
			visitor.body.eyes_closed = load("res://assets/graphics/visitors/lamplighter_eyes_closed.png")
		defs.append_array([visitor, visitor.portrait])
	for def: Resource in defs:
		if def is RoadDef:
			(def as RoadDef).seconds = 45
	(ContentFixture.find(defs, &"balance.door") as BalanceDef).pursuit_start_seconds = 92.0
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	Game.start_run(SEED)
	Game.rules.state.facts.record(FactTypes.VISITOR_KNOCKED, 1, {"visitor": A})
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	Game.submit(ReturnToRefuge.new())
	for id: StringName in riders:
		Game.rules.state.visitors[id].place = riders[id]
		Game.rules.state.facts.record(FactTypes.TRAVELLER_CHOSEN, 1, {"visitor": id, "place": riders[id]})
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	Game.rules.state.next_lightning = RunState.NO_LIGHTNING
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	into.add_child(_main)
	autofree(_main)
	_posts().drives_mouse = false
	# Time is the tests' to pass.
	_clock().process_mode = Node.PROCESS_MODE_DISABLED


# The game closed and opened again on the save.
func _load() -> void:
	var text := RunSave.to_text(Game.rules.state)
	_main.free()
	Game.start_run(SEED)
	var rules := RunRules.new(Game.content, RunSave.from_text(text))
	Game.rules = rules
	rules.fact_recorded.connect(Game.fact_recorded.emit)
	rules.state_changed.connect(Game.state_changed.emit)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(_main)
	_posts().drives_mouse = false
	_clock().process_mode = Node.PROCESS_MODE_DISABLED


# Through the window, as the player's own.
func _press(action: StringName, repeated := false) -> void:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key := event.duplicate() as InputEventKey
			key.pressed = true
			key.echo = repeated
			get_viewport().push_input(key, true)
			return


func _names() -> Array:
	return _screen().get_node("%Rows").get_children().map(func(row: Node) -> String:
		return "%s %s" % [(row.get_child(0) as Button).text, (row.get_child(1) as Label).text])


func _button(id: StringName) -> Button:
	return _screen().get_node("%Rows").get_node(NodePath("%s/Who" % String(id).replace(".", "_")))


func _place(id: StringName) -> StringName:
	return Game.rules.state.visitors[id].place


func _screen() -> PointOutScreen:
	return _main.get_node("Interface/PointOut")


func _caption() -> JourneyCaption:
	return _main.get_node("Interface/JourneyCaption")


func _door() -> Control:
	return _main.get_node("Interface/Door")


func _clock() -> GameClock:
	return _main.get_node("Clock")


func _posts() -> CabinPosts:
	return _main.get_node("Posts")


func _carriage() -> Node3D:
	return _main.get_node("WorldView/World/Carriage")


func _scene() -> TakenScene:
	return _carriage().get_node("TakenScene")


func _riders() -> BenchRiders:
	return _carriage().get_node("BenchRiders")


func _walker() -> CabinWalker:
	return _carriage().get_node("Walker")
