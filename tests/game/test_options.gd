# The options kept between sessions and the window they set (card #227): what is
# written comes back, and no file, a broken one or one of another version leaves the
# game as it ships. The files are the test's own, never the player's.
extends GutTest

const FILE := "user://test_options.json"
const PAUSE_SCENE := "res://game/ui/pause.tscn"
const GRID := Rect2(0, 0, 480, 270)

var _volume: float
var _music: float


func before_each() -> void:
	_volume = Options.volume(Options.MASTER)
	_music = Options.volume(Options.MUSIC)
	_erase()


func after_each() -> void:
	Options.path = ""
	Options.pending = false
	RunKeeper.path = ""
	Options.set_volume(Options.MASTER, _volume)
	Options.set_volume(Options.MUSIC, _music)
	Nerves.trembles = true
	GameWindow.fullscreen = false
	InputPrompts.device = InputPrompts.Device.KEYBOARD
	get_tree().paused = false
	_erase()


func test_what_was_set_comes_back_in_another_session() -> void:
	Options.keep(FILE)
	_set_all(0.35, 1.6, false, true)
	assert_eq(Options.save(), OK)
	_set_all(1.0, 1.0, true, false)
	Options.keep(FILE)
	assert_almost_eq(Options.volume(Options.MASTER), 0.35, 0.001)
	assert_almost_eq(Options.volume(Options.MUSIC), 1.6, 0.001)
	assert_false(Nerves.trembles)
	assert_true(GameWindow.fullscreen)


# REGRESSÃO — review of #227: as the run's (tests/save/test_run_save.gd), the swap
# erases before it moves.
func test_a_swap_cut_short_leaves_the_options_in_the_temporary() -> void:
	Options.path = FILE
	_set_all(0.5, 0.25, false, true)
	assert_eq(Options.save(), OK)
	DirAccess.rename_absolute(FILE, FILE + ".tmp")
	_set_all(1.0, 1.0, true, false)
	Options.keep(FILE)
	assert_almost_eq(Options.volume(Options.MASTER), 0.5, 0.001)
	assert_true(GameWindow.fullscreen)


# REGRESSÃO — second review of #227: a file that is there and could not be read was
# written over with the game's own values.
func test_a_file_that_was_refused_goes_aside_before_another_is_written() -> void:
	_write("not read today".to_utf8_buffer())
	Options.keep(FILE)
	assert_eq(Options.save(), OK)
	assert_eq(Options.save(), OK)
	assert_eq(FileAccess.get_file_as_string(FILE + ".refused"), "not read today")
	assert_false(Options.read(FILE).is_empty())


func test_no_file_leaves_the_game_as_it_ships() -> void:
	Options.keep(FILE)
	_assert_as_it_ships("no file")


func test_a_broken_file_or_one_of_another_version_leaves_the_game_as_it_ships() -> void:
	var good := '"volume": 0.1, "music": 0.1, "tremble": false, "fullscreen": true}'
	var broken := {
		"empty": "",
		"cut short": '{"version": 1, "volume": 0.1',
		"no object": "[1, 2]",
		"no version": "{" + good,
		"an older version": '{"version": 0, ' + good,
		"a newer version": '{"version": 99, ' + good,
		"a version of another type": '{"version": "1", ' + good,
		"too large": '{"version": 1, "pad": "%s", ' % "x".repeat(Options.MAX_BYTES) + good,
	}
	for name: String in broken:
		_write(String(broken[name]).to_utf8_buffer())
		Options.keep(FILE)
		_assert_as_it_ships(name)
	_write(PackedByteArray([0, 255, 254, 7, 0, 200, 123]))
	Options.keep(FILE)
	_assert_as_it_ships("bytes that are no text")


# Every value of these has the wrong type or is out of the slider's reach.
func test_one_bad_value_leaves_only_that_one() -> void:
	for bad: String in ["-1", "2.5", "1e30", "true", '"0.5"', "null", "[]"]:
		_write(('{"version": 1, "volume": %s, "music": 0.5, "tremble": 1, "fullscreen": true}' % bad).to_utf8_buffer())
		Options.keep(FILE)
		assert_almost_eq(Options.volume(Options.MASTER), _volume, 0.001, "volume %s" % bad)
		assert_almost_eq(Options.volume(Options.MUSIC), 0.5, 0.001)
		assert_true(Nerves.trembles)
		assert_true(GameWindow.fullscreen)


# The tests and the capture tools open the game's scenes straight.
func test_nothing_is_written_until_the_start_screen_asks() -> void:
	var existed := FileAccess.file_exists(Options.PATH)
	var before := FileAccess.get_modified_time(Options.PATH) if existed else 0
	var rows := _pause().find_child("Options", true, false) as OptionRows
	(rows.get_node("VolumeSlider") as HSlider).value = 0.5
	rows.write()
	assert_eq(Options.save(), OK, "it tried to write with nowhere to")
	assert_eq(FileAccess.file_exists(Options.PATH), existed)
	assert_eq(FileAccess.get_modified_time(Options.PATH) if existed else 0, before)


func test_the_pause_writes_what_changed_as_it_closes() -> void:
	Options.keep(FILE)
	var pause := _pause()
	pause.open()
	(pause.find_child("VolumeSlider", true, false) as HSlider).value = 0.5
	assert_false(FileAccess.file_exists(FILE), "it writes at every step of the slider")
	pause.close()
	assert_almost_eq(float(Options.read(FILE).get("volume", -1.0)), 0.5, 0.001)


# Closed by the window's own button, with the pause still open.
func test_closing_the_window_writes_what_changed() -> void:
	Options.keep(FILE)
	var pause := _pause()
	pause.open()
	(pause.find_child("MusicSlider", true, false) as HSlider).value = 0.25
	pause.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	assert_almost_eq(float(Options.read(FILE).get("music", -1.0)), 0.25, 0.001)


# REGRESSÃO — second review of #227: what the disk refused counted as written.
func test_what_the_disk_refused_is_tried_again() -> void:
	Options.path = "user://no_such_folder/options.json"
	var pause := _pause()
	pause.open()
	(pause.find_child("VolumeSlider", true, false) as HSlider).value = 0.5
	var rows := pause.find_child("Options", true, false) as OptionRows
	rows._process(OptionRows.WRITE_AFTER)
	assert_true(Options.pending)
	Options.path = FILE
	rows._process(OptionRows.WRITE_AFTER)
	assert_false(FileAccess.file_exists(FILE), "it tries at every moment")
	rows._process(OptionRows.TRY_AGAIN_AFTER)
	assert_almost_eq(float(Options.read(FILE).get("volume", -1.0)), 0.5, 0.001)
	assert_false(Options.pending)


# REGRESSÃO — second review of #227: the key wrote and threw the error away.
func test_the_key_of_the_whole_screen_is_tried_again_too() -> void:
	var window := GameWindow.new()
	add_child_autofree(window)
	var pause := _pause()
	Options.path = "user://no_such_folder/options.json"
	_press(KEY_F11)
	assert_true(Options.pending)
	Options.path = FILE
	(pause.find_child("Options", true, false) as OptionRows)._process(OptionRows.TRY_AGAIN_AFTER)
	assert_eq(Options.read(FILE).get("fullscreen"), true)


# The next scene opens with what is still to be written, not with the older file.
func test_opening_another_screen_does_not_undo_what_was_not_written() -> void:
	Options.path = FILE
	_set_all(0.5, 1.0, true, false)
	assert_eq(Options.save(), OK)
	Options.path = "user://no_such_folder/options.json"
	_set_all(0.75, 1.0, true, false)
	assert_ne(Options.save(), OK)
	Options.keep(FILE)
	assert_almost_eq(Options.volume(Options.MASTER), 0.75, 0.001)


# F11 and Alt+Enter, and never the Enter that presses what has the focus.
func test_the_keys_of_the_whole_screen() -> void:
	Options.keep(FILE)
	var window := GameWindow.new()
	add_child_autofree(window)
	var plaque := Button.new()
	add_child_autofree(plaque)
	plaque.grab_focus()
	watch_signals(plaque)
	_press(KEY_F11)
	assert_true(GameWindow.fullscreen, "F11 did not turn it on")
	assert_eq(Options.read(FILE).get("fullscreen"), true, "F11 was not kept")
	_press(KEY_ENTER, true)
	assert_false(GameWindow.fullscreen, "Alt+Enter did not turn it off")
	assert_signal_not_emitted(plaque, "pressed", "Alt+Enter pressed the plaque in focus")
	_press(KEY_ENTER)
	assert_false(GameWindow.fullscreen, "Enter alone changed the screen")
	assert_signal_emitted(plaque, "pressed")


func test_the_row_of_the_whole_screen_follows_the_key() -> void:
	var window := GameWindow.new()
	add_child_autofree(window)
	var pause := (load(PAUSE_SCENE) as PackedScene).instantiate() as PauseScreen
	pause.window = window
	add_child_autofree(pause)
	pause.open()
	var button := pause.find_child("FullscreenButton", true, false) as Button
	assert_eq(button.text, "ui.pause.off")
	button.pressed.emit()
	assert_true(GameWindow.fullscreen)
	assert_eq(button.text, "ui.pause.on")
	_press(KEY_F11)
	assert_eq(button.text, "ui.pause.off", "the row says what the key already changed")


# Whole numbers wherever they fill enough of the screen; a fraction on the small ones.
func test_how_much_the_picture_grows_on_each_screen() -> void:
	for whole: Vector2i in [Vector2i(960, 540), Vector2i(1440, 810), Vector2i(1600, 900), Vector2i(1440, 900),
			Vector2i(1680, 1050), Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2560, 1080), Vector2i(2560, 1440),
			Vector2i(2560, 1600), Vector2i(3440, 1440), Vector2i(3840, 2160)]:
		assert_true(GameWindow.whole_numbers_serve(whole), "%s" % whole)
	for small: Vector2i in [Vector2i(1366, 768), Vector2i(1280, 720), Vector2i(1280, 800)]:
		assert_false(GameWindow.whole_numbers_serve(small), "%s" % small)


func test_the_window_opens_inside_its_screen() -> void:
	assert_eq(GameWindow.windowed_size(Vector2i(1920, 1032)), Vector2i(1440, 810))
	assert_eq(GameWindow.windowed_size(Vector2i(1366, 728)), Vector2i(960, 540))
	assert_eq(GameWindow.windowed_size(Vector2i(1450, 830)), Vector2i(960, 540), "its frame is off the screen")
	assert_eq(GameWindow.windowed_size(Vector2i(3840, 2112)), Vector2i(1440, 810))
	assert_eq(GameWindow.windowed_size(Vector2i(400, 200)), Vector2i(480, 270))


# The names, the controls and the values each start at the same column, and all of
# the pause is on the screen, in both languages and on both devices.
func test_the_pause_is_aligned_and_whole_on_the_screen() -> void:
	RunKeeper.path = "user://test_never_written.save"
	var locale := TranslationServer.get_locale()
	var pause := _pause()
	pause.open()
	for language: String in ["pt_BR", "en"]:
		TranslationServer.set_locale(language)
		for device: InputPrompts.Device in [InputPrompts.Device.KEYBOARD, InputPrompts.Device.PAD]:
			InputPrompts.device = device
			get_tree().call_group(InputPrompts.GROUP, InputPrompts.DEVICE_CHANGED)
			await _frames(3)
			var where := "%s, %d" % [language, device]
			for control: Node in pause.get_node("Screen/Center").find_children("*", "Control", true, false):
				if (control as Control).is_visible_in_tree():
					assert_true(GRID.encloses((control as Control).get_global_rect()), "%s is off the screen (%s): %s" % [control.name, where, (control as Control).get_global_rect()])
			_assert_same_column(pause, ["VolumeLabel", "MusicLabel", "TrembleLabel", "FullscreenLabel"], where)
			_assert_same_column(pause, ["VolumeSlider", "MusicSlider", "TrembleButton", "FullscreenButton"], where)
	TranslationServer.set_locale(locale)
	InputPrompts.device = InputPrompts.Device.KEYBOARD


# A controller has no ui_accept here: A is interact.
func test_a_controller_works_every_row_of_the_pause() -> void:
	RunKeeper.path = "user://test_never_written.save"
	var pause := _pause()
	pause.open()
	await _frames(2)
	var reached: Array[String] = []
	for row: int in 4:
		reached.append(String(get_viewport().gui_get_focus_owner().name))
		_pad(JOY_BUTTON_DPAD_DOWN)
	assert_eq(reached, ["VolumeSlider", "MusicSlider", "TrembleButton", "FullscreenButton"] as Array[String])
	(pause.find_child("TrembleButton", true, false) as Button).grab_focus()
	_pad(JOY_BUTTON_A)
	assert_false(Nerves.trembles, "A did not press the plaque in focus")
	var slider := pause.find_child("VolumeSlider", true, false) as HSlider
	slider.grab_focus()
	var was := slider.value
	_pad(JOY_BUTTON_DPAD_LEFT)
	assert_lt(slider.value, was, "left did not turn it down")
	(pause.find_child("ResumeButton", true, false) as Button).grab_focus()
	_pad(JOY_BUTTON_A)
	assert_false(pause.visible, "A on Continue did not give the game back")


func _assert_same_column(pause: Node, names: Array[String], where: String) -> void:
	var first := (pause.find_child(names[0], true, false) as Control).global_position.x
	for name: String in names:
		assert_eq((pause.find_child(name, true, false) as Control).global_position.x, first, "%s is out of its column (%s)" % [name, where])


func _assert_as_it_ships(why: String) -> void:
	assert_almost_eq(Options.volume(Options.MASTER), _volume, 0.001, why)
	assert_almost_eq(Options.volume(Options.MUSIC), _music, 0.001, why)
	assert_true(Nerves.trembles, why)
	assert_false(GameWindow.fullscreen, why)


func _set_all(volume: float, music: float, tremble: bool, fullscreen: bool) -> void:
	Options.set_volume(Options.MASTER, volume)
	Options.set_volume(Options.MUSIC, music)
	Nerves.trembles = tremble
	GameWindow.fullscreen = fullscreen


func _pause() -> PauseScreen:
	var pause := (load(PAUSE_SCENE) as PackedScene).instantiate() as PauseScreen
	add_child_autofree(pause)
	return pause


# The tree is paused with the pause open, and GUT's own waits with it.
func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _press(key: Key, alt := false) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.alt_pressed = alt
		event.pressed = pressed
		get_viewport().push_input(event)


func _pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		# Through Input, which is where a slider reads a controller from.
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _write(bytes: PackedByteArray) -> void:
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _erase() -> void:
	assert_eq(SafeFile.erase(FILE), OK)
