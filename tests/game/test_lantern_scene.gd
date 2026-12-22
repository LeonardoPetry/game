# The lantern in the hand of a player walking the cabin (card #92): its key puts
# it out and lights it, pushed as a real event into the main scene in a window;
# it comes down from the window its search hung it at; and the hint says what the
# key does. The rules behind it are in tests/core/test_lantern_rules.gd, and the
# lantern on its hook in test_cabin_posts.gd.
# The Game autoload is shared by every test file, so its catalog and run are put
# back.
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const Stage := preload("res://game/stage/stage.gd")
const SEED := 20261221
const KNOCKER := &"visitor.knocker"
const LANTERN := &"investigation.lantern"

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
	var defs := ContentFixture.region_with_stop()
	defs.append(ContentFixture.visitor(KNOCKER))
	(ContentFixture.find(defs, LANTERN) as InvestigationDef).input_action = &"lantern"
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	ContentFixture.start_game_at_the_door(SEED)
	# Held off before the screen opens: a visitor still going would keep the
	# window's searches away.
	Knocks.everyone(Game.rules)
	Game.submit(HoldDoor.new(KNOCKER))
	InputPrompts.device = InputPrompts.Device.KEYBOARD
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	_window = SubViewport.new()
	_window.size = WorldView.WORLD_SIZE
	_window.add_child(_main)
	add_child_autofree(_window)
	_posts().drives_mouse = false
	await wait_process_frames(2)


func after_each() -> void:
	InputPrompts.device = InputPrompts.Device.KEYBOARD


func test_the_key_puts_the_lantern_out_and_lights_it_in_the_hand() -> void:
	_take()
	for press: Callable in [_key.bind(KEY_Q), _pad.bind(JOY_BUTTON_X)]:
		await press.call()
		assert_false(Game.rules.lantern_burns(), "%s did not put it out" % press)
		assert_true(_posts().lantern_in_hand(), "it left the hand")
		await press.call()
		assert_true(Game.rules.lantern_burns(), "%s did not light it" % press)


func test_the_key_does_nothing_with_the_lantern_on_its_hook() -> void:
	await _key(KEY_Q)
	assert_true(Game.rules.lantern_burns())
	assert_false(_hint().visible, "a key for a lantern nobody holds")


func test_the_key_rests_under_the_map() -> void:
	_take()
	(_main.get_node("Interface/Map") as Control).show()
	await _key(KEY_Q)
	assert_true(Game.rules.lantern_burns(), "put out unseen, under the map")
	assert_false(_hint().visible)


# At the door the same key raises the lantern at the visitor (card #88), which
# lights it: it never puts it out there.
func test_at_the_door_the_key_raises_it_lit() -> void:
	Knocks.again(Game.rules)
	Game.state_changed.emit()
	await wait_process_frames(2)
	_take()
	await _key(KEY_Q)
	assert_false(Game.rules.lantern_burns())
	assert_true(_posts().enter(RunState.POST_DOOR))
	await wait_process_frames(2)
	assert_false(_hint().visible, "the walking player's hint stayed up at the door")
	await _key(KEY_Q)
	assert_eq(Game.rules.state.facts.count(FactTypes.INVESTIGATED, {"action": LANTERN}), 1)
	assert_true(Game.rules.lantern_burns(), "raised out")


func test_the_hint_says_what_the_key_does() -> void:
	_take()
	await wait_process_frames(2)
	assert_true(_hint().visible)
	assert_eq(_hint().verb_key, LanternHint.PUT_OUT_KEY)
	await _key(KEY_Q)
	assert_eq(_hint().verb_key, LanternHint.LIGHT_KEY)
	assert_eq(_hint().modulate, Color.WHITE)


# Card #103, rule 2 of docs/hud.md: what is blocked shows dimmed with its reason.
# One reason for the empty lantern and for the one an impostor put out, so the
# hint denounces nobody (card #96).
func test_a_lantern_that_will_not_light_says_so() -> void:
	_take()
	Game.rules.state.oil = 0
	Game.state_changed.emit()
	await wait_process_frames(2)
	assert_eq(_hint().verb_key, LanternHint.WILL_NOT_LIGHT_KEY)
	assert_ne(_hint().modulate, Color.WHITE)
	Game.rules.state.oil = 5
	Game.rules.state.facts.record(FactTypes.LANTERN_SNUFFED, 1, {"visitor": KNOCKER})
	Game.state_changed.emit()
	await _key(KEY_Q)
	assert_false(Game.rules.lantern_burns())
	assert_eq(_hint().verb_key, LanternHint.WILL_NOT_LIGHT_KEY)


# Card #92: the lantern its search hung at the window lit the stop until the
# carriage left; now the player takes it down with interact, the sight on it.
func test_the_lantern_comes_down_from_the_window_into_the_hand() -> void:
	_go_to_stop()
	_take()
	assert_true(_posts().enter(RunState.POST_WINDOW))
	Game.submit(SearchStop.new(LANTERN))
	assert_false(_posts().lantern_in_hand())
	# REGRESSÃO — review of #88: taken from the window, it stayed drawn there,
	# with the stop lit and the lantern in the hand too.
	_posts().leave()
	_carriage()._process(5.0)
	await _aim_at((_carriage().get_node("%LanternWindow") as Node3D).global_position)
	assert_eq(_posts().verb_of(_walker().aimed()), "ui.use.take_lantern", "the sight does not find it at the window")
	await _key(KEY_E)
	assert_true(_posts().lantern_in_hand())
	assert_false(Game.rules.lantern_lights_stop())
	assert_true(Game.rules.lantern_burns())
	_carriage()._process(5.0)
	assert_almost_eq((_carriage().get_node("%Lantern") as Node3D).global_position, (_carriage().get_node("%LanternInHand") as Node3D).global_position, Vector3.ONE * 0.01)
	# And raised there again, though its search was made this visit.
	assert_true(_posts().enter(RunState.POST_WINDOW))
	await wait_process_frames(2)
	await _key(KEY_Q)
	assert_true(Game.rules.lantern_lights_stop(), "the window did not take it back")
	assert_false(_posts().lantern_in_hand())


# A dark lantern raised at the window shows nothing, once: the key then serves no
# more (rule 2 of docs/hud.md).
func test_a_lantern_that_will_not_light_is_raised_at_the_window_once() -> void:
	_go_to_stop()
	_take()
	Game.rules.state.oil = 0
	Game.state_changed.emit()
	assert_true(_posts().enter(RunState.POST_WINDOW))
	await wait_process_frames(2)
	await _key(KEY_Q)
	await _key(KEY_Q)
	assert_eq(Game.rules.state.facts.count(FactTypes.STOP_SEARCHED, {"action": LANTERN}), 1)
	assert_true(_posts().lantern_in_hand(), "a lantern that is out lights no window")


func _take() -> void:
	assert_true(_posts().use(_carriage().get_node("%LanternPick") as Area3D))


func _go_to_stop() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_ride_out()
	Game.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	_ride_out()
	assert_true(Game.rules.can_search_stop())


# The ride's own clock rather than the wall's.
func _ride_out() -> void:
	var stage := _main.get_node("WorldView/World/Carriage/Stage") as Stage
	for frame: int in roundi((Stage.RIDE_SECONDS + 1.0) * 30.0):
		stage._process(1.0 / 30.0)
		_view()._process(1.0 / 30.0)


func _aim_at(point: Vector3) -> void:
	var walker := _walker()
	walker.global_position = Vector3(0.2, 0.0, 0.2)
	var at := point - (walker.global_position + Vector3(0.0, CabinWalker.EYE_HEIGHT, 0.0))
	walker.angles = Vector2(atan2(at.y, Vector2(at.x, at.z).length()), atan2(-at.x, -at.z))
	walker.place_eyes(1.0)
	await wait_physics_frames(2)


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


func _posts() -> CabinPosts:
	return _main.get_node("Posts") as CabinPosts


func _walker() -> CabinWalker:
	return _main.get_node("WorldView/World/Carriage/Walker") as CabinWalker


func _carriage() -> Node3D:
	return _main.get_node("WorldView/World/Carriage") as Node3D


func _view() -> StopView:
	return _main.get_node("WorldView/World/Carriage/StopView") as StopView


func _hint() -> LanternHint:
	return _main.get_node("Interface/LanternHint") as LanternHint
