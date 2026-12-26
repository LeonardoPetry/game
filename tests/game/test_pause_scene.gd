# The pause of card #38 (docs/brainstorm.md: Esc opens the pause, and only the
# pause stops the clock): Esc or Start stops the game and shows the volume of
# the whole mix. Esc also closes the map, gets up from the door and lets the
# hook's aim go, and those come first: the pause only takes an Esc nobody used.
#
# The tree is never left paused at the end of a test: GUT runs inside it.
extends GutTest

const PAUSE_SCENE := "res://game/ui/pause.tscn"
const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261218

var _pause: CanvasLayer
var _master_before: float
var _music_before: float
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
	_master_before = AudioServer.get_bus_volume_linear(0)
	_music_before = AudioServer.get_bus_volume_linear(_music_bus())
	_pause = (load(PAUSE_SCENE) as PackedScene).instantiate()
	add_child_autofree(_pause)


func after_each() -> void:
	get_tree().paused = false
	AudioServer.set_bus_volume_linear(0, _master_before)
	AudioServer.set_bus_volume_linear(_music_bus(), _music_before)


# Card #103 (docs/hud.md, rule 9): the HUD shows only what serves now, so the
# pause lists every control with its key, for the device in use.
func test_the_pause_lists_every_control_with_the_key_of_the_device_in_use() -> void:
	var grid := _pause.find_child("Controls", true, false) as GridContainer
	assert_eq(grid.get_child_count(), PauseScreen.CONTROLS.size() * 2)
	for action: StringName in PauseScreen.CONTROLS:
		var name := grid.get_node("%sName" % action) as Label
		var key := grid.get_node("%sKey" % action) as KeyCap
		assert_eq(name.text, "ui.control.%s" % action)
		assert_ne(tr(name.text), name.text, "ui.control.%s has no translation" % action)
		assert_ne(key.key_name(), "", "%s has no key on the keyboard" % action)
	assert_eq((grid.get_node("door_ignoreKey") as KeyCap).key_name(), "G")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	InputPrompts.note(pad, get_tree())
	var shown := (grid.get_node("door_ignoreKey") as KeyCap).key_name()
	InputPrompts.device = InputPrompts.Device.KEYBOARD
	assert_eq(shown, "LT", "the list keeps the keyboard's keys with a controller in use")


func test_the_pause_starts_closed() -> void:
	assert_false(_pause.visible)
	assert_false(get_tree().paused)


func test_the_pause_action_stops_the_game_and_shows_the_screen() -> void:
	_pause._unhandled_input(_action(&"pause"))
	var paused := get_tree().paused
	get_tree().paused = false
	assert_true(_pause.visible)
	assert_true(paused, "the game ran on under the pause")


func test_the_pause_action_again_gives_the_game_back() -> void:
	_pause._unhandled_input(_action(&"pause"))
	_pause._unhandled_input(_action(&"pause"))
	assert_false(_pause.visible)
	assert_false(get_tree().paused)


# B on a controller is ui_cancel and not pause: it closes the pause, as every
# overlay closes on it, but never opens one.
func test_cancel_closes_the_pause_and_never_opens_it() -> void:
	_pause._unhandled_input(_action(&"ui_cancel"))
	assert_false(_pause.visible, "cancel opened the pause")
	_pause._unhandled_input(_action(&"pause"))
	_pause._unhandled_input(_action(&"ui_cancel"))
	assert_false(_pause.visible)
	assert_false(get_tree().paused)


func test_the_resume_plaque_gives_the_game_back() -> void:
	_pause._unhandled_input(_action(&"pause"))
	(_pause.find_child("ResumeButton", true, false) as Button).pressed.emit()
	assert_false(_pause.visible)
	assert_false(get_tree().paused)


# The pause takes the focus for its slider, and the hidden slider drops it on
# the way out. The door and the map only find a focus again when their state
# changes, so on a controller the door stood dead after a pause, with A and the
# d-pad on nothing (review of card #38).
func test_closing_gives_the_focus_back_to_what_had_it() -> void:
	var plaque := Button.new()
	add_child_autofree(plaque)
	plaque.grab_focus()
	_pause._unhandled_input(_action(&"pause"))
	var taken := get_viewport().gui_get_focus_owner() != plaque
	_pause._unhandled_input(_action(&"pause"))
	assert_true(taken, "the slider did not take the focus")
	assert_eq(get_viewport().gui_get_focus_owner(), plaque, "the focus was not given back")


# What had the focus may be gone by the time the pause closes: nothing to give
# back then, and no error.
func test_closing_after_the_focused_plaque_is_gone_leaves_no_focus() -> void:
	var plaque := Button.new()
	add_child(plaque)
	plaque.grab_focus()
	_pause._unhandled_input(_action(&"pause"))
	plaque.free()
	_pause._unhandled_input(_action(&"pause"))
	assert_null(get_viewport().gui_get_focus_owner())


func test_the_slider_sets_the_volume_of_the_whole_mix() -> void:
	_slider().value = 0.5
	assert_almost_eq(AudioServer.get_bus_volume_linear(0), 0.5, 0.001)
	assert_string_contains(_value_label().text, "50")


# Card #186: the piano can be turned down without the knocks and the voices.
func test_the_music_slider_sets_only_the_music() -> void:
	var slider := _pause.find_child("MusicSlider", true, false) as HSlider
	assert_almost_eq(slider.value, _music_before, 0.001)
	slider.value = 0.25
	assert_almost_eq(AudioServer.get_bus_volume_linear(_music_bus()), 0.25, 0.001)
	assert_almost_eq(AudioServer.get_bus_volume_linear(0), _master_before, 0.001)
	assert_string_contains((_pause.find_child("MusicValue", true, false) as Label).text, "25")
	assert_ne(tr("ui.pause.music"), "ui.pause.music")


# Card #187: a camera that shakes makes some people sick.
func test_the_tremble_of_the_sight_can_be_turned_off_and_on() -> void:
	var button := _pause.find_child("TrembleButton", true, false) as Button
	Nerves.trembles = true
	button.pressed.emit()
	assert_false(Nerves.trembles)
	assert_eq(button.text, "ui.pause.off")
	var again := (load(PAUSE_SCENE) as PackedScene).instantiate()
	add_child_autofree(again)
	assert_eq((again.find_child("TrembleButton", true, false) as Button).text, "ui.pause.off", "it opens saying what is not so")
	button.pressed.emit()
	assert_true(Nerves.trembles)
	assert_eq(button.text, "ui.pause.on")
	for key: String in ["ui.pause.tremble", "ui.pause.on", "ui.pause.off"]:
		assert_ne(tr(key), key)


# Asked by Matheus: the slider turns the sound up as well as down, so it starts
# from where the mix is and goes past it.
func test_the_slider_starts_at_the_mix_and_goes_up_and_down() -> void:
	assert_almost_eq(_slider().value, _master_before, 0.001)
	assert_eq(_slider().min_value, 0.0)
	assert_gt(_slider().max_value, 1.0)
	assert_string_contains(_value_label().text, "%d" % roundi(_master_before * 100.0))


# The pause sits before the interface in Main, so an Esc reaches it last: the
# open map takes the first one, and only the next one pauses.
func test_esc_closes_the_map_before_it_pauses() -> void:
	Game.content = ContentFixture.db(ContentFixture.region())
	ContentFixture.start_game_at_the_door(SEED)
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	var map := main.get_node("Interface/Map") as Control
	var pause := main.get_node("Pause") as CanvasLayer
	map.show()
	get_viewport().push_input(_esc())
	var paused_by_first := get_tree().paused
	get_tree().paused = false
	assert_false(map.visible, "Esc left the map open")
	assert_false(paused_by_first, "Esc paused with the map open")
	get_viewport().push_input(_esc())
	var paused_by_second := get_tree().paused
	get_tree().paused = false
	assert_true(pause.visible)
	assert_true(paused_by_second, "Esc with nothing open did not pause")


func _slider() -> HSlider:
	return _pause.find_child("VolumeSlider", true, false) as HSlider


func _value_label() -> Label:
	return _pause.find_child("VolumeValue", true, false) as Label


func _action(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


# The key itself, not an action: Esc is both pause and ui_cancel, and which
# node takes it first is what the test is about.
func _esc() -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_ESCAPE
	event.keycode = KEY_ESCAPE
	event.pressed = true
	return event


func _music_bus() -> int:
	return AudioServer.get_bus_index(&"Music")
