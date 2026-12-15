# The foundation thread of card #34, end to end: the test visitor from content/
# shows up in the raw door scene, each choice goes to the core as a command and
# becomes a fact, the test rule fires when the carriage returns, and the run
# saves and comes back the same.
extends GutTest

const DOOR_SCENE := "res://game/door/door.tscn"
const SEED := 20261214
const TEST_VISITOR := &"visitor.test_knocker"
const TEST_RULE := &"rule.test.opened_and_returned"

var _door: Control


func before_each() -> void:
	Game.start_run(SEED)
	_door = (load(DOOR_SCENE) as PackedScene).instantiate()
	add_child_autofree(_door)


func test_the_test_visitor_knocks() -> void:
	var def := Game.content.visitor(TEST_VISITOR)
	assert_eq(_label("VisitorName").text, def.name_key)
	assert_eq(_label("Greeting").text, def.greeting_key)
	for button: String in ["OpenButton", "HoldButton", "IgnoreButton"]:
		assert_false(_button(button).disabled, "%s is disabled" % button)


func test_opening_records_the_fact_and_empties_the_door() -> void:
	_button("OpenButton").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_OPENED, {"visitor": TEST_VISITOR}), 1)
	assert_eq(_label("VisitorName").text, "ui.door.nobody")
	assert_eq(_label("Greeting").text, "")
	assert_true(_button("OpenButton").disabled)


func test_holding_records_the_fact_and_the_visitor_stays() -> void:
	_button("HoldButton").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_HELD, {"visitor": TEST_VISITOR}), 1)
	assert_eq(_label("VisitorName").text, Game.content.visitor(TEST_VISITOR).name_key)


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
	_button("HoldButton").pressed.emit()
	_button("OpenButton").pressed.emit()
	_button("ReturnButton").pressed.emit()
	var back := RunSave.from_text(RunSave.to_text(Game.rules.state))
	assert_not_null(back)
	assert_eq(back.to_dict(), Game.rules.state.to_dict())


# Hidden state stays hidden (section 2): the screen never shows the nature.
func test_the_screen_never_shows_the_nature() -> void:
	var shown := _all_text(_door)
	for nature: String in [VisitorInstance.HUMAN, VisitorInstance.IMPOSTOR]:
		assert_false(shown.contains(nature), "the door shows %s" % nature)


func _label(node_name: String) -> Label:
	return _door.find_child(node_name, true, false) as Label


func _button(node_name: String) -> Button:
	return _door.find_child(node_name, true, false) as Button


func _all_text(node: Node) -> String:
	var text := ""
	if node is Label:
		text += (node as Label).text + "\n"
	elif node is Button:
		text += (node as Button).text + "\n"
	for child: Node in node.get_children():
		text += _all_text(child)
	return text
