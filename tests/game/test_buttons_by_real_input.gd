# The buttons as the player presses them (card #102): the main scene in a
# window, and every press a real event pushed into it, so the GUI decides who
# takes it as it does in play. The other scene tests call the handlers
# directly, which skips that choice; these found what it got wrong: a press
# meant to talk answered the door, the controller's B held it, a click on the
# visitor's line got the player up, a scene playing out looked frozen, and once
# the door was empty nothing in the cabin said how to go on.
# The catalog is the test region with a stop and one knocker who talks (card
# #89): a greeting, a question and the silence of waiting, as the real door
# offers; the Game autoload is shared, so its catalog and run are put back.
# Left out on purpose: the look of the plaques (the HUD card, #103).
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261218
const KNOCKER := &"visitor.knocker"
const Portrait := preload("res://game/door/portrait.gd")
const DoorScreen := preload("res://game/door/door.gd")
const Stage := preload("res://game/stage/stage.gd")
const ANSWERS: Array[StringName] = [
	FactTypes.DOOR_OPENED, FactTypes.DOOR_HELD, FactTypes.VISITOR_IGNORED, FactTypes.VISITOR_CLIMBED,
]

var _main: Node
var _window: SubViewport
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


func before_each() -> void:
	await _open([])


func after_each() -> void:
	get_tree().paused = false
	InputPrompts.device = InputPrompts.Device.KEYBOARD


# REGRESSÃO — card #102: a player who reached the door with interact presses it
# again to talk: the
# focus sat on Open, and interact (E, the controller's A) or Enter pressed it.
# The focus comes to the talk (card #89; asking, before it), which only starts
# it: what the player pressed for, whatever other action sorts before it in the
# catalog. Each press on a door of its own, as a player arrives.
func test_pressing_on_after_arriving_never_answers_the_door() -> void:
	for press: Callable in [_key.bind(KEY_E), _key.bind(KEY_ENTER), _pad.bind(JOY_BUTTON_A)]:
		await _open([ContentFixture.investigation(&"investigation.aroma")])
		await _arrive_with_interact()
		assert_eq(_window.gui_get_focus_owner(), _door_button(&"TalkButton"), "the focus did not come to the talk")
		await press.call()
		assert_eq(_answers(), 0, "%s answered the door" % press)
		assert_eq(Game.rules.state.post, RunState.POST_DOOR)
		assert_eq((_door_node("Greeting") as Label).text, "line.knocker.greeting", "%s did not start the talk" % press)


# REGRESSÃO — card #102: B is back on every controller: it held the door, and
# did not close the map nor the pause. In the talk (card #89) nothing is open to
# close first: B gets up from the door.
func test_the_controller_s_b_steps_back_and_never_holds() -> void:
	await _arrive_with_interact()
	await _pad(JOY_BUTTON_A)
	assert_eq((_door_node("Greeting") as Label).text, "line.knocker.greeting")
	await _pad(JOY_BUTTON_B)
	assert_eq(_answers(), 0, "B answered the door")
	assert_eq(Game.rules.state.post, RunState.WALKING, "B did not get up from the door")
	_map().show()
	await wait_process_frames(2)
	await _pad(JOY_BUTTON_B)
	assert_false(_map().visible, "B did not close the map")
	await _pad(JOY_BUTTON_START)
	assert_true(get_tree().paused)
	await _pad(JOY_BUTTON_B)
	assert_false(get_tree().paused, "B did not close the pause")


# REGRESSÃO — card #102: reading the visitor's line, or missing a plaque, is no
# way out: the click fell
# on the plaques' backdrop, which got the player up. Since card #89 that click
# is on the visitor, and talks.
func test_a_click_off_the_buttons_keeps_the_player_at_the_door() -> void:
	await _arrive_with_interact()
	for name: String in ["Greeting", "VisitorName"]:
		await _click(_door_node(name).get_global_rect().get_center())
		assert_eq(Game.rules.state.post, RunState.POST_DOOR, "a click on %s got the player up" % name)
	await _click(Vector2(240, 30))
	assert_eq(Game.rules.state.post, RunState.POST_DOOR, "a click on the empty view got the player up")
	assert_true(_door_node("Plaque").visible)
	assert_eq(_answers(), 0)
	assert_eq((_door_node("Greeting") as Label).text, "line.knocker.greeting", "the click on the visitor did not talk")


# Card #89: the first click on the visitor starts the talk, the next completes
# the line being spelled, voice and all, and the options come under it; their
# buttons take the click, which chooses.
func test_clicks_on_the_visitor_talk_and_the_options_choose() -> void:
	await _arrive_with_interact()
	await _click(Vector2(240, 30))
	var line := _door_node("Greeting") as Label
	assert_lt(line.visible_ratio, 1.0, "the line came whole, not letter by letter")
	assert_false(_door_node("Replies").is_visible_in_tree(), "the options came before the line was read")
	await _click(Vector2(240, 30))
	assert_eq(line.visible_ratio, 1.0, "the click did not complete the line")
	assert_true(_door_node("Replies").is_visible_in_tree(), "no options after the line")
	_main.get_node("Interface/Door").call(&"_process", DoorScreen.REPLY_GUARD_SECONDS)
	await _click(_door_button(&"choice_knocker_who").get_global_rect().get_center())
	assert_eq(Game.rules.state.facts.count(FactTypes.QUESTION_ASKED, {"question": &"choice.knocker.who"}), 1)
	assert_eq(line.text, "line.knocker.who")
	assert_eq(_answers(), 0)


# REGRESSÃO — card #102: while the visitor goes, or the player keeps quiet,
# every plaque was off and
# still shown, which read as a frozen game: only the line stays.
func test_the_plaques_leave_while_the_visitor_goes() -> void:
	await _arrive_with_interact()
	assert_true(_door_node("Choices").is_visible_in_tree())
	await _click(_door_button(&"IgnoreButton").get_global_rect().get_center())
	assert_eq(Game.rules.state.facts.count(FactTypes.VISITOR_IGNORED), 1)
	assert_false(_door_node("Choices").is_visible_in_tree(), "the choices stay up while the visitor goes")
	assert_false(_door_node("Inquiry").is_visible_in_tree(), "the investigations stay up while the visitor goes")
	assert_true(_door_node("Subtitle").is_visible_in_tree(), "the visitor's last line went with the plaques")


func test_the_plaques_leave_while_the_player_waits() -> void:
	await _arrive_with_interact()
	await _click(Vector2(240, 30))
	await _click(Vector2(240, 30))
	_main.get_node("Interface/Door").call(&"_process", DoorScreen.REPLY_GUARD_SECONDS)
	await _click(_door_button(&"choice_knocker_silence").get_global_rect().get_center())
	assert_eq(Game.rules.state.facts.count(FactTypes.INVESTIGATED, {"action": DoorScreen.WAIT}), 1)
	assert_false(_door_node("Choices").is_visible_in_tree(), "the choices stay up in the silence")
	assert_false(_door_node("Replies").is_visible_in_tree(), "the options stay up in the silence")
	_main.get_node("Interface/Door").call(&"_process", DoorScreen.WAIT_SECONDS)
	await wait_process_frames(2)
	assert_true(_door_node("Choices").is_visible_in_tree(), "the choices did not come back after the silence")
	var focused := _window.gui_get_focus_owner()
	assert_true(focused is Button and _main.get_node("Interface/Door").is_ancestor_of(focused), "no door button took the focus back")


# REGRESSÃO — review of #170: the screen's own ground took the click, and the mouse that
# took the map from the nail could not hang it back.
func test_a_click_of_the_mouse_hangs_the_map_back() -> void:
	for index: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_map().show()
		await wait_process_frames(2)
		await _click(Vector2(240.0, 135.0), index)
		assert_false(_map().visible, "button %d" % index)


# The left one never sets out by clicking beside the plank, and the right one leaves even
# over the box, where the cursor comes up.
func test_the_mouse_leaves_the_question_and_never_answers_it() -> void:
	Game.submit(IgnoreVisitor.new(KNOCKER))
	await _let_the_visitor_go()
	Game.rules.state.visitors[KNOCKER].place = VisitorInstance.INSIDE
	var departure := _main.get_node("Interface/Departure") as Departure
	departure.ask()
	await wait_process_frames(3)
	var box := departure.get_node("%WhoGoes") as Control
	assert_true(box.is_visible_in_tree(), "nothing to click over")
	await wait_seconds(Departure.GUARD_SECONDS + 0.2)
	(departure.get_node("%SetOutButton") as Button).grab_focus()
	await _click(Vector2(20.0, 100.0))
	assert_eq(Game.rules.current_region(), &"")
	assert_true(departure.visible)
	await _click(box.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	assert_false(departure.visible)


# REGRESSÃO — card #102: once the door was empty nothing said how to go on: only walking was
# left. Since card #170 it is the rope. Not while a use comes on its own (review of #102,
# finding 5), once the player is stuck (card #181).
func test_the_rope_is_told_when_nothing_in_the_cabin_has_a_use() -> void:
	var hint := _main.get_node("Interface/StuckHelp") as StuckHelp
	await wait_process_frames(2)
	assert_eq(hint.goal(), StuckHelp.ANSWER, "the rope is told while someone knocks")
	Game.submit(IgnoreVisitor.new(KNOCKER))
	await wait_process_frames(2)
	assert_false(hint.visible, "the hint shows while the visitor still goes")
	await _let_the_visitor_go()
	assert_false(hint.visible, "told before the player is stuck (card #181)")
	_get_stuck(hint)
	assert_true(hint.visible, "nothing says how to go on")
	assert_eq(hint.key_name(), "E")
	assert_eq(hint.verb_key, "ui.use.pull_rope")
	var box := hint.get_global_rect()
	assert_true(box.position.x < 20.0 and box.end.x < 400.0 and box.position.y > 220.0, "the hint is not in the lower left corner: %s" % box)
	_map().show()
	await wait_process_frames(2)
	assert_false(hint.visible, "the hint shows over the map")
	_map().hide()
	await wait_process_frames(2)
	var lantern := _main.get_node("Interface/LanternHint") as Control
	for language: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(language)
		_posts().call(&"_set_lantern_in_hand", true)
		await wait_process_frames(3)
		assert_true(lantern.visible, "nothing to compare with")
		assert_false(lantern.get_global_rect().intersects(hint.get_global_rect()), "%s: over the lantern's" % language)
	assert_true(hint.visible, "taking the map is not knowing how to leave")
	assert_true(_posts().use(_main.get_node("WorldView/World/Carriage/Cabin/LeftRope/Pick") as Area3D))
	await wait_process_frames(2)
	assert_eq(Game.rules.current_region(), ContentFixture.REGION)
	_main.get_node("WorldView/World/Carriage/Stage").call(&"_process", Stage.SET_OUT_SECONDS + 1.0)
	await wait_process_frames(2)
	assert_false(_posts().any_post_usable(), "nothing to compare with")
	assert_false(hint.visible, "how to set out, told to who is already out")


# REGRESSÃO — card #102: raising the lantern without it in hand was offered
# off, with nothing saying
# why (Leonardo, 18/12: the option is not needed then).
func test_raising_the_lantern_shows_only_with_it_in_hand() -> void:
	await _arrive_with_interact()
	assert_false(_door_button(&"investigation_lantern").visible, "raising a lantern the player does not carry")
	_posts().call(&"_set_lantern_in_hand", true)
	assert_true(_door_button(&"investigation_lantern").visible)
	assert_false(_door_button(&"investigation_lantern").disabled)
	var stop_lantern := _main.get_node("Interface/Stop").find_child("investigation_lantern", true, false) as Button
	assert_true(stop_lantern.visible)
	_posts().call(&"_set_lantern_in_hand", false)
	assert_false(stop_lantern.visible, "the window offers a lantern the player does not carry")


# Card #104, from the first play of the dialogue (#89): the visitor forced the
# door at the end of the talk and went in, and nothing in the cabin seemed to
# answer. Played here through the same presses: the player is up from the empty
# door, and with no post in use the rope is the way on, as the hint says (#102).
func test_after_the_talk_sends_the_visitor_in_the_cabin_still_answers() -> void:
	await _open([], 1.0, 1)
	await _arrive_with_interact()
	await _click(Vector2(240, 30))
	await _click(Vector2(240, 30))
	_main.get_node("Interface/Door").call(&"_process", DoorScreen.REPLY_GUARD_SECONDS)
	await _click(_door_button(&"choice_knocker_who").get_global_rect().get_center())
	assert_eq(Game.rules.state.visitors[KNOCKER].place, VisitorInstance.INSIDE, "the impostor did not force the door")
	await _let_the_visitor_go()
	await wait_process_frames(2)
	assert_eq(Game.rules.state.post, RunState.WALKING, "the player stayed at an empty door")
	# What the hint and the rope do from there is test_the_rope_is_told_when_nothing_in_the_cabin_has_a_use.
	var help := _main.get_node("Interface/StuckHelp") as StuckHelp
	_get_stuck(help)
	assert_true(help.visible, "nothing says how to go on")


# REGRESSÃO — card #102, review: B is leave_post, so at the hatch with the hook
# aimed it gets the player up and puts the aim away; it never lets a rope go.
func test_the_controller_s_b_gets_up_from_the_hatch() -> void:
	Game.submit(IgnoreVisitor.new(KNOCKER))
	await _let_the_visitor_go()
	assert_true(Game.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_true(Ride.take(Game, ContentFixture.GATE_NEAR))
	_main.get_node("WorldView/World/Carriage/Stage").call(&"_process", Stage.SET_OUT_SECONDS + 1.0)
	await wait_process_frames(3)
	# The lantern's search shows the finds the hook can reach (card #56).
	assert_true(Game.submit(SearchStop.new(ContentFixture.LANTERN)))
	await wait_process_frames(2)
	assert_true(_posts().enter(RunState.POST_HATCH), "the hatch had no use at the stop")
	var hook := (_main.get_node("WorldView/World/Carriage/StopView") as StopView).hook()
	assert_eq(hook.phase, HookView.Phase.AIM)
	await _pad(JOY_BUTTON_B)
	assert_eq(Game.rules.state.post, RunState.WALKING, "B did not get up from the hatch")
	assert_eq(hook.phase, HookView.Phase.AWAY, "the aim stayed out")


# Card #103 (docs/hud.md, section 5): every choice at the door has its own key
# and its own controller button, Ignore (G, LT) and Let them up (C, RT)
# included, pressed with the focus on the talk.
func test_each_choice_answers_its_key_and_its_trigger() -> void:
	var presses := {
		FactTypes.VISITOR_IGNORED: [_key.bind(KEY_G), _trigger.bind(JOY_AXIS_TRIGGER_LEFT)],
		FactTypes.VISITOR_CLIMBED: [_key.bind(KEY_C), _trigger.bind(JOY_AXIS_TRIGGER_RIGHT)],
		FactTypes.DOOR_OPENED: [_key.bind(KEY_F), _pad.bind(JOY_BUTTON_Y)],
		# Space is ui_accept too, with the focus on the talk: it holds all the same.
		FactTypes.DOOR_HELD: [_key.bind(KEY_SPACE), _pad.bind(JOY_BUTTON_RIGHT_SHOULDER)],
	}
	for fact: StringName in presses:
		for press: Callable in presses[fact]:
			await _open([])
			await _arrive_with_interact()
			await press.call()
			assert_eq(Game.rules.state.facts.count(fact), 1, "%s did not answer with %s" % [press, fact])
			assert_eq(_answers(), 1, "%s answered more than once" % press)


# A trigger sends an event for each step of its travel: only the first one past
# the dead zone is a press, and it presses again only after it came back. Here
# the step is full when the trigger goes down, so that press is refused; the
# room comes back while it is still held, and the rest of its travel must not
# press again.
func test_a_trigger_held_down_presses_once() -> void:
	await _open([])
	var balance := Game.content.balance()
	var room := balance.step_room
	balance.step_room = 0
	await _arrive_with_interact()
	assert_true(_door_node("ClimbFull").visible, "the full step says nothing")
	for value: float in [0.3, 0.6, 0.8]:
		_window.push_input(_axis_event(JOY_AXIS_TRIGGER_RIGHT, value), true)
	balance.step_room = room
	Game.state_changed.emit()
	await wait_process_frames(1)
	for value: float in [1.0, 0.9, 1.0]:
		_window.push_input(_axis_event(JOY_AXIS_TRIGGER_RIGHT, value), true)
	assert_eq(_answers(), 0, "a trigger held down pressed again")
	for value: float in [0.2, 0.7]:
		_window.push_input(_axis_event(JOY_AXIS_TRIGGER_RIGHT, value), true)
	assert_eq(Game.rules.state.facts.count(FactTypes.VISITOR_CLIMBED), 1, "a trigger let go and pressed again did not press")


# REGRESSÃO — review of #103: a trigger let go while the map covered the door
# was never seen going up, and the next pull after the map was swallowed. The
# map's own key going up cleared it by luck, so the map opens here with no key.
func test_a_trigger_let_go_under_the_map_presses_after_it() -> void:
	await _open([])
	var balance := Game.content.balance()
	var room := balance.step_room
	balance.step_room = 0
	await _arrive_with_interact()
	_window.push_input(_axis_event(JOY_AXIS_TRIGGER_RIGHT, 1.0), true)
	_map().show()
	await wait_process_frames(1)
	_window.push_input(_axis_event(JOY_AXIS_TRIGGER_RIGHT, 0.0), true)
	_map().hide()
	balance.step_room = room
	Game.state_changed.emit()
	await wait_process_frames(2)
	_window.push_input(_axis_event(JOY_AXIS_TRIGGER_RIGHT, 1.0), true)
	assert_eq(Game.rules.state.facts.count(FactTypes.VISITOR_CLIMBED), 1, "the first pull after the map was swallowed")


# Card #103 (docs/hud.md, section 3, sketch 5): the lit sight says what using
# it does, the key of interact and the verb, and says nothing over what has no
# use now.
func test_the_sight_says_what_using_it_does() -> void:
	var walker := _walker()
	walker.global_position = Vector3(0.0, 0.0, -0.3)
	walker.angles = Vector2.ZERO
	walker.place_eyes(1.0)
	await wait_physics_frames(2)
	await wait_process_frames(2)
	var sight := _main.get_node("Interface/Crosshair") as Crosshair
	var hint := sight.get_node("Use") as KeyPrompt
	assert_true(sight.lit, "the sight is not on the door")
	assert_true(hint.visible, "the lit sight says nothing")
	assert_eq(hint.key_name(), "E")
	assert_eq(hint.verb_key, "ui.use.door")
	var carriage := _main.get_node("WorldView/World/Carriage")
	var verbs := {
		&"LanternPick": "ui.use.take_lantern",
		&"WindowPick": "ui.use.window",
		&"PeriscopePick": "ui.use.periscope",
		&"HatchPick": "ui.use.hatch",
		&"LanternHook": "ui.use.hang_lantern",
	}
	for pick: StringName in verbs:
		assert_eq(_posts().verb_of(carriage.find_child(pick, true, false) as Area3D), verbs[pick], "%s" % pick)
	var cloth := carriage.get_node("Cabin/WindowCloth/Pick") as Area3D
	assert_eq(_posts().verb_of(cloth), "ui.use.cover_window")
	assert_true(Game.submit(CoverWindow.new()))
	assert_eq(_posts().verb_of(cloth), "ui.use.uncover_window")
	# Turned to a wall, the sight is a dot and says nothing.
	walker.angles = Vector2(PI, 0.0)
	walker.place_eyes(1.0)
	await wait_physics_frames(2)
	await wait_process_frames(2)
	assert_false(hint.visible, "the sight names a use on a wall")


# Card #127: the left window's cloth, by the key and the sight as played.
func test_the_key_lets_the_left_cloth_down_and_rolls_it_up() -> void:
	var walker := _walker()
	var cloth := _main.get_node("WorldView/World/Carriage/Cabin/LeftWindowCloth") as Node3D
	walker.global_position = Vector3(-0.2, 0.0, 0.2)
	var at := cloth.global_position - (walker.global_position + Vector3.UP * CabinWalker.EYE_HEIGHT)
	walker.angles = Vector2(atan2(at.y, Vector2(at.x, at.z).length()), atan2(-at.x, -at.z))
	walker.place_eyes(1.0)
	await wait_physics_frames(2)
	await _key(KEY_E)
	assert_true(Game.rules.left_window_covered(), "E does not let the left cloth down")
	assert_false(Game.rules.window_covered())
	await _key(KEY_E)
	assert_false(Game.rules.left_window_covered(), "E does not roll the left cloth up")


# Card #103 (docs/hud.md, section 6): the keys shown are those of the device
# that sent the last event, as a player picks the controller up or puts it down.
func test_the_keys_shown_follow_the_last_device_used() -> void:
	await _arrive_with_interact()
	var leave := _door_node("Leave") as KeyPrompt
	assert_eq(leave.key_name(), "R")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	assert_eq(leave.key_name(), "B", "a controller in use and the keyboard's key shown")
	var ignore := _door_node("IgnoreRow").get_node("Key") as KeyCap
	assert_eq(ignore.key_name(), "LT")
	await _key(KEY_SHIFT)
	assert_eq(leave.key_name(), "R")
	InputPrompts.device = InputPrompts.Device.KEYBOARD


# The main scene on the test catalog, plus these definitions, in a window of the
# world's size.
func _open(extra: Array[Resource], impostor_chance := 0.5, patience := 5) -> void:
	if is_instance_valid(_window):
		_window.free()
	var defs := ContentFixture.region_with_stop()
	var knocker := ContentFixture.visitor(KNOCKER, impostor_chance)
	knocker.patience = patience
	var silence := ContentFixture.choice(&"choice.knocker.silence", null, ChoiceDef.NEUTRAL, ChoiceDef.WAIT)
	var who := ContentFixture.choice(&"choice.knocker.who", ContentFixture.line(["line.knocker.who"], [silence]))
	knocker.greeting = ContentFixture.line(["line.knocker.greeting"], [who, silence])
	defs.append(knocker)
	var wait := ContentFixture.investigation(DoorScreen.WAIT)
	wait.choice_effect = ChoiceDef.WAIT
	defs.append(wait)
	defs.append_array(extra)
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	ContentFixture.start_game_at_the_door(SEED)
	# The device is a static shared by the test files: each opens on the keyboard.
	InputPrompts.device = InputPrompts.Device.KEYBOARD
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	_window = SubViewport.new()
	_window.size = WorldView.WORLD_SIZE
	_window.add_child(_main)
	add_child_autofree(_window)
	_posts().drives_mouse = false
	await wait_process_frames(2)


func _arrive_with_interact() -> void:
	if Game.rules.visitor_at_door() == &"":
		Knocks.everyone(Game.rules)
		Game.state_changed.emit()
		await wait_process_frames(2)
	var walker := _walker()
	walker.global_position = Vector3(0.0, 0.0, -0.3)
	walker.angles = Vector2.ZERO
	walker.place_eyes(1.0)
	await wait_physics_frames(2)
	await _key(KEY_E)
	assert_eq(Game.rules.state.post, RunState.POST_DOOR, "interact with the sight on the door did not take the post")


# The visitor's departure, on the door's own clock rather than the wall's.
func _let_the_visitor_go() -> void:
	_main.get_node("Interface/Door").call(&"_process", Portrait.departure_seconds(Game.rules, KNOCKER))
	await wait_process_frames(2)


func _answers() -> int:
	var count := 0
	for type: StringName in ANSWERS:
		count += Game.rules.state.facts.count(type)
	return count


func _click(at: Vector2, index := MOUSE_BUTTON_LEFT) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = index
		click.pressed = pressed
		click.position = at
		click.global_position = at
		_window.push_input(click, true)
	await wait_process_frames(2)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.keycode = code
		key.pressed = pressed
		_window.push_input(key, true)
	await wait_process_frames(2)


func _pad(index: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var button := InputEventJoypadButton.new()
		button.button_index = index
		button.pressed = pressed
		_window.push_input(button, true)
	await wait_process_frames(2)


func _trigger(axis: JoyAxis) -> void:
	for value: float in [0.6, 1.0, 0.0]:
		_window.push_input(_axis_event(axis, value), true)
	await wait_process_frames(2)


func _axis_event(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var motion := InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = value
	return motion


func _door_node(name: String) -> Control:
	return _main.get_node("Interface/Door").find_child(name, true, false) as Control


func _door_button(name: StringName) -> Button:
	return _door_node(name) as Button


func _map() -> Control:
	return _main.get_node("Interface/Map") as Control


func _posts() -> CabinPosts:
	return _main.get_node("Posts") as CabinPosts


func _walker() -> CabinWalker:
	return _main.get_node("WorldView/World/Carriage/Walker") as CabinWalker


# As long without getting on as the line takes to come.
func _get_stuck(help: StuckHelp) -> void:
	for step: float in StuckHelp.STEPS:
		help.advance(step)
