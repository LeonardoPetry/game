# The keys the HUD shows (card #103, docs/hud.md, sections 5 and 6): the name of
# each action for the keyboard and for a controller, read from the InputMap,
# and the device taken from the last event that says something.
# The device is a static of InputPrompts, shared by every test file: each test
# here puts the keyboard back.
# Left out on purpose: the label of a key on another keyboard layout, which the
# tests cannot set (they run headless, with no layout to ask).
extends GutTest


func after_each() -> void:
	InputPrompts.device = InputPrompts.Device.KEYBOARD


func test_the_keyboard_names_each_action_by_its_key() -> void:
	var keyboard := InputPrompts.Device.KEYBOARD
	assert_eq(InputPrompts.name_for(&"interact", keyboard), "E", "a click before the key")
	assert_eq(InputPrompts.name_for(&"leave_post", keyboard), "R")
	assert_eq(InputPrompts.name_for(&"door_open", keyboard), "F")
	assert_eq(InputPrompts.name_for(&"door_climb", keyboard), "C")
	assert_eq(InputPrompts.name_for(&"door_ignore", keyboard), "G")
	assert_eq(InputPrompts.name_for(&"lantern", keyboard), "Q")
	assert_eq(InputPrompts.name_for(&"map_toggle", keyboard), "M")
	assert_eq(InputPrompts.name_for(&"door_hold", keyboard), tr("ui.key.space"))
	assert_eq(InputPrompts.name_for(&"pause", keyboard), tr("ui.key.escape"))
	assert_eq(InputPrompts.name_for(&"hook_pull", keyboard), tr("ui.key.click"))


func test_the_controller_names_each_action_by_its_xbox_button() -> void:
	var pad := InputPrompts.Device.PAD
	assert_eq(InputPrompts.name_for(&"interact", pad), "A")
	assert_eq(InputPrompts.name_for(&"leave_post", pad), "B", "B is back (card #102), before LB")
	assert_eq(InputPrompts.name_for(&"door_open", pad), "Y")
	assert_eq(InputPrompts.name_for(&"door_climb", pad), "RT")
	assert_eq(InputPrompts.name_for(&"door_hold", pad), "RB")
	assert_eq(InputPrompts.name_for(&"door_ignore", pad), "LT")
	assert_eq(InputPrompts.name_for(&"lantern", pad), "X")
	assert_eq(InputPrompts.name_for(&"hook_pull", pad), "RT")
	assert_eq(InputPrompts.name_for(&"map_toggle", pad), "View")
	assert_eq(InputPrompts.name_for(&"pause", pad), "Start")


func test_the_intentions_of_two_axes_are_named_as_one() -> void:
	assert_eq(InputPrompts.name_for(&"move", InputPrompts.Device.KEYBOARD), "W A S D")
	assert_eq(InputPrompts.name_for(&"look", InputPrompts.Device.KEYBOARD), tr("ui.key.mouse"))
	assert_eq(InputPrompts.name_for(&"hook_aim", InputPrompts.Device.KEYBOARD), tr("ui.key.mouse"))
	assert_eq(InputPrompts.name_for(&"move", InputPrompts.Device.PAD), tr("ui.key.left_stick"))
	assert_eq(InputPrompts.name_for(&"look", InputPrompts.Device.PAD), tr("ui.key.right_stick"))


# REGRESSÃO — review of #103: the d-pad was named by arrows the font does not
# have, and keys that are no letter (Enter, Tab, the arrows) came in English
# from the engine, outside the translation keys (docs/arquitetura.md, section
# 10).
func test_names_that_are_words_come_from_translation_keys() -> void:
	for button: JoyButton in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		var name := InputPrompts.pad_name(event)
		assert_true(InputPrompts.PAD_BUTTON_KEYS.has(button), "d-pad %d has no translation key" % button)
		assert_eq(name, tr(InputPrompts.PAD_BUTTON_KEYS.get(button, "")))
	for code: Key in [KEY_ENTER, KEY_TAB, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_BACKSPACE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		assert_true(InputPrompts.KEY_NAME_KEYS.has(code), "%s has no translation key" % OS.get_keycode_string(code))
		assert_eq(InputPrompts.key_name(key), tr(InputPrompts.KEY_NAME_KEYS.get(code, "")))
	for language: String in ["pt_BR", "en"]:
		var translation := load("res://i18n/%s.po" % language) as Translation
		for key: String in InputPrompts.KEY_NAME_KEYS.values() + InputPrompts.PAD_BUTTON_KEYS.values():
			assert_ne(String(translation.get_message(key)), "", "%s has no %s" % [key, language])


# Card #144: beside a plaque the word is too wide, so the space bar is drawn; any
# other key, and the controller's, is still named.
func test_a_short_cap_draws_the_space_bar_and_names_the_rest() -> void:
	var cap := KeyCap.new()
	cap.action = &"door_hold"
	add_child_autofree(cap)
	var word := cap.custom_minimum_size.x
	assert_false(cap.draws_the_bar())
	cap.short = true
	assert_true(cap.draws_the_bar())
	assert_lt(cap.custom_minimum_size.x, word)
	assert_eq(cap.key_name(), InputPrompts.name_of(&"door_hold"), "the name is lost")
	cap.action = &"door_open"
	assert_false(cap.draws_the_bar())
	cap.action = &"door_hold"
	InputPrompts.device = InputPrompts.Device.PAD
	cap.call(InputPrompts.DEVICE_CHANGED)
	assert_false(cap.draws_the_bar(), "RB as a bar")


func test_an_action_with_nothing_on_the_device_has_no_name() -> void:
	assert_eq(InputPrompts.name_for(&"debug_facts", InputPrompts.Device.PAD), "")
	assert_eq(InputPrompts.name_for(&"no_such_action", InputPrompts.Device.KEYBOARD), "")


# The name comes from the InputMap each time: a key moved in the options is told
# right, never the one the screen started with.
func test_a_key_moved_in_the_input_map_is_named_right() -> void:
	var events := InputMap.action_get_events(&"door_ignore")
	var moved := InputEventKey.new()
	moved.physical_keycode = KEY_K
	InputMap.action_erase_events(&"door_ignore")
	InputMap.action_add_event(&"door_ignore", moved)
	var named := InputPrompts.name_for(&"door_ignore", InputPrompts.Device.KEYBOARD)
	InputMap.action_erase_events(&"door_ignore")
	for event: InputEvent in events:
		InputMap.action_add_event(&"door_ignore", event)
	assert_eq(named, "K")


func test_the_device_is_the_one_of_the_last_event_that_tells() -> void:
	assert_eq(InputPrompts.device_of(_key(KEY_E, true)), InputPrompts.Device.KEYBOARD)
	assert_eq(InputPrompts.device_of(_click(true)), InputPrompts.Device.KEYBOARD)
	assert_eq(InputPrompts.device_of(_pad_button(JOY_BUTTON_A, true)), InputPrompts.Device.PAD)
	assert_eq(InputPrompts.device_of(_axis(JOY_AXIS_TRIGGER_RIGHT, 0.9)), InputPrompts.Device.PAD)
	# What tells nothing: a key let go, a mouse that only moves (a player on a
	# controller jostles it), a stick resting in its dead zone.
	assert_eq(InputPrompts.device_of(_key(KEY_E, false)), -1)
	assert_eq(InputPrompts.device_of(_pad_button(JOY_BUTTON_A, false)), -1)
	assert_eq(InputPrompts.device_of(InputEventMouseMotion.new()), -1)
	assert_eq(InputPrompts.device_of(_axis(JOY_AXIS_LEFT_X, 0.2)), -1)
	# The edge of the dead zone, both ways and both signs.
	assert_eq(InputPrompts.device_of(_axis(JOY_AXIS_LEFT_X, 0.49)), -1)
	assert_eq(InputPrompts.device_of(_axis(JOY_AXIS_LEFT_X, 0.5)), InputPrompts.Device.PAD)
	assert_eq(InputPrompts.device_of(_axis(JOY_AXIS_LEFT_X, -0.5)), InputPrompts.Device.PAD)


func test_a_new_device_tells_every_node_of_the_group_once() -> void:
	var told := _Listener.new()
	add_child_autofree(told)
	assert_false(InputPrompts.note(_key(KEY_E, true), get_tree()), "the keyboard was already in use")
	assert_true(InputPrompts.note(_pad_button(JOY_BUTTON_A, true), get_tree()))
	assert_eq(InputPrompts.device, InputPrompts.Device.PAD)
	assert_false(InputPrompts.note(_axis(JOY_AXIS_LEFT_X, 0.9), get_tree()), "the controller told again")
	assert_true(InputPrompts.note(_click(true), get_tree()))
	assert_eq(told.times, 2)
	assert_eq(InputPrompts.name_of(&"interact"), "E")


# The node in Main watches every event, also in the pause.
func test_the_main_scene_watches_the_device_even_paused() -> void:
	var watcher := InputPrompts.new()
	add_child_autofree(watcher)
	assert_eq(watcher.process_mode, Node.PROCESS_MODE_ALWAYS)
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	assert_true(main.get_node_or_null("InputPrompts") is InputPrompts, "Main has no InputPrompts")
	# Last of Main's children, so its _input comes first and no screen that marks
	# a press handled (the door's contest) hides it.
	assert_eq(main.get_node("InputPrompts").get_index(), main.get_child_count() - 1)
	main.free()


class _Listener:
	extends Node

	var times := 0

	func _ready() -> void:
		add_to_group(InputPrompts.GROUP)

	func _on_input_device_changed() -> void:
		times += 1


func _key(code: Key, pressed: bool) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.keycode = code
	key.pressed = pressed
	return key


func _click(pressed: bool) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	return click


func _pad_button(index: JoyButton, pressed: bool) -> InputEventJoypadButton:
	var button := InputEventJoypadButton.new()
	button.button_index = index
	button.pressed = pressed
	return button


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var motion := InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = value
	return motion
