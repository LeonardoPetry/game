# The start screen and the run it keeps (card #227): go on with the one that was
# kept, begin another only after asking, and the run written as it is played. The
# files are the test's own, never the player's.
#
# The tree is never left paused at the end of a test: GUT runs inside it.
extends GutTest

const START_SCENE := "res://game/flow/start.tscn"
const MAIN_SCENE := "res://game/main.tscn"
const SAVE := "user://test_start.save"
const OPTIONS := "user://test_start_options.json"
const SEED := 20261227
const GRID := Rect2(0, 0, 480, 270)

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
	_erase()


func after_each() -> void:
	get_tree().paused = false
	get_tree().auto_accept_quit = true
	Options.path = ""
	Options.pending = false
	RunKeeper.path = ""
	OneGame.let_go()
	InputPrompts.device = InputPrompts.Device.KEYBOARD
	_erase()


func test_with_nothing_kept_there_is_only_a_new_run() -> void:
	Game.start_run(SEED)
	var start := _start()
	assert_false(_button(start, "ContinueButton").visible)
	assert_false(_label(start, "Unreadable").visible)
	assert_eq(get_viewport().gui_get_focus_owner(), _button(start, "NewButton"))
	_button(start, "NewButton").pressed.emit()
	assert_false((start.get_node("%Confirm") as Control).visible, "it asked with nothing to lose")
	assert_true(_label(start, "Loading").visible)
	assert_null(Game.rules, "the main scene would go on with the last run instead of beginning one")


# REGRESSÃO — the rain follows the day of the run, and here there is none: the screen went
# silent, or kept the rain of the run just left (#227, #228).
func test_it_rains_on_the_start_screen_whatever_the_run_left() -> void:
	Game.rules = null
	assert_true((_start().get_node("Ambience/Rain") as AudioStreamPlayer).playing)


func test_going_on_takes_the_run_that_was_kept() -> void:
	_keep_a_run()
	Game.start_run(SEED + 1)
	var start := _start()
	assert_eq(get_viewport().gui_get_focus_owner(), _button(start, "ContinueButton"))
	_button(start, "ContinueButton").pressed.emit()
	assert_eq(Game.rules.state.run_seed, SEED)
	assert_eq(Game.rules.state.region, &"region.feira")
	watch_signals(Game)
	assert_true(Game.submit(LightLantern.new()) or Game.submit(PutOutLantern.new()))
	assert_signal_emitted(Game, "state_changed", "the run taken does not speak through Game")


func test_beginning_another_over_one_kept_asks_first() -> void:
	_keep_a_run()
	Game.start_run(SEED + 1)
	var start := _start()
	_button(start, "NewButton").pressed.emit()
	assert_true((start.get_node("%Confirm") as Control).visible)
	assert_eq(get_viewport().gui_get_focus_owner(), _button(start, "NoButton"), "the focus starts on erasing")
	assert_not_null(Game.rules, "it began before the answer")
	_button(start, "NoButton").pressed.emit()
	assert_false((start.get_node("%Confirm") as Control).visible)
	assert_true((start.get_node("%Menu") as Control).visible)
	assert_not_null(RunSave.read(SAVE), "saying no lost the run")
	_button(start, "NewButton").pressed.emit()
	_button(start, "YesButton").pressed.emit()
	assert_null(Game.rules)


func test_esc_answers_no() -> void:
	_keep_a_run()
	var start := _start()
	_button(start, "NewButton").pressed.emit()
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	start._unhandled_input(esc)
	assert_false((start.get_node("%Confirm") as Control).visible)
	assert_true((start.get_node("%Menu") as Control).visible)


# core/save/run_save.gd: a damaged save is never replaced without the player knowing.
func test_a_save_that_cannot_be_read_is_told_and_asked_about() -> void:
	for text: String in ["", "not a save", '{"save_version": 999, "run": {}}', '{"save_version": 25, "run": {}}']:
		var file := FileAccess.open(SAVE, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		var start := _start()
		assert_false(_button(start, "ContinueButton").visible, text)
		assert_true(_label(start, "Unreadable").visible, text)
		_button(start, "NewButton").pressed.emit()
		assert_true((start.get_node("%Confirm") as Control).visible, text)
		assert_eq(FileAccess.get_file_as_string(SAVE), text)
		start.free()


# A on a controller is interact, and the project's ui_accept has no button of it.
func test_a_controller_presses_the_plaque_in_focus() -> void:
	_keep_a_run()
	var start := _start()
	_button(start, "NewButton").grab_focus()
	var press := InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_A
	press.pressed = true
	get_viewport().push_input(press)
	assert_true((start.get_node("%Confirm") as Control).visible)


func test_the_screen_shows_only_the_volume_and_the_whole_screen_inside_the_grid() -> void:
	_keep_a_run()
	var start := _start()
	await wait_process_frames(2)
	var rows := start.get_node("%Options") as OptionRows
	for name: String in ["VolumeLabel", "VolumeSlider", "FullscreenLabel", "FullscreenButton"]:
		assert_true((rows.find_child(name) as Control).visible, name)
	for name: String in ["MusicLabel", "MusicSlider", "MusicValue", "TrembleLabel", "TrembleButton"]:
		assert_false((rows.find_child(name) as Control).visible, name)
	for control: Node in start.get_node("%Menu").find_children("*", "Control", true, false):
		if (control as Control).is_visible_in_tree():
			assert_true(GRID.encloses((control as Control).get_global_rect()), "%s is off the screen" % control.name)


# Another front draws it: the screen stands with it and without it.
func test_the_background_is_there_only_if_the_file_is() -> void:
	var start := _start()
	assert_eq((start.get_node("%Background") as TextureRect).texture != null, ResourceLoader.exists(StartScreen.BACKGROUND))


func test_the_run_is_written_as_it_is_played_and_as_the_window_closes() -> void:
	RunKeeper.keep(SAVE)
	Game.start_run(SEED)
	var keeper := _keeper()
	keeper._process(0.1)
	assert_eq(RunSave.read(SAVE).region, &"", "a run just begun was not written")
	Game.submit(EnterRegion.new(&"region.feira"))
	keeper._process(0.1)
	assert_eq(RunSave.read(SAVE).region, &"", "it writes at every change")
	keeper._process(RunKeeper.EVERY)
	assert_eq(RunSave.read(SAVE).region, &"region.feira")
	Game.submit(PassTime.new(7))
	keeper.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	assert_eq(RunSave.read(SAVE).time_of_day, Game.rules.state.time_of_day, "closing the window lost the time")


func test_a_run_that_ended_leaves_no_file() -> void:
	Game.content = OldRing.content()
	RunKeeper.keep(SAVE)
	Game.start_run(SEED)
	var keeper := _keeper()
	keeper._process(0.1)
	assert_true(FileAccess.file_exists(SAVE))
	DirAccess.copy_absolute(SAVE, SAVE + ".tmp")
	_end_the_run()
	keeper._process(0.1)
	assert_false(RunSave.exists(SAVE), "it would be offered again")


# REGRESSÃO — review of #227: PassTime says nothing while nothing seen changes
# (docs/arquitetura.md, section 2), and the run goes on all the same.
func test_the_time_that_passes_unsaid_is_written_too() -> void:
	RunKeeper.keep(SAVE)
	Game.start_run(SEED)
	Game.submit(EnterRegion.new(&"region.feira"))
	var keeper := _keeper()
	keeper._process(0.1)
	watch_signals(Game)
	assert_true(Game.submit(PassTime.new(1)))
	assert_signal_not_emitted(Game, "state_changed")
	keeper._process(RunKeeper.EVERY)
	assert_eq(RunSave.read(SAVE).time_of_day, Game.rules.state.time_of_day)


# With nothing new, the disk is left alone.
func test_a_run_standing_still_is_not_written_again() -> void:
	RunKeeper.keep(SAVE)
	Game.start_run(SEED)
	var keeper := _keeper()
	keeper._process(0.1)
	RunSave.erase(SAVE)
	keeper._process(RunKeeper.EVERY)
	assert_false(RunSave.exists(SAVE))


# REGRESSÃO — review of #227.
func test_what_could_not_be_written_is_tried_again_and_not_at_every_frame() -> void:
	RunKeeper.keep("user://no_such_folder/run.save")
	Game.start_run(SEED)
	var keeper := _keeper()
	keeper._process(0.1)
	RunKeeper.path = SAVE
	keeper._process(0.1)
	assert_false(RunSave.exists(SAVE), "it tries at every frame")
	keeper._process(RunKeeper.EVERY)
	assert_true(RunSave.exists(SAVE), "it never tried again")


# REGRESSÃO — review of #227.
func test_what_could_not_be_erased_is_tried_again() -> void:
	if OS.get_name() != "Windows":
		pending("only Windows refuses to erase a file somebody holds open")
		return
	RunKeeper.keep(SAVE)
	Game.start_run(SEED)
	var keeper := _keeper()
	keeper._process(0.1)
	var held := FileAccess.open(SAVE, FileAccess.READ)
	_end_the_run()
	keeper._process(0.1)
	assert_true(RunSave.exists(SAVE))
	held.close()
	keeper._process(0.1)
	assert_true(RunSave.exists(SAVE), "it tries at every frame")
	keeper._process(RunKeeper.EVERY)
	assert_false(RunSave.exists(SAVE))


# REGRESSÃO — review of #227: nobody sees the pause under the last page, which has to
# say it itself; and the start screen does not offer the run that ended.
func test_the_last_page_says_the_run_could_not_be_erased() -> void:
	if OS.get_name() != "Windows":
		pending("only Windows refuses to erase a file somebody holds open")
		return
	_keep_a_run()
	RunKeeper.keep(SAVE)
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	var held := FileAccess.open(SAVE, FileAccess.READ)
	_end_the_run()
	var page := main.get_node("Morning") as MorningScreen
	assert_true(page.visible)
	var leave := page.get_node("%LeaveButton") as Button
	assert_eq(leave.text, "ui.morning.leave")
	leave.pressed.emit()
	assert_eq(leave.text, "ui.morning.leave_anyway")
	var locale := TranslationServer.get_locale()
	for language: String in ["pt_BR", "en"]:
		TranslationServer.set_locale(language)
		await get_tree().process_frame
		await get_tree().process_frame
		for button: String in ["%LeaveButton", "%AgainButton"]:
			var plank := (page.get_node(button) as Button).get_global_rect()
			assert_true(GRID.encloses(plank), "%s off the screen in %s: %s" % [button, language, plank])
	TranslationServer.set_locale(locale)
	assert_ne((main.get_node("Pause").find_child("LeaveButton", true, false) as Button).text, "ui.pause.leave_anyway")
	get_tree().paused = false
	main.free()
	var start := _start()
	assert_false(_button(start, "ContinueButton").visible, "it offers the run that ended")
	assert_false(_label(start, "Unreadable").visible)
	held.close()
	start.free()
	_start()
	assert_false(RunSave.exists(SAVE))


# REGRESSÃO — review of #227: the first game holds the file; the second is this one.
func test_with_the_game_already_open_the_second_neither_plays_nor_writes() -> void:
	if OS.get_name() != "Windows":
		pending("only Windows refuses to erase a file somebody holds open")
		return
	_keep_a_run()
	var other := FileAccess.open(SAVE + OneGame.BESIDE, FileAccess.WRITE)
	Game.leave_run()
	var start := _start()
	await wait_process_frames(2)
	assert_true(_label(start, "AlreadyOpen").visible)
	for control: Node in start.get_node("%Menu").find_children("*", "Control", true, false):
		if (control as Control).is_visible_in_tree():
			assert_true(GRID.encloses((control as Control).get_global_rect()), "%s is off the screen" % control.name)
	for name: String in ["ContinueButton", "NewButton"]:
		_button(start, name).pressed.emit()
		assert_null(Game.rules, name)
		assert_false(_label(start, "Loading").visible, name)
		assert_false((start.get_node("%Confirm") as Control).visible, name)
	assert_false(RunKeeper.keeps())
	assert_eq(Options.path, "")
	other.close()
	_button(start, "ContinueButton").pressed.emit()
	assert_not_null(Game.rules, "the other closed, and this one still refuses")
	assert_true(RunKeeper.keeps())
	assert_eq(Options.path, OPTIONS)


# REGRESSÃO — second review of #227: the other window ended the run, and this one lost the
# plaque that had the focus: the keyboard and the controller had nothing to press.
func test_a_run_gone_in_the_other_window_leaves_the_focus_on_something() -> void:
	if OS.get_name() != "Windows":
		pending("only Windows refuses to erase a file somebody holds open")
		return
	_keep_a_run()
	var other := FileAccess.open(SAVE + OneGame.BESIDE, FileAccess.WRITE)
	var start := _start()
	assert_eq(get_viewport().gui_get_focus_owner(), _button(start, "ContinueButton"))
	assert_eq(RunSave.erase(SAVE), OK)
	_button(start, "ContinueButton").pressed.emit()
	assert_false(_button(start, "ContinueButton").visible)
	assert_true(_label(start, "AlreadyOpen").visible)
	assert_eq(get_viewport().gui_get_focus_owner(), _button(start, "NewButton"))
	other.close()


# REGRESSÃO — review of #227: the run may have gone on in another window since this screen opened.
func test_going_on_reads_the_run_again() -> void:
	_keep_a_run()
	var start := _start()
	Game.start_run(SEED + 1)
	assert_eq(RunSave.write(Game.rules.state, SAVE), OK)
	_button(start, "ContinueButton").pressed.emit()
	assert_eq(Game.rules.state.run_seed, SEED + 1)


# REGRESSÃO — review of #227.
func test_going_on_with_a_run_erased_since_stays_on_the_menu() -> void:
	_keep_a_run()
	var start := _start()
	Game.leave_run()
	assert_eq(RunSave.erase(SAVE), OK)
	_button(start, "ContinueButton").pressed.emit()
	assert_null(Game.rules)
	assert_false(_label(start, "Loading").visible)
	assert_false(_button(start, "ContinueButton").visible)
	assert_eq(get_viewport().gui_get_focus_owner(), _button(start, "NewButton"))


# REGRESSÃO — review of #227: what waits for an answer opens with the run, over a cabin
# that must know it is covered, or the cursor stays caught. Whom to point at is in
# test_point_out.gd.
func test_a_run_kept_on_the_carriages_choice_opens_with_the_cursor_free() -> void:
	Game.start_run(SEED)
	for trip: int in 2:
		assert_true(Game.submit(EnterRegion.new(&"region.feira")))
		assert_true(Game.submit(ReturnToRefuge.new()))
		if trip == 0:
			assert_true(Game.submit(FeedCarriage.new("1", "keepsake")))
	assert_not_null(Game.rules.hunger)
	var main := await _main_going_on()
	assert_true((main.get_node("Interface/Hunger") as Control).visible)
	_assert_covered(main)
	assert_true((main.get_node("WorldView/World/Carriage/Cabin/Mouth") as HungryMouth).asking)


func test_a_run_kept_on_the_full_hold_opens_with_the_cursor_free() -> void:
	Game.start_run(SEED)
	Game.submit(EnterRegion.new(&"region.feira"))
	var item := {"find": "find.food", "stop": "stop.feira.camp", "owner": ""}
	Game.rules.state.cargo.append(item)
	Game.rules.state.incoming = item.duplicate()
	var main := await _main_going_on()
	assert_true((main.get_node("Interface/Cargo") as Control).visible)
	_assert_covered(main)


# As the tests and the capture tools open it.
func test_the_main_scene_opened_straight_writes_nothing_and_offers_no_way_back() -> void:
	var existed := FileAccess.file_exists(RunSave.PATH)
	Game.start_run(SEED)
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	(main.get_node("RunKeeper") as RunKeeper).write()
	assert_eq(FileAccess.file_exists(RunSave.PATH), existed)
	var pause := main.get_node("Pause") as PauseScreen
	pause.open()
	assert_false((pause.find_child("LeaveButton", true, false) as Button).visible)
	pause.close()


# REGRESSÃO — review of #227: opened again, the pause left without the run and said nothing.
func test_leaving_by_the_pause_keeps_the_run_or_says_it_could_not() -> void:
	RunKeeper.keep(SAVE)
	Game.start_run(SEED)
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	var pause := main.get_node("Pause") as PauseScreen
	pause.open()
	var leave := pause.find_child("LeaveButton", true, false) as Button
	assert_true(leave.visible)
	leave.pressed.emit()
	assert_eq(RunSave.read(SAVE).run_seed, SEED)
	assert_eq(leave.text, "ui.pause.leave")
	RunKeeper.path = "user://no_such_folder/run.save"
	leave.pressed.emit()
	assert_eq(leave.text, "ui.pause.leave_anyway")
	pause.close()
	# The plaque offers to keep it again, and must not leave without telling.
	pause.open()
	assert_eq(leave.text, "ui.pause.leave")
	leave.pressed.emit()
	assert_eq(leave.text, "ui.pause.leave_anyway", "it left without a word")
	pause.close()


# REGRESSÃO — second review of #227: the second press of a double click left without the
# run, before anybody could read what the plaque had just said.
func test_the_second_press_of_a_double_click_does_not_leave_without_the_run() -> void:
	RunKeeper.keep("user://no_such_folder/run.save")
	Game.start_run(SEED)
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	var pause := main.get_node("Pause") as PauseScreen
	pause.open()
	var page := main.get_node("Morning") as MorningScreen
	watch_signals(pause)
	watch_signals(page)
	for screen: Array in [[pause, pause.find_child("LeaveButton", true, false)], [page, page.get_node("%LeaveButton")]]:
		var leave := screen[1] as Button
		if screen[0] == page:
			page.tell_not_erased()
		else:
			leave.pressed.emit()
			assert_signal_emit_count(pause, "leave_asked", 1)
		var said := leave.text
		leave.pressed.emit()
		leave.pressed.emit()
		assert_ne(get_signal_parameters(screen[0], "leave_asked"), [true], "it left with nothing read")
		assert_eq(leave.text, said)
		_let_it_be_read()
		leave.pressed.emit()
		assert_signal_emitted_with_parameters(screen[0], "leave_asked", [true])


# REGRESSÃO — second review of #227: the last scene plays for up to 10 s after the run
# ended, and the pause over it promised to keep a run there is no more.
func test_the_pause_over_a_run_that_ended_does_not_offer_to_keep_it() -> void:
	RunKeeper.keep(SAVE)
	Game.start_run(SEED)
	var pause := (load("res://game/ui/pause.tscn") as PackedScene).instantiate() as PauseScreen
	add_child_autofree(pause)
	_end_the_run()
	pause.open()
	var leave := pause.find_child("LeaveButton", true, false) as Button
	assert_eq(leave.text, "ui.morning.leave")
	pause.tell_not_kept()
	assert_eq(leave.text, "ui.morning.leave_anyway")
	var controls := pause.find_child("Controls", true, false) as Control
	var locale := TranslationServer.get_locale()
	for language: String in ["pt_BR", "en"]:
		TranslationServer.set_locale(language)
		await get_tree().process_frame
		await get_tree().process_frame
		assert_true(GRID.encloses(leave.get_global_rect()), "%s: %s" % [language, leave.get_global_rect()])
		assert_true(GRID.encloses(controls.get_global_rect()), "%s: %s" % [language, controls.get_global_rect()])
		assert_false(leave.get_global_rect().intersects(controls.get_global_rect()), language)
	TranslationServer.set_locale(locale)
	Game.start_run(SEED)
	pause.close()
	pause.open()
	assert_eq(leave.text, "ui.pause.leave")


# REGRESSÃO — second review of #227: the window's own X lost the run without a word when
# the disk refused it.
func test_closing_the_window_with_the_run_not_kept_says_so_once() -> void:
	RunKeeper.keep("user://no_such_folder/run.save")
	Game.start_run(SEED)
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	var pause := main.get_node("Pause") as PauseScreen
	var leave := pause.find_child("LeaveButton", true, false) as Button
	_ask_to_close(main)
	assert_false(get_tree().auto_accept_quit, "it closes with the run lost")
	assert_true(pause.visible)
	assert_eq(leave.text, "ui.pause.leave_anyway")
	assert_eq(get_viewport().gui_get_focus_owner(), leave)
	# Alt+F4 held down repeats.
	_ask_to_close(main)
	assert_false(get_tree().auto_accept_quit)
	_let_it_be_read()
	_ask_to_close(main)
	assert_true(get_tree().auto_accept_quit, "the game cannot be closed")


func test_going_back_to_the_game_asks_again_and_a_run_kept_closes_at_once() -> void:
	RunKeeper.keep("user://no_such_folder/run.save")
	Game.start_run(SEED)
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	var pause := main.get_node("Pause") as PauseScreen
	_ask_to_close(main)
	_let_it_be_read()
	pause.close()
	_ask_to_close(main)
	assert_false(get_tree().auto_accept_quit, "played on since, and lost without a word")
	assert_true(pause.visible)
	RunKeeper.path = SAVE
	_ask_to_close(main)
	assert_true(get_tree().auto_accept_quit)
	assert_true(RunSave.exists(SAVE))
	RunKeeper.path = "user://no_such_folder/run.save"
	pause.close()
	_ask_to_close(main)
	assert_false(get_tree().auto_accept_quit)
	main.free()
	assert_true(get_tree().auto_accept_quit, "the start screen could not be closed")


# The page has the screen, and the pause does not open over it.
func test_closing_the_window_on_the_last_page_says_it_there() -> void:
	if OS.get_name() != "Windows":
		pending("only Windows refuses to erase a file somebody holds open")
		return
	_keep_a_run()
	RunKeeper.keep(SAVE)
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	var held := FileAccess.open(SAVE, FileAccess.READ)
	_end_the_run()
	_ask_to_close(main)
	assert_false(get_tree().auto_accept_quit)
	assert_false((main.get_node("Pause") as PauseScreen).visible)
	assert_eq((main.get_node("Morning/%LeaveButton") as Button).text, "ui.morning.leave_anyway")
	_let_it_be_read()
	_ask_to_close(main)
	assert_true(get_tree().auto_accept_quit)
	held.close()


# As the engine does with the X and Alt+F4, but for the closing, which reads
# auto_accept_quit right after.
func _ask_to_close(main: Node) -> void:
	main.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)


func _let_it_be_read() -> void:
	OS.delay_msec(int(RunKeeper.GUARD_SECONDS * 1000.0) + 10)


# REGRESSÃO — review of #227: leaving takes the whole scene out of the tree within the
# press.
func test_a_controller_leaves_by_the_pause_with_no_error() -> void:
	RunKeeper.keep(SAVE)
	Game.start_run(SEED)
	var pause := (load("res://game/ui/pause.tscn") as PackedScene).instantiate() as PauseScreen
	add_child_autofree(pause)
	pause.open()
	pause.leave_asked.connect(func(_anyway: bool) -> void: remove_child(pause))
	(pause.find_child("LeaveButton", true, false) as Button).grab_focus()
	var press := InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_A
	press.pressed = true
	get_viewport().push_input(press)
	assert_false(pause.is_inside_tree(), "the press did not leave")
	assert_true(get_viewport().is_input_handled())


func _main_going_on() -> Node:
	assert_eq(RunSave.write(Game.rules.state, SAVE), OK)
	Game.leave_run()
	_button(_start(), "ContinueButton").pressed.emit()
	assert_not_null(Game.rules, "the run was not taken")
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	(main.get_node("Posts") as CabinPosts).drives_mouse = false
	add_child_autofree(main)
	await wait_process_frames(3)
	return main


func _assert_covered(main: Node) -> void:
	var posts := main.get_node("Posts") as CabinPosts
	assert_true(posts.covered)
	assert_true(posts.walker.covered)
	assert_eq(posts.mouse_mode_wanted(), Input.MOUSE_MODE_VISIBLE)
	assert_false((main.get_node("Interface/Door") as Control).visible)


func _end_the_run() -> void:
	Game.rules.state.facts.record(FactTypes.RUN_ENDED, 1, {"ending": FactTypes.LAST_NIGHT})
	assert_true(Game.rules.run_ended())
	Game.state_changed.emit()


func _keep_a_run() -> void:
	Game.start_run(SEED)
	Game.submit(EnterRegion.new(&"region.feira"))
	assert_eq(RunSave.write(Game.rules.state, SAVE), OK)


func _start() -> StartScreen:
	var start := (load(START_SCENE) as PackedScene).instantiate() as StartScreen
	start.options_path = OPTIONS
	start.save_path = SAVE
	add_child_autofree(start)
	return start


func _keeper() -> RunKeeper:
	var keeper := RunKeeper.new()
	add_child_autofree(keeper)
	return keeper


func _button(start: Node, name: String) -> Button:
	return start.get_node("%" + name) as Button


func _label(start: Node, name: String) -> Label:
	return start.get_node("%" + name) as Label


func _erase() -> void:
	for file: String in [SAVE, OPTIONS]:
		assert_eq(SafeFile.erase(file), OK)
