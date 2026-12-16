# The foundation thread of card #34, end to end: the test visitor from content/
# shows up in the raw door scene, each choice goes to the core as a command and
# becomes a fact, the test rule fires when the carriage returns, and the run
# saves and comes back the same.
#
# The catalog is built from the two test files, the door's tells and actions
# and the balance (content/door/ and content/balance/, which hold no visitor), so a visitor added to the
# real content (which knocks first if its id sorts first) does not break these
# tests. The Game autoload is shared by every test file, so its catalog and run
# are put back after this file.
extends GutTest

const DOOR_SCENE := "res://game/door/door.tscn"
const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261214
const TEST_VISITOR := &"visitor.test_knocker"
const TEST_RULE := &"rule.test.opened_and_returned"
const INVESTIGATION_BUTTONS: Array[String] = ["GapButton", "LanternButton"]
const DOOR_CONTENT: Array[String] = ["res://content/door", "res://content/balance"]
const TEST_FILES: Array[String] = [
	"res://content/test/visitor_test_knocker.tres",
	"res://content/test/rule_test_opened_and_returned.tres",
]

var _door: Control
var _saved_content: ContentDB
var _saved_rules: RunRules


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules


func before_each() -> void:
	var defs: Array[Resource] = []
	for path: String in TEST_FILES:
		defs.append(load(path))
	for folder: String in DOOR_CONTENT:
		for file: String in ResourceLoader.list_directory(folder):
			defs.append(load(folder.path_join(file)))
	Game.content = ContentDB.from_defs(defs, load("res://i18n/pt_BR.po") as Translation)
	assert_eq(Game.content.errors, PackedStringArray())
	Game.start_run(SEED)
	_door = _new_door()


func test_the_test_visitor_knocks_in_portuguese() -> void:
	var previous := TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	assert_eq(_shown("VisitorName"), "Visitante de teste")
	assert_eq(_shown("Greeting"), "Abra, por favor. Está frio aqui fora.")
	TranslationServer.set_locale(previous)
	for button: String in ["OpenButton", "HoldButton", "IgnoreButton", "ReturnButton"]:
		assert_false(_button(button).disabled, "%s is disabled" % button)


func test_opening_records_the_fact_and_empties_the_door() -> void:
	_button("OpenButton").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_OPENED, {"visitor": TEST_VISITOR}), 1)
	assert_eq(_label("VisitorName").text, "ui.door.nobody")
	assert_eq(_label("Greeting").text, "")
	assert_true(_button("OpenButton").disabled)
	for button: String in INVESTIGATION_BUTTONS:
		assert_true(_button(button).disabled, "%s is enabled with nobody at the door" % button)


# The stand-in buttons of card #42 until the door's signs (#45): each sends its
# investigation for the visitor on screen, which the cabin then shows.
func test_the_gap_and_lantern_buttons_investigate_the_visitor_at_the_door() -> void:
	_button("GapButton").pressed.emit()
	_button("LanternButton").pressed.emit()
	var facts := Game.rules.state.facts
	assert_eq(facts.count(FactTypes.INVESTIGATED, {"visitor": TEST_VISITOR, "action": &"investigation.door_gap"}), 1)
	assert_eq(facts.count(FactTypes.INVESTIGATED, {"visitor": TEST_VISITOR, "action": &"investigation.lantern"}), 1)


# REGRESSÃO — review of #42, finding 3: the gap stayed offered once open, and
# each press paid patience again with nothing new on screen.
func test_an_investigation_already_showing_is_not_offered_again() -> void:
	_button("GapButton").pressed.emit()
	assert_true(_button("GapButton").disabled, "the open gap is offered again")
	assert_false(_button("LanternButton").disabled)
	_button("GapButton").pressed.emit()
	var gap := {"visitor": TEST_VISITOR, "action": &"investigation.door_gap"}
	assert_eq(Game.rules.state.facts.count(FactTypes.INVESTIGATED, gap), 1)


func test_the_lantern_button_answers_the_lantern_action() -> void:
	var events := _button("LanternButton").shortcut.events
	assert_eq(events.size(), 1)
	assert_eq((events[0] as InputEventAction).action, &"lantern")


func test_holding_records_the_fact_and_sends_the_visitor_away() -> void:
	_button("HoldButton").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_HELD, {"visitor": TEST_VISITOR}), 1)
	assert_eq(_label("VisitorName").text, "ui.door.nobody")


func test_ignoring_records_the_fact() -> void:
	_button("IgnoreButton").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.VISITOR_IGNORED, {"visitor": TEST_VISITOR}), 1)


func test_the_test_rule_fires_on_the_way_back_to_the_refuge() -> void:
	_button("OpenButton").pressed.emit()
	_button("ReturnButton").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.RULE_FIRED, {"rule": TEST_RULE}), 1)


func test_the_test_rule_stays_quiet_when_the_door_stayed_shut() -> void:
	_button("HoldButton").pressed.emit()
	_button("ReturnButton").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.RULE_FIRED), 0)


func test_the_played_run_saves_and_comes_back_the_same() -> void:
	_button("OpenButton").pressed.emit()
	_button("ReturnButton").pressed.emit()
	var back := RunSave.from_text(RunSave.to_text(Game.rules.state))
	assert_not_null(back)
	assert_eq(back.to_dict(), Game.rules.state.to_dict())


# Hidden state stays hidden (section 2): nothing on the door, translated, shows
# the nature.
func test_the_screen_never_shows_the_nature() -> void:
	var shown := _all_text(_door)
	for nature: String in [VisitorInstance.HUMAN, VisitorInstance.IMPOSTOR, "humano", "impostor"]:
		assert_false(shown.containsn(nature), "the door shows %s" % nature)


# REGRESSÃO — review of #34, block 2, finding 1: with no run the buttons stayed
# enabled and a click called the core on null.
func test_without_a_run_the_door_offers_nothing() -> void:
	Game.rules = null
	var door := _new_door()
	for button: String in ["OpenButton", "HoldButton", "IgnoreButton", "ReturnButton"] + INVESTIGATION_BUTTONS:
		assert_true(_button(button, door).disabled, "%s is enabled with no run" % button)
		_button(button, door).pressed.emit()
	assert_null(Game.rules)


# REGRESSÃO — review of #34, block 2, finding 2: nothing took focus, so a
# controller could not reach Ignore or Return (section 11).
func test_a_button_has_focus_so_a_controller_reaches_every_choice() -> void:
	await wait_process_frames(1)
	assert_true(_door.get_viewport().gui_get_focus_owner() is Button, "no button has focus")
	_button("OpenButton").pressed.emit()
	await wait_process_frames(1)
	var focused := _door.get_viewport().gui_get_focus_owner() as Button
	assert_not_null(focused, "focus was lost when the door emptied")
	if focused != null:
		assert_false(focused.disabled, "focus is on a disabled button")


# REGRESSÃO — review of #34, block 2, finding 3: the full-screen root stopped
# every mouse event before it reached the world under it.
func test_the_door_lets_the_mouse_through_outside_its_buttons() -> void:
	for node: Control in [_door, _door.get_node("Layout") as Control, _door.find_child("Choices") as Control]:
		assert_eq(node.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s catches the mouse" % node.name)


# REGRESSÃO — review of #34, block 2, finding 6: the click answered whoever was
# at the door at click time, not the visitor the screen showed.
func test_a_choice_goes_to_the_visitor_on_screen() -> void:
	var first := ContentFixture.visitor(&"visitor.a")
	var second := ContentFixture.visitor(&"visitor.b")
	Game.content = ContentFixture.db([first, second])
	Game.start_run(SEED)
	assert_eq(_label("VisitorName").text, first.name_key)
	# The door changed without telling the screen.
	Game.rules.state.visitors[&"visitor.a"].place = VisitorInstance.AWAY
	_button("OpenButton").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_OPENED, {"visitor": &"visitor.b"}), 0)


# REGRESSÃO — review of #34, block 2, finding 9: a replaced run kept speaking
# through Game's signals.
func test_a_replaced_run_no_longer_speaks_through_game() -> void:
	var old := Game.rules
	Game.start_run(SEED + 1)
	watch_signals(Game)
	old.submit(OpenDoor.new(TEST_VISITOR))
	assert_signal_not_emitted(Game, "fact_recorded")
	assert_signal_not_emitted(Game, "state_changed")


# REGRESSÃO — review of #34, block 2, finding 5: the main scene's run start was
# never exercised, since an earlier test always left a run behind.
func test_the_main_scene_starts_a_run_when_there_is_none() -> void:
	Game.rules = null
	add_child_autofree((load(MAIN_SCENE) as PackedScene).instantiate())
	assert_not_null(Game.rules)


func _new_door() -> Control:
	var door: Control = (load(DOOR_SCENE) as PackedScene).instantiate()
	add_child_autofree(door)
	return door


func _label(node_name: String, door: Node = _door) -> Label:
	return door.find_child(node_name, true, false) as Label


func _button(node_name: String, door: Node = _door) -> Button:
	return door.find_child(node_name, true, false) as Button


# What the player reads: the translated text, only when the control translates.
func _shown(node_name: String) -> String:
	var label := _label(node_name)
	assert_true(label.can_auto_translate(), "%s is not translated" % node_name)
	return tr(label.text)


func _all_text(node: Node) -> String:
	var text := ""
	if node is Label or node is Button:
		text += tr(node.get(&"text")) + "\n"
	if node is Control:
		text += tr((node as Control).tooltip_text) + "\n"
	for child: Node in node.get_children():
		text += _all_text(child)
	return text
