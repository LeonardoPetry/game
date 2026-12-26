# The foundation thread of card #34, end to end: the test visitor from tests/fixtures/
# shows up in the raw door scene, each choice goes to the core as a command and
# becomes a fact, the test rule fires when the carriage returns, and the run
# saves and comes back the same.
#
# The catalog is built from the test files of tests/fixtures/ (card #82), the door's tells and actions
# and the balance (content/door/ and content/balance/, which hold no visitor), so a visitor added to the
# real content (which knocks first if its id sorts first) does not break these
# tests. The Game autoload is shared by every test file, so its catalog and run
# are put back after this file.
# Since card #83 the plaques come up only once the player goes to the door, so
# each test stands at the door unless it says otherwise: _new_door goes there.
extends GutTest

const DOOR_SCENE := "res://game/door/door.tscn"
const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261214
const TEST_VISITOR := &"visitor.test_knocker"
const TEST_RULE := &"rule.test.opened_and_returned"
const DOOR_GAP := &"investigation.door_gap"
const LANTERN := &"investigation.lantern"
const WAIT := &"investigation.wait"
const ASK := &"investigation.ask"
const Portrait := preload("res://game/door/portrait.gd")
const DoorScreen := preload("res://game/door/door.gd")
const DOOR_CONTENT: Array[String] = ["res://content/door", "res://content/balance"]
const TEST_FILES: Array[String] = [
	"res://tests/fixtures/visitor_test_knocker.tres",
	"res://tests/fixtures/portrait_hat_man.tres",
	"res://tests/fixtures/rule_test_opened_and_returned.tres",
]

var _door: Control
var _saved_content: ContentDB
var _saved_rules: RunRules


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


# Put back connected, as in test_map_scene.gd: Game.start_run disconnects the
# run it replaces, and a run put back deaf no longer reached the screens of the
# test files after this one.
func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


func before_each() -> void:
	var defs: Array[Resource] = []
	for path: String in TEST_FILES:
		defs.append(load(path))
	_add_door_content(defs)
	Game.content = ContentDB.from_defs(defs, load("res://i18n/pt_BR.po") as Translation)
	assert_eq(Game.content.errors, PackedStringArray())
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	_door = _new_door()


func test_the_camp_caller_shows_the_playbill_page_before_the_trade(payment: String = use_parameters(["oil", "food", "medicine", "candles"])) -> void:
	_door.free()
	Game.content = ContentDB.load_dir()
	Game.start_run(4)
	Game.submit(EnterRegion.new(&"region.feira"))
	Game.rules.state.regions[&"region.feira"].siege_stop = &"stop.feira.mask_theater"
	Ride.take(Game, &"road.feira.gate_camp")
	Game.submit(PassTime.new(Game.rules.state.next_knock - Game.rules.state.time_of_day))
	_door = _new_door()
	if payment != "oil":
		Game.rules.state.cargo.append({"find": "find." + payment, "stop": String(Game.rules.current_stop()), "owner": ""})
	var page := _door.find_child("OfferedPage", true, false) as TextureRect
	assert_false(page.visible)
	_investigation(DOOR_GAP).pressed.emit()
	assert_true(page.visible)
	assert_eq(page.texture.resource_path, "res://game/carriage/playbill_page.svg")
	_read_the_line()
	assert_has(_reply_texts(), "choice.feira.page_oil.text")
	var key := "choice.feira.page_%s.text" % payment
	assert_has(_reply_texts(), key)
	_reply_button(key).pressed.emit()
	assert_true(Game.rules.state.cargo.is_empty())
	assert_true(Game.rules.has_show_piece(&"page"))
	assert_false(page.visible)


func test_the_test_visitor_knocks_in_portuguese() -> void:
	var previous := TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	assert_eq(_shown("VisitorName"), "Visitante de teste")
	TranslationServer.set_locale(previous)
	for button: String in ["OpenButton", "ClimbButton", "HoldButton", "IgnoreButton"]:
		assert_false(_button(button).disabled, "%s is disabled" % button)


# Card #196: with two at the door, a plaque says who is beside and turns to them.
func test_the_plaque_turns_to_the_one_beside() -> void:
	var row := _button("BesideButton").get_parent() as Control
	assert_false(row.visible, "only one knocks")
	var content := ContentDB.load_dir()
	Game.content = content
	ContentFixture.start_game_at_the_door(SEED)
	for id: StringName in Game.rules.state.visitors:
		Game.rules.state.visitors[id].place = VisitorInstance.AWAY
	Game.rules.state.visitors[&"visitor.mother"].knock_again()
	Game.rules.state.visitors[&"visitor.bride"].knock_again()
	Game.rules.state.visitors[&"visitor.bride"].place = VisitorInstance.BESIDE
	Game.state_changed.emit()
	_door.call(&"go_to_door")
	assert_true(row.visible)
	assert_eq(_label("VisitorName").text, "visitor.mother.name")
	var carriage := (load("res://game/carriage/carriage.tscn") as PackedScene).instantiate() as Node3D
	add_child_autofree(carriage)
	carriage.set(&"lantern_in_hand", true)
	for action: StringName in [DOOR_GAP, LANTERN]:
		Game.submit(Investigate.new(&"visitor.mother", action))
	carriage.call(&"approach_door", true)
	carriage.call(&"approach_door", false)
	var ajar: float = carriage.call(&"door_swing")
	assert_gt(ajar, 0.0)
	_button("TalkButton").pressed.emit()
	var voice := _door.find_child("Voice", true, false) as VisitorVoice
	assert_true(voice.playing)
	await wait_process_frames(2)
	_button("BesideButton").grab_focus()
	assert_string_contains(_button("BesideButton").text, tr("visitor.bride.name"))
	_button("BesideButton").pressed.emit()
	assert_eq(_label("VisitorName").text, "visitor.bride.name")
	_button("BesideButton").pressed.emit()
	assert_eq(_label("VisitorName").text, "visitor.bride.name", "a double press turned back")
	# REGRESSÃO — review of #196: the first one's murmur went on under the second's face.
	voice.advance(VisitorVoice.FADE_HUSH)
	assert_false(voice.playing)
	await wait_process_frames(2)
	assert_eq(get_viewport().gui_get_focus_owner(), _button("TalkButton"), "interact would turn back")
	assert_eq(_investigation(DOOR_GAP).text, DoorScreen.LOOK_GAP_KEY)
	# The gap was open to both, and the lantern is the player's to hang.
	assert_eq(carriage.call(&"door_swing"), ajar)
	carriage.set(&"lantern_in_hand", false)
	assert_true(carriage.call(&"lantern_can_be_taken"))
	await wait_seconds(DoorScreen.TURN_GUARD_SECONDS)
	Game.submit(TurnTo.new(&"visitor.mother"))
	assert_true(carriage.call(&"lantern_can_be_taken"), "it flew back beside the door")
	Game.submit(TurnTo.new(&"visitor.bride"))
	assert_string_contains(_button("BesideButton").text, tr("visitor.mother.name"))
	_button("IgnoreButton").pressed.emit()
	_door._process(Portrait.departure_seconds(Game.rules, &"visitor.bride"))
	assert_false(row.visible)


func test_opening_records_the_fact_and_empties_the_door() -> void:
	_button("OpenButton").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_OPENED, {"visitor": TEST_VISITOR}), 1)
	_door._process(Portrait.departure_seconds(Game.rules, TEST_VISITOR))
	assert_eq(_label("VisitorName").text, "ui.door.nobody")
	assert_eq(_label("Greeting").text, "")
	assert_true(_button("OpenButton").disabled)
	for action: InvestigationDef in _door_actions():
		assert_true(_investigation(action.id).disabled, "%s is enabled with nobody at the door" % action.id)
	assert_eq(_label("Mood").text, "", "a reaction with nobody at the door")


# Each investigation button sends its action for the visitor on screen; the
# gap and the lantern are the two the cabin of #42 then shows.
func test_the_gap_and_lantern_buttons_investigate_the_visitor_at_the_door() -> void:
	_investigation(DOOR_GAP).pressed.emit()
	_investigation(LANTERN).pressed.emit()
	var facts := Game.rules.state.facts
	assert_eq(facts.count(FactTypes.INVESTIGATED, {"visitor": TEST_VISITOR, "action": &"investigation.door_gap"}), 1)
	assert_eq(facts.count(FactTypes.INVESTIGATED, {"visitor": TEST_VISITOR, "action": &"investigation.lantern"}), 1)


# REGRESSÃO — review of #42, finding 3: the gap stayed offered once open, and
# each press paid patience again with nothing new on screen.
func test_an_investigation_already_showing_is_not_offered_again() -> void:
	_investigation(DOOR_GAP).pressed.emit()
	assert_true(_investigation(DOOR_GAP).disabled, "the open gap is offered again")
	assert_false(_investigation(LANTERN).disabled)
	assert_eq(_row_of(DOOR_GAP).modulate.a, 0.0, "the open gap still shows, off")
	assert_eq(_row_of(LANTERN).modulate.a, 1.0)
	_investigation(DOOR_GAP).pressed.emit()
	var gap := {"visitor": TEST_VISITOR, "action": &"investigation.door_gap"}
	assert_eq(Game.rules.state.facts.count(FactTypes.INVESTIGATED, gap), 1)


func test_the_lantern_button_answers_the_lantern_action() -> void:
	var events := _investigation(LANTERN).shortcut.events
	assert_eq(events.size(), 1)
	assert_eq((events[0] as InputEventAction).action, &"lantern")


# Card #45: every investigation the content defines is offered, so a new one
# needs no change to the screen. Since card #88 one with a post of its own (the
# periscope) is taken there, and the door has no button for it.
func test_every_investigation_taken_from_the_door_has_a_button() -> void:
	var actions := _door_actions()
	assert_gt(actions.size(), 2, "the door content lost its investigations")
	for action: InvestigationDef in actions:
		var button := _investigation(action.id)
		assert_not_null(button, "no button for %s" % action.id)
		if button != null:
			assert_false(button.disabled, "%s is disabled with a visitor at the door" % action.id)
	assert_null(_investigation(&"investigation.periscope"), "the periscope is offered at the door")


# Card #88 (decided by Leonardo on 18/12): the lantern is carried, and raised at
# the visitor only by a player who brought it to the door.
func test_the_lantern_is_raised_only_from_the_hand() -> void:
	_door.set(&"lantern_in_hand", false)
	assert_true(_investigation(LANTERN).disabled, "raised from its hook across the cabin")
	_door.set(&"lantern_in_hand", true)
	assert_false(_investigation(LANTERN).disabled)


# Card #45 (decided by Matheus on 15/12): the price is never shown; the player
# deduces it from how the visitor reacts.
func test_an_investigation_shows_its_name_and_no_price() -> void:
	for action: InvestigationDef in _door_actions():
		var button := _investigation(action.id)
		assert_eq(button.text, action.name_key, "%s shows more than its name" % action.id)
		assert_eq(button.tooltip_text, "", "%s has a tooltip" % action.id)


# REGRESSÃO — review of #33, finding 1: a button with a shortcut shows the
# shortcut in a tooltip even with no tooltip text, in English and outside the
# translation keys, and the periscope's offered a right click the button never
# takes. Godot 4.7 builds that tooltip in BaseButton::make_custom_tooltip, which
# GDScript cannot call and get_tooltip does not reflect, so the flag that turns
# it on is what this checks.
func test_no_door_button_shows_its_shortcut_in_a_tooltip() -> void:
	var buttons := _door.find_children("*", "Button", true, false)
	assert_gt(buttons.size(), 4, "the door lost its buttons")
	for button: Button in buttons:
		if button.shortcut != null:
			assert_false(button.shortcut_in_tooltip, "%s shows its shortcut in a tooltip" % button.name)


func test_every_shortcut_of_an_investigation_is_an_input_action() -> void:
	for action: InvestigationDef in Game.content.investigations():
		if action.input_action == &"":
			continue
		assert_true(InputMap.has_action(action.input_action), "%s: no action %s" % [action.id, action.input_action])
		var events := _investigation(action.id).shortcut.events
		assert_eq((events[0] as InputEventAction).action, action.input_action)


func test_the_visitor_reacts_as_their_patience_runs_out() -> void:
	assert_eq(_label("Mood").text, "", "a calm visitor already reacts")
	_investigation(&"investigation.ask").pressed.emit()
	var shown: Array[String] = [_label("Mood").text]
	# The button is spent for this encounter; insisting goes through the core.
	for i: int in 2:
		Game.submit(Investigate.new(TEST_VISITOR, &"investigation.ask"))
		shown.append(_label("Mood").text)
	# Patience 5; asking costs 1, 1, then 2: spent 1, 2, 4.
	var expected: Array[String] = ["ui.door.mood.uneasy", "ui.door.mood.impatient", "ui.door.mood.at_limit"]
	assert_eq(shown, expected)
	assert_true(_label("Mood").can_auto_translate(), "the reaction is not translated")


func test_hitting_the_sore_point_shows_a_sharper_reaction() -> void:
	var door := ContentFixture.door()
	var visitor := ContentFixture.visitor(&"visitor.a", 0.0)
	visitor.patience = 20
	visitor.sore_point = door[1]
	var defs: Array[Resource] = [visitor]
	defs.append_array(door)
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	var screen := _new_door()
	assert_false(_label("SorePoint", screen).visible, "shown before any action")
	_investigation(ContentFixture.LANTERN, screen).pressed.emit()
	assert_true(_label("SorePoint", screen).visible, "the lantern in this visitor's face went unnoticed")
	assert_eq(_label("SorePoint", screen).text, "ui.door.sore_point")
	_investigation(ContentFixture.ASK, screen).pressed.emit()
	assert_false(_label("SorePoint", screen).visible, "still shown after a plain question")


# Card #86: the encounter's queries stop at the door, so the sore point the
# last action hit comes from the action that sent the visitor away.
func test_the_sore_point_the_last_action_hit_shows_while_the_visitor_goes() -> void:
	var door := ContentFixture.door()
	var first := ContentFixture.visitor(&"visitor.a", 0.0)
	first.patience = 1
	first.sore_point = door[1]
	var defs: Array[Resource] = [first, ContentFixture.visitor(&"visitor.b", 1.0)]
	defs.append_array(door)
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	var screen := _new_door()
	_investigation(ContentFixture.LANTERN, screen).pressed.emit()
	assert_eq(Game.rules.visitor_at_door(), &"visitor.b", "the lantern sent the visitor away")
	assert_eq(_label("VisitorName", screen).text, first.name_key, "the plaque moved on at once")
	assert_true(_label("SorePoint", screen).visible, "the lantern in their face went unnoticed as they went")
	screen._process(Portrait.departure_seconds(Game.rules, &"visitor.a"))
	assert_false(_label("SorePoint", screen).visible, "still shown for the next one")


# Card #91: the time wears the visitor a little at a time, and the plaque shows
# each sigh for a while, softer than any reaction to an action.
func test_a_sigh_shows_for_a_while_as_the_time_wears_the_visitor() -> void:
	var visitor := ContentFixture.visitor(&"visitor.a", 0.0)
	visitor.patience = 20
	visitor.seconds_per_patience = 10.0
	var defs: Array[Resource] = [visitor]
	_add_door_content(defs)
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	var screen := _new_door()
	screen.set_process(false)
	Game.submit(EnterPost.new(RunState.POST_DOOR))
	Game.submit(PassTime.new(24))
	assert_false(_label("Sigh", screen).visible, "a sigh before a quarter of a point")
	Game.submit(PassTime.new(1))
	assert_true(_label("Sigh", screen).visible, "the time wore the visitor without a sigh")
	assert_eq(_label("Sigh", screen).text, "ui.door.sigh")
	screen.call(&"_process", DoorScreen.SIGH_SECONDS + 0.1)
	assert_false(_label("Sigh", screen).visible, "the sigh never faded")


# Sighs counted before the door was shown (the player walking, another day) are
# not news: the plaque shows only those that come while it is up.
func test_the_door_shown_after_the_sighs_does_not_show_them() -> void:
	var visitor := ContentFixture.visitor(&"visitor.a", 0.0)
	visitor.patience = 20
	visitor.seconds_per_patience = 10.0
	var defs: Array[Resource] = [visitor]
	_add_door_content(defs)
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	Game.submit(PassTime.new(300))
	assert_gt(Game.rules.visitor_sighs(&"visitor.a"), 0)
	var screen := _new_door()
	screen.set_process(false)
	assert_false(_label("Sigh", screen).visible, "old sighs shown as new")


func test_the_reactions_are_translated() -> void:
	for language: String in ["pt_BR", "en"]:
		var translation := load("res://i18n/%s.po" % language) as Translation
		for key: String in ["ui.door.mood.uneasy", "ui.door.mood.impatient", "ui.door.mood.at_limit", "ui.door.sore_point", "ui.door.sigh"]:
			assert_ne(String(translation.get_message(key)), "", "%s has no %s" % [key, language])


func test_holding_records_the_fact_and_sends_the_visitor_away() -> void:
	_button("HoldButton").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_HELD, {"visitor": TEST_VISITOR}), 1)
	_door._process(Portrait.departure_seconds(Game.rules, TEST_VISITOR))
	assert_eq(_label("VisitorName").text, "ui.door.nobody")


# Card #94: an answer shows what came of it before the door moves on, with
# the name still on the plaque and every choice off, as a departure does (#86).
# It was the bug of 18/12: opening showed nothing, and the next one knocked.
func test_opening_shows_who_went_in_before_the_door_empties() -> void:
	_door.set_process(false)
	_button("OpenButton").pressed.emit()
	assert_eq(_label("VisitorName").text, Game.content.visitor(TEST_VISITOR).name_key)
	assert_eq(_label("Greeting").text, "ui.door.went_in")
	for button: Button in _door.find_children("*", "Button", true, false):
		assert_true(button.disabled, "%s answers as they go" % button.name)
	_door._process(Portrait.departure_seconds(Game.rules, TEST_VISITOR))
	assert_eq(_label("VisitorName").text, "ui.door.nobody")


# Asked by Matheus on card #94: whoever the time sends away (card #91) goes
# with a word too, and no sigh over it.
func test_whoever_the_time_sends_away_goes_with_a_word() -> void:
	var visitor := ContentFixture.visitor(&"visitor.a", 0.0)
	visitor.patience = 1
	visitor.seconds_per_patience = 1.0
	Game.content = ContentFixture.db([visitor])
	ContentFixture.start_game_at_the_door(SEED)
	_door.free()
	_door = _new_door()
	_door.set_process(false)
	Game.submit(EnterPost.new(RunState.POST_DOOR))
	Game.submit(PassTime.new(3))
	assert_true(_label("Sigh").visible, "no sigh before they went")
	Game.submit(PassTime.new(20))
	assert_eq(Game.rules.encounter_end(&"visitor.a"), FactTypes.VISITOR_LEFT)
	assert_eq(_label("VisitorName").text, visitor.name_key)
	assert_eq(_label("Greeting").text, "ui.door.lost_patience")
	assert_false(_label("Sigh").visible)


func test_letting_climb_puts_them_on_the_step() -> void:
	_door.set_process(false)
	_button("ClimbButton").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.VISITOR_CLIMBED, {"visitor": TEST_VISITOR}), 1)
	assert_eq(_label("Greeting").text, "ui.door.climbed")


func test_holding_shows_what_the_visitor_says_to_it() -> void:
	_door.set_process(false)
	_button("HoldButton").pressed.emit()
	assert_eq(_label("Greeting").text, Game.content.visitor(TEST_VISITOR).held_line_key)


func test_ignoring_shows_the_knocks_stop() -> void:
	_door.set_process(false)
	_button("IgnoreButton").pressed.emit()
	assert_eq(_label("Greeting").text, "ui.door.knocks_stop")


# The core refuses a full place (RunRules.has_room), so its plaque is off.
func test_a_full_place_takes_its_plaque_away() -> void:
	var visitors: Array[Resource] = [ContentFixture.visitor(&"visitor.a"), ContentFixture.visitor(&"visitor.b"), ContentFixture.visitor(&"visitor.c")]
	Game.content = ContentFixture.db(visitors)
	Game.content.balance().inside_room = 1
	Game.content.balance().step_room = 1
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	_door.free()
	_door = _new_door()
	_door.set_process(false)
	_button("OpenButton").pressed.emit()
	_door._process(Portrait.departure_seconds(Game.rules, &"visitor.a"))
	assert_eq(_label("VisitorName").text, (visitors[1] as VisitorDef).name_key)
	assert_true(_button("OpenButton").disabled, "no room inside")
	assert_false(_button("ClimbButton").disabled)
	_button("ClimbButton").pressed.emit()
	_door._process(Portrait.departure_seconds(Game.rules, &"visitor.b"))
	assert_eq(_label("VisitorName").text, (visitors[2] as VisitorDef).name_key)
	assert_true(_button("OpenButton").disabled, "no room inside")
	assert_true(_button("ClimbButton").disabled, "no room on the step")
	assert_false(_button("HoldButton").disabled)
	assert_false(_button("IgnoreButton").disabled)


# REGRESSÃO — revisão do #94: com o lugar de dentro cheio, o foco ia só para o
# Abrir, desligado, e o controle ficava sem nenhum botão na porta.
func test_a_full_carriage_still_gives_a_controller_a_button() -> void:
	Game.content = ContentFixture.db([ContentFixture.visitor(&"visitor.a")])
	Game.content.balance().inside_room = 0
	ContentFixture.start_game_at_the_door(SEED)
	_door.free()
	_door = _new_door()
	await wait_process_frames(1)
	var focused := _door.get_viewport().gui_get_focus_owner() as Button
	assert_not_null(focused, "no button has focus")
	if focused != null:
		assert_true(_door.is_ancestor_of(focused) and not focused.disabled)


# Card #103 (docs/hud.md, section 5): every choice has an action of its own,
# Ignore too (G, LT), and Let them up has the controller's RT. The door
# answers them itself (_shortcut_input), so a trigger is one press: none of the
# choices keeps a button shortcut, which a trigger would press at each step of
# its travel. The presses themselves are in test_buttons_by_real_input.gd.
func test_each_choice_answers_an_action_of_its_own() -> void:
	assert_eq(DoorScreen.CHOICE_ACTIONS, [&"door_open", &"door_climb", &"door_hold", &"door_ignore"] as Array[StringName])
	for action: StringName in DoorScreen.CHOICE_ACTIONS:
		assert_true(InputMap.has_action(action), "no action %s" % action)
	for button: String in ["OpenButton", "ClimbButton", "HoldButton", "IgnoreButton"]:
		assert_null(_button(button).shortcut, "%s keeps a shortcut a trigger would press again and again" % button)


func test_what_comes_of_an_answer_is_translated() -> void:
	for language: String in ["pt_BR", "en"]:
		var translation := load("res://i18n/%s.po" % language) as Translation
		for key: String in ["ui.door.let_climb", "ui.door.went_in", "ui.door.climbed", "ui.door.knocks_stop", "ui.door.lost_patience", "ui.door.forced_in"]:
			assert_ne(String(translation.get_message(key)), "", "%s has no %s" % [key, language])


# The contest of card #94 (decided by Leonardo on 18/12): holding the door
# against one who forces it, the player presses rapidly for hold_seconds while
# the visitor pushes and says their line. Space or a left click is a press; the
# core decides who wins.
func test_holding_one_who_forces_starts_a_contest() -> void:
	_forcing_door()
	_button("HoldButton").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_HELD), 0, "held before the contest")
	assert_true(_contest().running())
	assert_eq(_label("Greeting").text, Game.content.visitor(&"visitor.a").held_line_key)
	assert_eq(_label("Mood").text, "ui.door.push_back")
	for button: Button in _door.find_children("*", "Button", true, false):
		assert_true(button.disabled, "%s answers during the contest" % button.name)


# Card #103 (docs/hud.md, section 3, sketch 4): in the contest only the
# visitor's line stays, with the key of door_hold big and beating in the middle;
# the choices, the investigations and the way up leave the screen. No meter:
# the price never shows.
func after_each() -> void:
	InputPrompts.device = InputPrompts.Device.KEYBOARD


func test_the_contest_shows_only_the_line_and_the_big_key() -> void:
	_forcing_door()
	assert_false(_label_or_box("Contest").is_visible_in_tree(), "the big key shows before the contest")
	_button("HoldButton").pressed.emit()
	var key := _door.find_child("ContestKey", true, false) as KeyCap
	assert_true(_label_or_box("Contest").is_visible_in_tree(), "the contest shows no key")
	assert_true(key.big and key.beating)
	assert_eq(key.action, &"door_hold")
	for box: String in ["Choices", "Inquiry", "Leave"]:
		assert_false(_label_or_box(box).is_visible_in_tree(), "%s shows in the contest" % box)
	assert_true(_label("Greeting").is_visible_in_tree(), "the visitor's line left with the rest")
	for node: Node in _door.find_children("*", "ProgressBar", true, false):
		assert_false((node as Control).is_visible_in_tree(), "a meter shows the presses")
	_contest()._process(Game.content.balance().hold_seconds)
	assert_false(key.beating, "the key beats on after the contest")


# Card #103, rule 2 of docs/hud.md: a choice out of room stays, off, and says
# why under it, with how many travel there and how many fit; with room it says
# nothing.
func test_a_choice_out_of_room_says_why() -> void:
	var balance := Game.content.balance()
	var rooms := [balance.inside_room, balance.step_room]
	assert_false(_label("OpenFull").visible, "a door with room says it is full")
	assert_false(_label("ClimbFull").visible)
	balance.inside_room = 0
	balance.step_room = 0
	Game.state_changed.emit()
	var inside := _label("OpenFull")
	var step := _label("ClimbFull")
	var inside_text := inside.text
	var step_text := step.text
	var shown := [inside.visible, step.visible, _button("OpenButton").disabled, _button("ClimbButton").disabled]
	balance.inside_room = rooms[0]
	balance.step_room = rooms[1]
	assert_eq(shown, [true, true, true, true])
	assert_eq(inside_text, tr(DoorScreen.CABIN_FULL_KEY).format({"taken": 0, "room": 0}))
	assert_eq(step_text, tr(DoorScreen.STEP_FULL_KEY).format({"taken": 0, "room": 0}))
	assert_string_contains(inside_text, "0")


# REGRESSÃO — card #141: "Espaço" beside "Segurar a porta" ran into the door's
# opening and covered half of the face in the gap, right where the player looks
# for the tells. No key, plaque or reason reaches the opening, in any language
# or device, and with both places full the column still ends above the way up.
func test_the_choices_keep_clear_of_the_door_s_opening() -> void:
	var opening := await _opening_right()
	assert_between(opening, 300.0, 400.0, "the opening is not where the door's post looks")
	var previous := TranslationServer.get_locale()
	_door.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_door.size = Vector2(WorldView.WORLD_SIZE)
	var balance := Game.content.balance()
	var rooms := [balance.inside_room, balance.step_room]
	balance.inside_room = 0
	balance.step_room = 0
	for language: String in ["pt_BR", "en"]:
		for device: InputPrompts.Device in [InputPrompts.Device.KEYBOARD, InputPrompts.Device.PAD]:
			TranslationServer.set_locale(language)
			InputPrompts.device = device
			_door.propagate_notification(NOTIFICATION_TRANSLATION_CHANGED)
			Game.state_changed.emit()
			await wait_process_frames(2)
			var what := "%s, device %d" % [language, device]
			var choices := _label_or_box("Choices").get_global_rect()
			assert_gte(choices.position.x, opening, "%s: the choices run into the opening" % what)
			assert_lte(choices.end.y, _label_or_box("Leave").get_global_rect().position.y, "%s: the choices run onto the way up" % what)
			for reason: String in ["OpenFull", "ClimbFull"]:
				assert_true(_label(reason).visible, "%s: no %s" % [what, reason])
				assert_eq(_label(reason).get_line_count(), 1, "%s: %s breaks" % [what, reason])
	TranslationServer.set_locale(previous)
	balance.inside_room = rooms[0]
	balance.step_room = rooms[1]


# REGRESSÃO — card #144: the hand by the choice in focus stood over the edge of the face in
# the gap, beside "Espaço".
func test_the_hand_by_a_choice_keeps_clear_of_the_opening() -> void:
	var opening := await _opening_right()
	var previous := TranslationServer.get_locale()
	_door.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_door.size = Vector2(WorldView.WORLD_SIZE)
	var hand := _door.find_children("*", "PlaquePointer", true, false)[0] as PlaquePointer
	for language: String in ["pt_BR", "en"]:
		for device: InputPrompts.Device in [InputPrompts.Device.KEYBOARD, InputPrompts.Device.PAD]:
			TranslationServer.set_locale(language)
			InputPrompts.device = device
			_door.propagate_notification(NOTIFICATION_TRANSLATION_CHANGED)
			for choice: String in ["OpenButton", "ClimbButton", "HoldButton", "IgnoreButton"]:
				_button(choice).grab_focus()
				await wait_process_frames(2)
				var row := PlaquePointer.shown_rect(_button(choice))
				var at := PlaquePointer.placed_at(row, Vector2(WorldView.WORLD_SIZE), hand.size)
				assert_gte(at.x, opening, "%s, device %d: the hand by %s" % [language, device, choice])
	TranslationServer.set_locale(previous)


# Only beside its plaque: the key of the contest has room, and asks to be read
# at once.
func test_the_contest_s_key_is_still_a_word() -> void:
	var caps := _door.find_children("*", "KeyCap", true, false).filter(func(cap: KeyCap) -> bool: return cap.action == &"door_hold")
	assert_eq(caps.size(), 2)
	for cap: KeyCap in caps:
		assert_eq(cap.draws_the_bar(), not cap.big)


# The plaque used goes and the others stay where they are: moved up under the
# cursor, the lantern would take the second click of a double click on the gap,
# and cost patience.
func test_the_other_investigations_keep_their_place_when_one_is_used() -> void:
	await wait_process_frames(2)
	var before := _row_of(LANTERN).global_position
	_investigation(DOOR_GAP).pressed.emit()
	await wait_process_frames(2)
	assert_eq(_row_of(LANTERN).global_position, before)


# REGRESSÃO — review of #144: a controller going up from the talk stopped on the
# plaque that no longer shows, with no hand to tell where the focus was.
func test_the_focus_never_stops_on_an_investigation_already_done() -> void:
	_investigation(DOOR_GAP).grab_focus()
	_investigation(DOOR_GAP).pressed.emit()
	await wait_process_frames(2)
	assert_false(_investigation(DOOR_GAP).has_focus())
	for side: Side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
		for button: Button in _door.find_children("*", "Button", true, false):
			if button.is_visible_in_tree() and button != _investigation(DOOR_GAP):
				assert_ne(button.find_valid_focus_neighbor(side), _investigation(DOOR_GAP), "from %s" % button.name)
	Game.start_run(20261225)
	ContentFixture.start_game_at_the_door(20261225)
	await wait_process_frames(2)
	assert_eq(_investigation(DOOR_GAP).focus_mode, Control.FOCUS_ALL, "the next visitor's gap cannot be reached")


func _row_of(action_id: StringName) -> Control:
	return _investigation(action_id).get_parent() as Control


# Where the right side of the door's opening (tools/blender/cabin.py: x 0.35 in
# the wall at z -1) stands on the picture seen from the door's post.
func _opening_right() -> float:
	var window := SubViewport.new()
	window.size = WorldView.WORLD_SIZE
	add_child_autofree(window)
	var carriage := (load("res://game/carriage/carriage.tscn") as PackedScene).instantiate() as Node3D
	window.add_child(carriage)
	var walker := carriage.get_node("Walker") as CabinWalker
	walker.set_process(false)
	walker.lock_to(carriage.get_node("%DoorSpot"))
	walker.place_eyes(1.0)
	await wait_process_frames(1)
	return walker.eyes.unproject_position(Vector3(0.35, walker.eyes.global_position.y, -1.0)).x


# REGRESSÃO — review of #103: "[E]" stood by Talk whatever had the focus, and
# interact presses the focused button: with an investigation in focus, E took it.
func test_the_key_by_talk_shows_only_while_talk_has_the_focus() -> void:
	_meet_the_mother()
	await wait_process_frames(2)
	var key := _door.find_child("TalkRow", true, false).get_node("Key") as KeyCap
	assert_true(_button("TalkButton").has_focus(), "the talk does not have the focus")
	assert_true(key.is_visible_in_tree(), "no key by Talk")
	_investigation(WAIT).grab_focus()
	assert_false(key.is_visible_in_tree(), "the key stands by Talk with an investigation in focus")
	_button("TalkButton").grab_focus()
	assert_true(key.is_visible_in_tree())


# REGRESSÃO — review of #103: the reason is put together in code, so it is made
# again when the language changes (docs/arquitetura.md, section 10).
func test_the_reason_out_of_room_follows_the_language() -> void:
	var previous := TranslationServer.get_locale()
	var balance := Game.content.balance()
	var room := balance.inside_room
	balance.inside_room = 0
	TranslationServer.set_locale("pt_BR")
	Game.state_changed.emit()
	TranslationServer.set_locale("en")
	_door.propagate_notification(NOTIFICATION_TRANSLATION_CHANGED)
	var shown := _label("OpenFull").text
	TranslationServer.set_locale(previous)
	balance.inside_room = room
	assert_eq(shown, TranslationServer.get_translation_object("en").get_message(DoorScreen.CABIN_FULL_KEY).format({"taken": 0, "room": 0}))


# REGRESSÃO — review of #103: each refresh in the contest set the key beating
# again and started its beat over, so refreshes in a row kept it lit.
func test_the_contest_key_keeps_its_beat_through_refreshes() -> void:
	_forcing_door()
	_button("HoldButton").pressed.emit()
	var key := _door.find_child("ContestKey", true, false) as KeyCap
	key._process(0.1)
	_door.call(&"_refresh")
	assert_almost_eq(key.get(&"_beat") as float, 0.1, 0.0001, "a refresh started the beat over")


func test_pressing_enough_keeps_them_out() -> void:
	_forcing_door()
	_button("HoldButton").pressed.emit()
	for i: int in Game.rules.presses_to_hold(&"visitor.a"):
		_door._input(_press(&"door_hold"))
	_contest()._process(Game.content.balance().hold_seconds)
	assert_false(_contest().running())
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_HELD, {"visitor": &"visitor.a"}), 1)
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_FORCED), 0)


func test_too_few_presses_let_them_in() -> void:
	_forcing_door()
	_button("HoldButton").pressed.emit()
	for i: int in Game.rules.presses_to_hold(&"visitor.a") - 1:
		_door._input(_press(&"door_hold"))
	_contest()._process(Game.content.balance().hold_seconds)
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_FORCED, {"visitor": &"visitor.a"}), 1)
	assert_eq(_label("Greeting").text, "ui.door.forced_in")


func test_a_left_click_is_a_press_and_a_held_key_is_one() -> void:
	_forcing_door()
	_button("HoldButton").pressed.emit()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_door._input(click)
	var echo := _press(&"door_hold")
	_door._input(echo)
	var held := InputEventKey.new()
	held.physical_keycode = KEY_SPACE
	held.pressed = true
	held.echo = true
	_door._input(held)
	assert_eq(_contest().presses, 2)
	assert_true(_at_door(), "the click got the player up")


func test_leaving_the_door_ends_the_contest_with_the_presses_so_far() -> void:
	_forcing_door()
	_button("HoldButton").pressed.emit()
	_door._input(_press(&"door_hold"))
	_door.call(&"leave_door")
	assert_false(_contest().running())
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_FORCED, {"visitor": &"visitor.a"}), 1)


func test_a_visitor_who_does_not_force_is_held_at_once() -> void:
	_button("HoldButton").pressed.emit()
	assert_false(_contest().running())
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_HELD, {"visitor": TEST_VISITOR}), 1)


func test_the_pause_stops_the_contest_and_the_map_does_not() -> void:
	_forcing_door()
	_button("HoldButton").pressed.emit()
	# Read and unpaused before the assert: a paused tree stops GUT itself.
	var contest := _contest()
	get_tree().paused = true
	var ran_in_pause := contest.can_process()
	get_tree().paused = false
	assert_false(ran_in_pause, "the contest ran on in the pause")
	_door.visible = false
	_door._input(_press(&"door_hold"))
	assert_eq(_contest().presses, 0, "a press on the map counted")
	_contest()._process(Game.content.balance().hold_seconds)
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_FORCED, {"visitor": &"visitor.a"}), 1)


# A run replaced during the contest is not answered for the old one's visitor.
func test_a_replaced_run_takes_no_answer_from_an_old_contest() -> void:
	_forcing_door()
	_button("HoldButton").pressed.emit()
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	_contest()._process(Game.content.balance().hold_seconds)
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_HELD), 0)
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_FORCED), 0)


# REGRESSÃO — revisão do #94, achado 1 do commit da disputa: o tempo segue na
# disputa, e quem o tempo mandava embora no meio dela deixava a porta
# sacudindo e os cliques engolidos até o fim, com os apertos jogados fora.
func test_the_contest_ends_when_its_visitor_is_gone() -> void:
	var forcing := ContentFixture.visitor(&"visitor.a", 0.0)
	forcing.held_reaction = VisitorDef.HELD_FORCES
	forcing.patience = 1
	forcing.seconds_per_patience = 1.0
	Game.content = ContentFixture.db([forcing])
	ContentFixture.start_game_at_the_door(SEED)
	_door.free()
	_door = _new_door()
	_door.set_process(false)
	watch_signals(_door)
	Game.submit(EnterPost.new(RunState.POST_DOOR))
	_button("HoldButton").pressed.emit()
	assert_true(_contest().running())
	Game.submit(PassTime.new(20))
	assert_eq(Game.rules.encounter_end(&"visitor.a"), FactTypes.VISITOR_LEFT)
	assert_false(_contest().running(), "the contest went on with nobody to hold")
	assert_signal_emitted_with_parameters(_door, "contest_changed", [false])
	assert_eq(_label("Greeting").text, "ui.door.lost_patience")


# REGRESSÃO — achado 2: cada refresh na disputa (um suspiro, um relâmpago)
# soletrava a fala de novo desde a primeira letra.
func test_a_refresh_in_the_contest_does_not_spell_the_line_again() -> void:
	_forcing_door()
	_button("HoldButton").pressed.emit()
	_label("Greeting").visible_ratio = 1.0
	Game.state_changed.emit()
	assert_eq(_label("Greeting").visible_ratio, 1.0)


# REGRESSÃO — achado 3: a lista de perguntas aberta seguia ligada na disputa, e
# perguntar no meio dela gastava paciência. Desde o card #89, as opções da
# conversa saem da tela na disputa, como saíam as perguntas.
func test_holding_takes_the_talk_away() -> void:
	_meet_the_mother(["lamplighter"])
	_read_the_line()
	assert_true(_label_or_box("Replies").visible)
	_button("HoldButton").pressed.emit()
	assert_true(_contest().running())
	assert_false(_label_or_box("Replies").visible)
	assert_false(_button("TalkButton").visible)


# REGRESSÃO — achado 4: sem medidor, quem aperta rápido passa do fim da disputa,
# e o próximo clique no fundo tirava o jogador da porta antes de ver o resultado.
# Desde o card #102 nenhum clique no fundo tira o jogador da porta.
func test_a_click_just_after_the_contest_keeps_the_player_at_the_door() -> void:
	_forcing_door()
	_button("HoldButton").pressed.emit()
	_contest()._process(Game.content.balance().hold_seconds)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_label_or_box("Plaque").gui_input.emit(click)
	assert_true(_at_door(), "the click right after the contest got the player up")
	_door._process(1.0)
	_label_or_box("Plaque").gui_input.emit(click)
	assert_true(_at_door(), "a later click on the backdrop got the player up")


# REGRESSÃO — achado 5: o interact e o confirmar, que começam a disputa pelo
# foco, não contavam nela.
func test_the_keys_that_start_the_contest_count_in_it() -> void:
	_forcing_door()
	_button("HoldButton").pressed.emit()
	for action: StringName in [&"interact", &"ui_accept", &"door_hold"]:
		_door._input(_press(action))
	assert_eq(_contest().presses, 3)


func test_the_contest_prompt_is_translated() -> void:
	for language: String in ["pt_BR", "en"]:
		var translation := load("res://i18n/%s.po" % language) as Translation
		assert_ne(String(translation.get_message("ui.door.push_back")), "", "ui.door.push_back has no %s" % language)


func test_ignoring_records_the_fact() -> void:
	_button("IgnoreButton").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.VISITOR_IGNORED, {"visitor": TEST_VISITOR}), 1)


func test_the_test_rule_fires_on_the_way_back_to_the_refuge() -> void:
	_button("OpenButton").pressed.emit()
	Game.submit(ReturnToRefuge.new())
	assert_eq(Game.rules.state.facts.count(FactTypes.RULE_FIRED, {"rule": TEST_RULE}), 1)


func test_the_test_rule_stays_quiet_when_the_door_stayed_shut() -> void:
	_button("HoldButton").pressed.emit()
	Game.submit(ReturnToRefuge.new())
	assert_eq(Game.rules.state.facts.count(FactTypes.RULE_FIRED), 0)


func test_the_played_run_saves_and_comes_back_the_same() -> void:
	_button("OpenButton").pressed.emit()
	Game.submit(ReturnToRefuge.new())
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
	var buttons: Array[Button] = []
	for button: String in ["OpenButton", "ClimbButton", "HoldButton", "IgnoreButton"]:
		buttons.append(_button(button, door))
	for action: InvestigationDef in _door_actions():
		buttons.append(_investigation(action.id, door))
	for button: Button in buttons:
		assert_true(button.disabled, "%s is enabled with no run" % button.name)
		button.pressed.emit()
	assert_null(Game.rules)


# REGRESSÃO — review of #34, block 2, finding 2: nothing took focus, so a
# controller could not reach Ignore or Return (section 11). Since card #88 the
# door that empties gets the player up, and walking nothing of the door holds
# the focus: interact goes to what the sight points at.
func test_a_button_has_focus_so_a_controller_reaches_every_choice() -> void:
	await wait_process_frames(1)
	var focused := _door.get_viewport().gui_get_focus_owner() as Button
	assert_not_null(focused, "no button has focus")
	if focused != null:
		assert_false(focused.disabled, "focus is on a disabled button")
	_button("OpenButton").pressed.emit()
	_door._process(Portrait.departure_seconds(Game.rules, TEST_VISITOR))
	await wait_process_frames(1)
	assert_false(_at_door())
	var left := _door.get_viewport().gui_get_focus_owner()
	assert_false(left != null and _door.is_ancestor_of(left), "a door button kept the focus with the player up")


# REGRESSÃO — review of #34, block 2, finding 3: the full-screen root stopped
# every mouse event before it reached the world under it.
# REGRESSÃO — triage of #55: ui_accept has no controller button, so the A button
# left "ignore", "return to the refuge" and the lightning (now waiting) out of
# its reach. Sent
# as a real button through the window.
func test_the_controller_takes_the_focused_button() -> void:
	await wait_process_frames(1)
	_investigation(WAIT).grab_focus()
	_press_a()
	assert_eq(Game.rules.state.facts.count(FactTypes.INVESTIGATED, {"action": WAIT}), 1)
	_door.call(&"_process", DoorScreen.WAIT_SECONDS)
	_button("IgnoreButton").grab_focus()
	_press_a()
	assert_eq(Game.rules.state.facts.count(FactTypes.VISITOR_IGNORED, {"visitor": TEST_VISITOR}), 1)


# Card #83: a knock shows no plaque; the player goes to the door first. Walking,
# the screen shows nothing, not even how to get up (card #103).
func test_a_knock_shows_no_plaque_until_the_player_goes_to_the_door() -> void:
	_door.free()
	_door = _new_door(false)
	watch_signals(_door)
	assert_false(_label_or_box("Plaque").visible, "the plaques came up on the bench")
	assert_false(_label_or_box("Leave").is_visible_in_tree(), "how to get up shows to a player walking")
	assert_true(_door.call(&"can_go_to_door"))
	_door.call(&"go_to_door")
	assert_true(_label_or_box("Plaque").visible)
	assert_true(_label_or_box("Leave").is_visible_in_tree(), "the door does not say how to get up")
	assert_signal_emitted_with_parameters(_door, "approach_changed", [true])
	assert_false(_door.call(&"can_go_to_door"), "the player is already there")


# Was: the interact key went to the door. Since card #88 walking to the door and
# aiming at it is the way (game/carriage/posts.gd), and cancel gets up again.
func test_the_interact_key_is_the_sight_s_and_cancel_gets_up() -> void:
	_door.free()
	_door = _new_door(false)
	await wait_process_frames(1)
	_push_action(&"interact")
	assert_false(_at_door(), "the interact key took the player to the door from anywhere")
	_door.call(&"go_to_door")
	_push_action(&"ui_cancel")
	assert_false(_at_door())


# The left click is also interact: anywhere on the screen it must not take the
# player to the door, only through the door's post.
func test_a_click_anywhere_does_not_go_to_the_door() -> void:
	_door.free()
	_door = _new_door(false)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	assert_true(click.is_action_pressed(&"interact"), "the left click is no longer interact")
	_door._unhandled_input(click)
	assert_false(_at_door())


# The talk opens no list to close first (card #89): cancel leaves the door, and
# the talk is there when the player comes back.
func test_cancel_leaves_the_door_in_the_middle_of_the_talk() -> void:
	_meet_the_mother()
	_read_the_line()
	_push_action(&"ui_cancel")
	assert_false(_at_door())
	_door.call(&"go_to_door")
	assert_eq(_label("Greeting").text, "visitor.mother.greeting", "the talk was lost on the way")


# Was: a click beside the plaques got the player up (card #83). A player reading
# the visitor's line clicks there, which closed the conversation out of nowhere
# (card #102): leaving is cancel and leave_post now.
func test_a_click_beside_the_plaques_keeps_the_player_at_the_door() -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_label_or_box("Plaque").gui_input.emit(click)
	assert_true(_at_door())


func test_a_door_left_empty_sends_the_player_back_to_the_bench() -> void:
	watch_signals(_door)
	_button("OpenButton").pressed.emit()
	assert_eq(Game.rules.visitor_at_door(), &"")
	_door._process(Portrait.departure_seconds(Game.rules, TEST_VISITOR))
	assert_false(_at_door())
	assert_signal_emitted_with_parameters(_door, "approach_changed", [false])


func test_the_next_visitor_keeps_the_player_at_the_door() -> void:
	Game.content = ContentFixture.db([ContentFixture.visitor(&"visitor.a"), ContentFixture.visitor(&"visitor.b")])
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	_door.free()
	_door = _new_door()
	_button("IgnoreButton").pressed.emit()
	assert_eq(Game.rules.visitor_at_door(), &"visitor.b")
	assert_true(_at_door())


func test_with_nobody_knocking_there_is_no_door_to_go_to() -> void:
	Game.content = ContentFixture.db([])
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	_door.free()
	_door = _new_door()
	assert_false(_at_door())
	assert_false(_label_or_box("Plaque").visible)


func test_the_line_is_spelled_out_letter_by_letter() -> void:
	_meet_the_mother()
	_button("TalkButton").pressed.emit()
	var greeting := _label("Greeting")
	assert_lt(greeting.visible_ratio, 1.0, "the whole line came at once")
	await wait_until(func() -> bool: return greeting.visible_ratio == 1.0, DoorScreen.LETTER_TIME * tr(greeting.text).length() * 3.0)
	assert_eq(greeting.visible_ratio, 1.0, "the line was never whole")
	Game.state_changed.emit()
	assert_eq(greeting.visible_ratio, 1.0, "the same line was spelled again")


# The visitor murmurs each line in their voice while it is spelled (cards #46
# and #111), and is silent once it is whole.
# The mother's own voice is put back: the .tres is cached and shared by every
# test that loads it.
func test_the_visitor_murmurs_while_the_line_is_spelled() -> void:
	_meet_the_mother()
	var def := Game.content.visitor(&"visitor.mother")
	var own := def.voice
	def.voice = ContentFixture.voice()
	_button("TalkButton").pressed.emit()
	var greeting := _label("Greeting")
	var voice := _door.find_child("Voice", true, false) as VisitorVoice
	await wait_physics_frames(5)
	assert_lt(greeting.visible_ratio, 1.0, "the line was whole too soon to check")
	assert_true(voice.murmuring(), "silent while the line is spelled")
	await wait_until(func() -> bool: return greeting.visible_ratio == 1.0, DoorScreen.LETTER_TIME * tr(greeting.text).length() * 3.0)
	await wait_seconds(VisitorVoice.FADE_OUT + 0.2)
	def.voice = own
	assert_false(voice.murmuring(), "the voice went on past the line")


# REGRESSÃO — card #104: the visitor's reactions (the mood, the sore point, the
# sigh) stood between the line and the options of the dialogue, and read as
# loose lines of talk. They have a place of their own, at the top, over the
# door's picture.
func test_the_reactions_stand_apart_from_the_dialogue() -> void:
	_meet_the_mother()
	_read_the_line()
	_investigation(LANTERN).pressed.emit()
	await wait_frames(1)
	var dialogue := _label_or_box("Subtitle")
	for name: String in ["Mood", "SorePoint", "Sigh"]:
		assert_false(dialogue.is_ancestor_of(_label(name)), "%s is in the dialogue's block" % name)
	assert_true(_label("Mood").visible, "the lantern brought no reaction")
	# All three at once, the longest mood, at the game's 480x270: the reactions
	# grow over the door's picture, never onto a plaque (review of #104).
	_door.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_door.size = Vector2(WorldView.WORLD_SIZE)
	_label("Mood").text = DoorScreen.MOOD_KEYS[RunRules.MOOD_AT_LIMIT]
	for name: String in ["Mood", "SorePoint", "Sigh"]:
		_label(name).visible = true
	await wait_frames(2)
	# The dialogue's block is mostly empty space, its lines kept at the bottom:
	# what counts is what it shows.
	var shown: Array[Control] = [
		_label_or_box("Investigations"), _label_or_box("Choices"), _label("VisitorName"), _label("Greeting"), _label_or_box("Replies"),
	]
	for name: String in ["Mood", "SorePoint", "Sigh"]:
		for plaque: Control in shown:
			assert_false(_label(name).get_global_rect().intersects(plaque.get_global_rect()), "%s runs onto %s" % [name, plaque.name])


# Card #89: completing the line cuts its voice too, so voice and text never part
# (card #46).
func test_completing_the_line_cuts_the_voice() -> void:
	_meet_the_mother()
	var def := Game.content.visitor(&"visitor.mother")
	var own := def.voice
	def.voice = ContentFixture.voice()
	_button("TalkButton").pressed.emit()
	var voice := _door.find_child("Voice", true, false) as VisitorVoice
	assert_true(voice.murmuring(), "the line started in silence")
	_button("TalkButton").pressed.emit()
	voice.advance(VisitorVoice.FADE_HUSH)
	def.voice = own
	assert_eq(_label("Greeting").visible_ratio, 1.0)
	assert_false(voice.murmuring(), "the voice went on past the click")


func test_a_visitor_without_a_voice_says_the_line_in_silence() -> void:
	_meet_the_mother()
	var def := Game.content.visitor(&"visitor.mother")
	var own := def.voice
	def.voice = null
	_button("TalkButton").pressed.emit()
	var greeting := _label("Greeting")
	await wait_until(func() -> bool: return greeting.visible_ratio == 1.0, DoorScreen.LETTER_TIME * tr(greeting.text).length() * 3.0)
	def.voice = own
	assert_false((_door.find_child("Voice", true, false) as VisitorVoice).murmuring())


# REGRESSÃO — review of #83, finding 3: the line was spelled while the player
# was still on the bench, so it came whole once they reached the door.
func test_the_line_is_spelled_when_the_player_reaches_the_door() -> void:
	_meet_the_mother()
	_read_the_line()
	_door.call(&"leave_door")
	_door.call(&"go_to_door")
	assert_lt(_label("Greeting").visible_ratio, 1.0, "the line came whole at the door")


# Card #89: a controller talks with A on the focused button: Talk, then Go on to
# complete the line, then the first option.
func test_the_controller_talks_and_takes_the_focused_option() -> void:
	_meet_the_mother()
	await wait_frames(1)
	assert_eq(get_viewport().gui_get_focus_owner(), _button("TalkButton"))
	_press_a()
	assert_eq(_label("Greeting").text, "visitor.mother.greeting")
	await wait_frames(1)
	_press_a()
	assert_eq(_label("Greeting").visible_ratio, 1.0, "A did not complete the line")
	# The guard runs on the door's clock: driven by hand from here, so the frames
	# awaited below take none of it, however slow they come.
	_door.set_process(false)
	await wait_frames(2)
	assert_eq(get_viewport().gui_get_focus_owner(), _reply_button("question.mother.who.text"), "a controller does not reach the options")
	# REGRESSÃO — revisão do #89: quem apertava A para pular a fala escolhia, no
	# aperto seguinte, a opção que recebeu o foco, e pagava paciência por ela.
	_press_a()
	assert_eq(Game.rules.state.facts.count(FactTypes.QUESTION_ASKED), 0, "a press on as the options came chose one")
	_door.call(&"_process", DoorScreen.REPLY_GUARD_SECONDS * 0.9)
	_press_a()
	assert_eq(Game.rules.state.facts.count(FactTypes.QUESTION_ASKED), 0, "the guard ended early")
	_door.call(&"_process", DoorScreen.REPLY_GUARD_SECONDS * 0.1)
	_press_a()
	assert_eq(Game.rules.state.facts.count(FactTypes.QUESTION_ASKED), 1)


# The left click is also the interact action: aimed at the world, it must not
# answer the door.
func test_interact_leaves_a_button_that_is_off_and_the_mouse_alone() -> void:
	await wait_process_frames(1)
	_button("IgnoreButton").grab_focus()
	_button("IgnoreButton").disabled = true
	_press_a()
	_button("IgnoreButton").disabled = false
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_door._unhandled_input(click)
	assert_eq(Game.rules.state.facts.count(FactTypes.VISITOR_IGNORED), 0)


func test_the_door_lets_the_mouse_through_outside_its_buttons() -> void:
	assert_eq(_door.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the full-screen root catches the mouse")


# REGRESSÃO — review of #33, finding 2: the cursor resting on the plaque, on a
# label, between two buttons or on its margin, must be over the interface. The plaque catching the mouse is what puts every point of it in the interface:
# labels and the containers inside ignore the mouse, so the hover falls to it.
# Since card #83 it is the full-screen backdrop at the door, and it passes the
# mouse on instead of stopping it, so the right click reaches an investigation.
func test_the_cursor_on_the_plaque_is_over_the_interface() -> void:
	var plaque := _door.find_child("Plaque", true, false) as Control
	assert_ne(plaque.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the plaque lets the cursor through to the world")


# REGRESSÃO — review of #34, block 2, finding 6: the click answered whoever was
# at the door at click time, not the visitor the screen showed.
func test_a_choice_goes_to_the_visitor_on_screen() -> void:
	var first := ContentFixture.visitor(&"visitor.a")
	var second := ContentFixture.visitor(&"visitor.b")
	Game.content = ContentFixture.db([first, second])
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	assert_eq(_label("VisitorName").text, first.name_key)
	# The door changed without telling the screen.
	Game.rules.state.visitors[&"visitor.a"].place = VisitorInstance.AWAY
	_button("OpenButton").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_OPENED, {"visitor": &"visitor.b"}), 0)


# REGRESSÃO — card #74, review finding 2: while the portrait still showed the
# visitor an action sent away (the lightning then, waiting since #90), the
# plaque already offered the next one, so a quick key press answered a visitor
# the player had not seen.
func test_the_plaque_waits_for_a_visitor_the_wait_sent_away() -> void:
	var first := ContentFixture.visitor(&"visitor.a")
	first.patience = 1
	var second := ContentFixture.visitor(&"visitor.b")
	var defs: Array[Resource] = [first, second]
	_add_door_content(defs)
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	var door := _new_door()
	door.set_process(false)
	_investigation(WAIT, door).pressed.emit()
	assert_eq(Game.rules.visitor_at_door(), &"visitor.b", "the wait sent the first away")
	assert_eq(_label("VisitorName", door).text, first.name_key, "the plaque moved on as they went")
	for button: Button in door.find_children("*", "Button", true, false):
		assert_true(button.disabled, "%s answers as they go" % button.name)
	_button("OpenButton", door).pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_OPENED), 0, "opened to someone unseen")
	door._process(Portrait.departure_seconds(Game.rules, &"visitor.a"))
	assert_eq(_label("VisitorName", door).text, second.name_key, "the next one never came")
	assert_false(_button("OpenButton", door).disabled, "the door stayed shut to the next one")


# REGRESSÃO — card #86: the fact list showed whenever the game ran from the
# editor's binary, which is how both of us playtest, and lay under the left
# plaques, cutting their text. It starts hidden, and F3 (debug_facts) shows it
# only in the editor's binary (decided by Matheus on 18/12).
func test_the_fact_list_starts_hidden_and_the_debug_key_shows_it() -> void:
	var facts := _label("Facts")
	assert_false(facts.visible, "the fact list covers the plaques from the start")
	_investigation(DOOR_GAP).pressed.emit()
	_press_f3()
	assert_eq(facts.visible, OS.has_feature("editor"), "F3 did not show it in the editor")
	if facts.visible:
		assert_string_contains(facts.text, "visitor", "shown empty")
	_press_f3()
	assert_false(facts.visible, "F3 did not hide it again")


# REGRESSÃO — card #86: the question that spent the last patience was answered
# as the visitor went, but the plaque moved on to the next one at once, so the
# click on the question seemed to do nothing and the visitor just vanished.
# Since card #89 the question is an option of the talk.
func test_the_plaque_keeps_a_visitor_the_last_option_sent_away_with_their_answer() -> void:
	var first := ContentFixture.visitor(&"visitor.a")
	first.patience = 1
	var who := ContentFixture.choice(&"question.a.who", ContentFixture.line(["line.a.who", "line.a.who.2"]))
	first.greeting = ContentFixture.line(["line.a.greeting"], [who])
	var second := ContentFixture.visitor(&"visitor.b")
	var defs: Array[Resource] = [first, second]
	_add_door_content(defs)
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	var door := _new_door()
	door.set_process(false)
	_button("TalkButton", door).pressed.emit()
	_button("TalkButton", door).pressed.emit()
	door.call(&"_process", DoorScreen.REPLY_GUARD_SECONDS)
	(door.find_child("Replies", true, false).get_child(0) as Button).pressed.emit()
	assert_eq(Game.rules.visitor_at_door(), &"visitor.b", "the option sent the first away")
	assert_eq(_label("VisitorName", door).text, first.name_key, "the plaque moved on as they answered")
	# REGRESSÃO — revisão do #89: de uma resposta em partes, só a primeira
	# aparecia na partida.
	assert_eq(_label("Greeting", door).text, "%s %s" % [tr("line.a.who"), tr("line.a.who.2")], "the answer never showed whole")
	for button: Button in door.find_children("*", "Button", true, false):
		assert_true(button.disabled or button.is_queued_for_deletion(), "%s answers as they go" % button.name)
	door._process(Portrait.departure_seconds(Game.rules, &"visitor.a"))
	assert_eq(_label("VisitorName", door).text, second.name_key, "the next one never came")


# REGRESSÃO — card #113: the option that spent the last patience was answered as
# the visitor went, and nothing said what became of them: "the dialogues just
# end". After the answer is read, the plaque says it, for a human who leaves and
# for an impostor who forces the door.
func test_a_talk_that_ends_the_patience_says_what_became_of_the_visitor() -> void:
	for ending: Array in [[0.0, "ui.door.lost_patience"], [1.0, "ui.door.forced_in"]]:
		var first := ContentFixture.visitor(&"visitor.a", ending[0])
		first.patience = 1
		var who := ContentFixture.choice(&"question.a.who", ContentFixture.line(["line.a.who"]))
		first.greeting = ContentFixture.line(["line.a.greeting"], [who])
		var defs: Array[Resource] = [first]
		_add_door_content(defs)
		Game.content = ContentFixture.db(defs)
		ContentFixture.start_game_at_the_door(SEED)
		_door.free()
		_door = _new_door()
		_door.set_process(false)
		_read_the_line()
		_reply_button("question.a.who.text").pressed.emit()
		assert_eq(_label("Greeting").text, tr("line.a.who"), "the answer comes first")
		var answer := Portrait.answer_seconds(Game.rules, &"visitor.a")
		_door._process(answer - 0.1)
		assert_eq(_label("Greeting").text, tr("line.a.who"), "the answer was cut before it was read")
		_door._process(0.2)
		assert_eq(_label("Greeting").text, ending[1], "nothing says what became of them")
		assert_eq(_label("VisitorName").text, first.name_key)
		_door._process(Portrait.departure_seconds(Game.rules, &"visitor.a") - answer - 0.2)
		assert_eq(_label("VisitorName").text, first.name_key, "gone before what became of them was read")
		_door._process(0.2)
		assert_eq(_label("VisitorName").text, "ui.door.nobody")


# REGRESSÃO — card #113: an action with no line of its own (the gap, the lantern, the wait)
# says at once what became of the visitor it sent away.
func test_an_action_that_ends_the_patience_says_what_became_of_the_visitor() -> void:
	var visitor := ContentFixture.visitor(&"visitor.a", 0.0)
	visitor.patience = 1
	var defs: Array[Resource] = [visitor]
	_add_door_content(defs)
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	_door.free()
	_door = _new_door()
	_door.set_process(false)
	_investigation(DOOR_GAP).pressed.emit()
	assert_eq(Game.rules.encounter_end(&"visitor.a"), FactTypes.VISITOR_LEFT)
	assert_eq(_label("Greeting").text, "ui.door.lost_patience")


# Card #113: what became of them is kept as they go. A run started in the middle
# of the answer no longer knows it, and the plaque would go blank.
func test_a_run_replaced_in_the_middle_of_the_answer_still_says_the_end() -> void:
	var visitor := ContentFixture.visitor(&"visitor.a", 0.0)
	visitor.patience = 1
	var who := ContentFixture.choice(&"question.a.who", ContentFixture.line(["line.a.who"]))
	visitor.greeting = ContentFixture.line(["line.a.greeting"], [who])
	var defs: Array[Resource] = [visitor]
	_add_door_content(defs)
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	_door.free()
	_door = _new_door()
	_door.set_process(false)
	_read_the_line()
	_reply_button("question.a.who.text").pressed.emit()
	var answer := Portrait.answer_seconds(Game.rules, &"visitor.a")
	ContentFixture.start_game_at_the_door(SEED + 1)
	_door._process(answer + 0.1)
	assert_eq(_label("Greeting").text, "ui.door.lost_patience")


# REGRESSÃO — review of #83, finding 5: the plaques stayed over the view of a
# player who left the door while an action (the lightning then) took its
# visitor.
func test_leaving_during_a_departure_takes_the_plaques_down() -> void:
	var first := ContentFixture.visitor(&"visitor.a")
	first.patience = 1
	var defs: Array[Resource] = [first, ContentFixture.visitor(&"visitor.b")]
	_add_door_content(defs)
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	var door := _new_door()
	door.set_process(false)
	_investigation(WAIT, door).pressed.emit()
	door.call(&"leave_door")
	assert_false(door.find_child("Plaque", true, false).visible, "the plaques stayed up on the bench")


# Was (review of #83, finding 2): the way home stood at the door, so a
# controller reached it while someone knocked. Since card #103 it is only on the
# map (decided by Leonardo on 19/12), which a controller opens anywhere with
# View: at the door the moment is the visitor's.
func test_the_way_home_is_on_the_map_not_at_the_door() -> void:
	assert_null(_door.find_child("ReturnButton", true, false), "the door offers the way home")
	for button: Button in _door.find_children("*", "Button", true, false):
		assert_ne(button.text, "ui.refuge.return", "%s sends the carriage home" % button.name)


# On the bench a knock leaves the focus off the way home: A goes to the door,
# and the pointer must not stand by a plaque A does not press.
# Was: on the bench a knock left the way home unfocused, since A went to the
# door. Since card #88, walking, nothing of the door holds the focus at all.
func test_walking_no_door_button_holds_the_focus() -> void:
	_door.free()
	_door = _new_door(false)
	_button("OpenButton").grab_focus()
	Game.state_changed.emit()
	await wait_process_frames(2)
	var focused := get_viewport().gui_get_focus_owner()
	assert_false(focused != null and _door.is_ancestor_of(focused), "%s holds the focus" % focused)
	_press_a()
	assert_false(_at_door(), "A went to the door from anywhere")
	assert_eq(Game.rules.state.facts.count(FactTypes.DOOR_OPENED), 0)


# REGRESSÃO — review of #34, block 2, finding 9: a replaced run kept speaking
# through Game's signals.
func test_a_replaced_run_no_longer_speaks_through_game() -> void:
	var old := Game.rules
	ContentFixture.start_game_at_the_door(SEED + 1)
	Knocks.everyone(Game.rules)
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


# Card #89: the talk starts on Talk (or a click on the visitor), which the focus
# comes to; until then the visitor says nothing, and asking and waiting are no
# plaques of their own with a visitor who talks.
func test_talk_starts_the_conversation_with_the_greeting() -> void:
	_meet_the_mother()
	assert_eq(_label("Greeting").text, "", "the visitor spoke before the player turned to talk")
	assert_true(_button("TalkButton").is_visible_in_tree())
	assert_eq(_button("TalkButton").text, "ui.door.talk")
	assert_false(_investigation(ASK).is_visible_in_tree(), "asking is a plaque beside the talk")
	assert_false(_investigation(WAIT).is_visible_in_tree(), "waiting is a plaque beside the talk")
	assert_true(_investigation(DOOR_GAP).is_visible_in_tree(), "the gap left with asking")
	_button("TalkButton").pressed.emit()
	assert_eq(_label("Greeting").text, "visitor.mother.greeting")
	assert_eq(Game.rules.state.facts.size(), 0, "talking chose something")


# The options come only once the line is read: a click (Go on) completes it.
func test_the_options_come_once_the_line_is_read() -> void:
	_meet_the_mother()
	_button("TalkButton").pressed.emit()
	assert_false(_label_or_box("Replies").visible, "the options came over the line being spelled")
	assert_eq(_button("TalkButton").text, "ui.door.go_on")
	_button("TalkButton").pressed.emit()
	assert_eq(_label("Greeting").visible_ratio, 1.0)
	assert_true(_label_or_box("Replies").visible)
	assert_false(_button("TalkButton").visible, "Go on with nothing more to read")
	assert_eq(_reply_texts(), [
		"question.mother.who.text", "question.mother.is_he_ok.text", "question.mother.why_alone.text",
		"choice.mother.calm.text", "ui.door.say_nothing", "ui.door.end_talk",
	])
	await wait_frames(2)
	assert_eq(get_viewport().gui_get_focus_owner(), _reply_button("question.mother.who.text"), "a controller does not reach the options")


func test_only_the_contradictory_reply_reveals_the_story_clue() -> void:
	_meet_the_mother()
	var visitor: VisitorInstance = Game.rules.state.visitors[&"visitor.mother"]
	visitor.nature = VisitorInstance.IMPOSTOR
	visitor.tells.assign([&"tell.story_changes"])
	_read_the_line()
	_reply_button("question.mother.who.text").pressed.emit()
	assert_false(Game.rules.seen_tells(&"visitor.mother").has(&"tell.story_changes"))
	_read_the_line()
	_reply_button("question.mother.why_alone.text").pressed.emit()
	assert_eq(_label("Greeting").text, "question.mother.why_alone.slip")
	assert_true(Game.rules.seen_tells(&"visitor.mother").has(&"tell.story_changes"))


func test_the_answer_carries_the_voice_clues_only_after_asking() -> void:
	_meet_the_mother()
	var visitor: VisitorInstance = Game.rules.state.visitors[&"visitor.mother"]
	visitor.nature = VisitorInstance.IMPOSTOR
	visitor.tells.assign([VisitorVoice.SLIP, VisitorVoice.MISPLACED, VisitorVoice.DOUBLE])
	_read_the_line()
	assert_false(_label("Sense").visible)
	_reply_button("question.mother.who.text").pressed.emit()
	assert_true(_label("Sense").visible)
	for key: String in ["ui.door.near_voice", "ui.door.double_voice", "ui.door.pitch_slips"]:
		assert_string_contains(_label("Sense").text, tr(key))
	var voice := _door.find_child("Voice", true, false) as VisitorVoice
	assert_eq(voice.bus, VisitorVoice.NEAR_BUS)
	_read_the_line()
	Game.rules.submit(OpenDoor.new(&"visitor.mother"))
	_door._process(Portrait.departure_seconds(Game.rules, &"visitor.mother") + 1.0)
	assert_false(_label("Sense").visible)


func test_rain_clue_is_visible_even_when_the_spoken_line_does_not_change() -> void:
	var visitor: VisitorInstance = Game.rules.state.visitors[TEST_VISITOR]
	visitor.nature = VisitorInstance.IMPOSTOR
	visitor.tells.assign([&"tell.rain_does_not_wet"])
	Game.rules.state.weather = RunState.WEATHER_RAIN
	_investigation(DOOR_GAP).pressed.emit()
	assert_true(_label("Sense").visible)
	assert_eq(_label("Sense").text, tr("ui.door.dry_face"))
	Game.rules.state.weather = RunState.WEATHER_DRY
	_door.call(&"_refresh")
	assert_false(_label("Sense").visible)


func test_an_option_chosen_is_answered_with_the_next_line() -> void:
	_meet_the_mother()
	_read_the_line()
	_reply_button("question.mother.who.text").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.QUESTION_ASKED, {"question": &"question.mother.who"}), 1)
	assert_eq(_label("Greeting").text, "question.mother.who.answer")
	assert_false(_label_or_box("Replies").visible, "the old options stayed over the new line")
	var previous := TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	assert_eq(_shown("Greeting"), "Só a mãe dele.")
	TranslationServer.set_locale(previous)


# A line in pages goes on page by page, and the options wait for the last one.
func test_a_line_in_pages_goes_on_by_the_click() -> void:
	_meet_the_mother()
	_read_the_line()
	_reply_button("choice.mother.calm.text").pressed.emit()
	_read_the_line()
	_reply_button("question.mother.his_name.text").pressed.emit()
	assert_eq(_label("Greeting").text, "question.mother.his_name.answer")
	_read_the_line()
	assert_false(_label_or_box("Replies").visible, "the options came before the last page")
	assert_true(_button("TalkButton").visible, "no way on to the next page")
	_button("TalkButton").pressed.emit()
	assert_eq(_label("Greeting").text, "line.mother.name.2")
	_read_the_line()
	assert_true(_label_or_box("Replies").visible)


# The opening joins the options like any other, with no sign (card #79).
func test_the_posture_adds_the_opening_to_the_options_unmarked() -> void:
	_meet_the_mother()
	_read_the_line()
	_reply_button("choice.mother.calm.text").pressed.emit()
	_read_the_line()
	assert_eq(_reply_texts(), [
		"question.mother.is_he_ok.text", "question.mother.his_name.text", "ui.door.say_nothing", "ui.door.end_talk",
	])
	var buttons := _label_or_box("Replies").get_children()
	for button: Button in buttons:
		assert_eq(button.theme_type_variation, buttons[0].theme_type_variation, "%s looks different" % button.name)
		assert_eq(button.modulate, buttons[0].modulate, "%s looks different" % button.name)
	_reply_button("question.mother.his_name.text").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.OPENED_UP, {"visitor": &"visitor.mother"}), 1)


# The "…" is the silence of waiting (card #90): every plaque off for a while,
# the line kept, and the options back after it.
func test_saying_nothing_keeps_the_player_quiet_and_the_line() -> void:
	_meet_the_mother()
	_door.set_process(false)
	_read_the_line()
	_reply_button("ui.door.say_nothing").pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.INVESTIGATED, {"action": WAIT}), 1)
	assert_false(_label_or_box("Replies").visible, "the options stay up in the silence")
	assert_true(_button("OpenButton").disabled, "a choice answers in the silence")
	assert_eq(_label("Greeting").text, "visitor.mother.greeting")
	_door.call(&"_process", DoorScreen.WAIT_SECONDS * 1.1)
	assert_true(_label_or_box("Replies").visible, "the options never came back")
	assert_eq(_label("Greeting").visible_ratio, 1.0, "the same line was spelled again")


# A silence keeps the line, so its last page stays read: the player is not sent
# back to its first page.
func test_saying_nothing_keeps_the_page_of_a_line_in_pages() -> void:
	_meet_the_mother()
	_door.set_process(false)
	_read_the_line()
	_reply_button("choice.mother.calm.text").pressed.emit()
	_read_the_line()
	_reply_button("question.mother.his_name.text").pressed.emit()
	_read_the_line()
	_button("TalkButton").pressed.emit()
	_read_the_line()
	_reply_button("ui.door.say_nothing").pressed.emit()
	_door.call(&"_process", DoorScreen.WAIT_SECONDS * 1.1)
	assert_eq(_label("Greeting").text, "line.mother.name.2", "the silence sent the line back to its first page")
	assert_true(_label_or_box("Replies").visible)


func test_ending_the_talk_leaves_the_investigations_and_the_choices() -> void:
	_meet_the_mother()
	_read_the_line()
	_reply_button("ui.door.end_talk").pressed.emit()
	assert_false(_label_or_box("Replies").visible)
	assert_false(_button("TalkButton").visible, "the talk starts again")
	assert_eq(_label("Greeting").text, "")
	assert_false(_investigation(DOOR_GAP).disabled)
	assert_false(_button("OpenButton").disabled)
	# REGRESSÃO — revisão do #89: o "…" saía com a conversa, e esperar sumia.
	assert_true(_investigation(WAIT).is_visible_in_tree(), "waiting went with the talk")
	assert_false(_investigation(WAIT).disabled)
	assert_false(_investigation(ASK).is_visible_in_tree(), "asking with the talk over")


# REGRESSÃO — revisão do #89: a tela só recomeçava a conversa quando outro
# visitante batia, e quem seguia batendo no dia seguinte (um encontro novo,
# card #94) falava sozinho, sem o jogador pedir.
func test_a_new_day_starts_the_screen_s_talk_over() -> void:
	for chosen: bool in [false, true]:
		_meet_the_mother()
		_read_the_line()
		# With nothing chosen the turn count stays at 0 across the night: only the
		# day tells the encounters apart.
		if chosen:
			_reply_button("question.mother.who.text").pressed.emit()
		assert_true(Game.submit(StartNextDay.new()))
		assert_eq(Game.rules.visitor_at_door(), &"visitor.mother")
		assert_eq(_label("Greeting").text, "", "the visitor spoke before the player turned to talk (chosen: %s)" % chosen)
		assert_eq(_button("TalkButton").text, "ui.door.talk")


# A run loaded in the middle of the dialogue (the lesson of #88: the screen built
# from a state kept elsewhere): the door opens unspoken, and Talk brings the
# line where the dialogue stands, not the greeting.
func test_a_door_opened_mid_dialogue_talks_from_where_it_stands() -> void:
	_meet_the_mother()
	Game.submit(Choose.new(&"visitor.mother", &"question.mother.who"))
	_door.free()
	_door = _new_door()
	assert_eq(_label("Greeting").text, "")
	assert_eq(_button("TalkButton").text, "ui.door.talk")
	_button("TalkButton").pressed.emit()
	assert_eq(_label("Greeting").text, "question.mother.who.answer")


# REGRESSÃO — revisão do #89: uma fala nova com o mesmo texto da anterior não
# era soletrada de novo: vinha inteira e sem voz.
func test_a_new_line_with_the_same_text_is_spelled_again() -> void:
	var visitor := ContentFixture.visitor(&"visitor.a")
	var again := ContentFixture.choice(&"choice.a.again", ContentFixture.line(["line.a.same"]))
	visitor.greeting = ContentFixture.line(["line.a.same"], [again])
	var defs: Array[Resource] = [visitor]
	_add_door_content(defs)
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	_door.free()
	_door = _new_door()
	_read_the_line()
	assert_eq(_label("Greeting").visible_ratio, 1.0)
	_reply_button("choice.a.again.text").pressed.emit()
	assert_lt(_label("Greeting").visible_ratio, 1.0, "the new line came whole")


# REGRESSÃO — review of #79: when the offer changed (the lantern takes the
# opening away), the focus stayed on a button freed at the end of the frame,
# and a controller lost the plaque. Since card #89 the offer is the talk's.
func test_a_controller_keeps_a_button_when_the_options_change() -> void:
	_meet_the_mother()
	_read_the_line()
	_reply_button("choice.mother.calm.text").pressed.emit()
	_read_the_line()
	await wait_frames(2)
	assert_eq(get_viewport().gui_get_focus_owner(), _reply_button("question.mother.is_he_ok.text"))
	_investigation(LANTERN).pressed.emit()
	assert_eq(_reply_texts(), ["question.mother.is_he_ok.text", "ui.door.say_nothing", "ui.door.end_talk"])
	await wait_frames(2)
	var focused := get_viewport().gui_get_focus_owner()
	assert_not_null(focused, "nothing holds the focus")
	if focused != null:
		assert_true(_door.is_ancestor_of(focused) and not (focused as Button).disabled)


# The lamplighter knocks before the mother (id order): the talk with him is not
# the talk with her, who starts unspoken.
func test_a_new_visitor_starts_without_talk() -> void:
	_meet_the_mother(["lamplighter"])
	_read_the_line()
	# Ignored: held, he would force the door (card #94).
	_button("IgnoreButton").pressed.emit()
	assert_eq(Game.rules.visitor_at_door(), &"visitor.mother")
	_door._process(Portrait.departure_seconds(Game.rules, &"visitor.lamplighter"))
	assert_eq(_label("VisitorName").text, "visitor.mother.name")
	assert_false(_label_or_box("Replies").visible)
	assert_eq(_label("Greeting").text, "")
	assert_eq(_button("TalkButton").text, "ui.door.talk")


# Giving the lamplighter oil (card #89) sends him away satisfied: the plaque keeps
# him while he says his thanks.
# REGRESSÃO — revisão do #89: o foco caía na primeira opção, e na fala da
# abertura do acendedor ela é dar o óleo, que manda o visitante embora.
func test_the_focus_never_comes_to_an_option_that_decides() -> void:
	_meet_the_mother(["lamplighter"])
	_read_the_line()
	_reply_button("question.lamplighter.what_you_want.text").pressed.emit()
	_investigation(DOOR_GAP).pressed.emit()
	_read_the_line()
	_reply_button("question.lamplighter.how_many_lamps.text").pressed.emit()
	_read_the_line()
	_button("TalkButton").pressed.emit()
	_read_the_line()
	assert_eq(_reply_texts()[0], "choice.lamplighter.give_oil.text", "the first option is no longer the gift")
	await wait_frames(2)
	assert_eq(get_viewport().gui_get_focus_owner(), _reply_button("ui.door.say_nothing"), "the focus came to the gift")


func test_the_oil_given_is_thanked_as_the_visitor_goes() -> void:
	_meet_the_mother(["lamplighter"])
	_door.set_process(false)
	var oil := Game.rules.oil_left()
	_read_the_line()
	_reply_button("choice.lamplighter.give_oil.text").pressed.emit()
	assert_eq(Game.rules.oil_left(), oil - 3)
	assert_eq(Game.rules.visitor_at_door(), &"visitor.mother")
	assert_eq(_label("VisitorName").text, "visitor.lamplighter.name", "the plaque moved on as he thanked")
	assert_eq(_label("Greeting").text, tr("line.lamplighter.thanks"))


# REGRESSÃO — review of #192: the parting read the line's own pages, and a slip in
# it would never have been said.
func test_the_thanks_of_an_impostor_can_slip() -> void:
	_meet_the_mother(["lamplighter"])
	_door.set_process(false)
	_read_the_line()
	_reply_button("choice.lamplighter.give_oil.text").pressed.emit()
	var visitor: VisitorInstance = Game.rules.state.visitors[&"visitor.lamplighter"]
	var thanks := Game.content.choice(&"choice.lamplighter.give_oil").next
	thanks.slip_page_keys = ["line.lamplighter.no_oil"] as Array[String]
	thanks.slip_tell = Game.content.tell(&"tell.story_changes")
	visitor.nature = VisitorInstance.IMPOSTOR
	visitor.tells = [&"tell.story_changes"] as Array[StringName]
	var said := Portrait.parting_text(Game.rules, &"visitor.lamplighter")
	thanks.slip_page_keys = [] as Array[String]
	thanks.slip_tell = null
	assert_eq(said, tr("line.lamplighter.no_oil"))


func test_the_talk_is_translated() -> void:
	for language: String in ["pt_BR", "en"]:
		var translation := load("res://i18n/%s.po" % language) as Translation
		for key: String in ["ui.door.talk", "ui.door.go_on", "ui.door.say_nothing", "ui.door.end_talk"]:
			assert_ne(String(translation.get_message(key)), "", "%s has no %s" % [key, language])


func test_a_visitor_without_a_talk_is_asked_at_once() -> void:
	_investigation(ASK).pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.INVESTIGATED, {"visitor": TEST_VISITOR, "action": ASK}), 1)
	assert_false(_label_or_box("Replies").visible)
	assert_false(_button("TalkButton").visible, "Talk with one who does not talk")
	assert_true(_investigation(ASK).disabled, "asked already this encounter")


# The mother of content/regions/feira knocks instead of the test visitor, after
# the others named, which come in id order.
func _meet_the_mother(before: Array[String] = []) -> void:
	var defs: Array[Resource] = []
	for key: String in before + ["mother"] as Array[String]:
		defs.append(load("res://content/regions/feira/visitor_%s.tres" % key))
		defs.append(load("res://content/regions/feira/portrait_%s.tres" % key))
	_add_door_content(defs)
	Game.content = ContentDB.from_defs(defs, load("res://i18n/pt_BR.po") as Translation)
	assert_eq(Game.content.errors, PackedStringArray())
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	_door.free()
	_door = _new_door()
	if before.is_empty():
		assert_eq(Game.rules.visitor_at_door(), &"visitor.mother")


func _press_f3() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_F3
		event.pressed = pressed
		get_viewport().push_input(event)


func _press_a() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = JOY_BUTTON_A
		event.pressed = pressed
		get_viewport().push_input(event)


func _label_or_box(node_name: String) -> Control:
	return _door.find_child(node_name, true, false) as Control


# Starts the talk if it has not, and completes the page being spelled, then lets
# the guard on the options pass: the player's clicks on the visitor, and a pause.
func _read_the_line() -> void:
	if _button("TalkButton").visible and _button("TalkButton").text == "ui.door.talk":
		_button("TalkButton").pressed.emit()
	if _button("TalkButton").visible:
		_button("TalkButton").pressed.emit()
	_door.call(&"_process", DoorScreen.REPLY_GUARD_SECONDS)


func _reply_texts() -> Array[String]:
	var texts: Array[String] = []
	for button: Button in _label_or_box("Replies").get_children():
		if not button.is_queued_for_deletion():
			texts.append(button.text)
	return texts


func _reply_button(text: String) -> Button:
	for button: Button in _label_or_box("Replies").get_children():
		if button.text == text and not button.is_queued_for_deletion():
			return button
	fail_test("no option %s in %s" % [text, _reply_texts()])
	return null


# The player usually brings the lantern: without it the door does not offer to
# raise it (card #88).
func _new_door(at_door := true) -> Control:
	var door: Control = (load(DOOR_SCENE) as PackedScene).instantiate()
	add_child_autofree(door)
	door.set(&"lantern_in_hand", true)
	if at_door:
		door.call(&"go_to_door")
	return door


# The actions taken from the door: one with a post of its own is taken there.
func _door_actions() -> Array[InvestigationDef]:
	var actions: Array[InvestigationDef] = []
	for action: InvestigationDef in Game.content.investigations():
		if action.post == &"":
			actions.append(action)
	return actions


# Whether the player stands at the door, as the screen shows it: the plaques up.
func _at_door() -> bool:
	return _label_or_box("Plaque").visible


func _push_action(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)


func _label(node_name: String, door: Node = _door) -> Label:
	return door.find_child(node_name, true, false) as Label


func _button(node_name: String, door: Node = _door) -> Button:
	return door.find_child(node_name, true, false) as Button


# The investigation buttons are made from content, one per action, and carry
# the action's id.
func _investigation(action_id: StringName, door: Node = _door) -> Button:
	for button: Node in door.find_children("*", "Button", true, false):
		if button is InvestigationButton and (button as InvestigationButton).action_id == action_id:
			return button as Button
	return null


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


# The door's real actions and questions, after the defs a test brings.
# A door where visitor.a forces it when held.
func _forcing_door() -> void:
	var forcing := ContentFixture.visitor(&"visitor.a")
	forcing.held_reaction = VisitorDef.HELD_FORCES
	Game.content = ContentFixture.db([forcing])
	ContentFixture.start_game_at_the_door(SEED)
	_door.free()
	_door = _new_door()
	_door.set_process(false)


func _contest() -> Node:
	return _door.get_node("HoldContest")


func _press(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _add_door_content(defs: Array[Resource]) -> void:
	for folder: String in DOOR_CONTENT:
		for file: String in ResourceLoader.list_directory(folder):
			defs.append(load(folder.path_join(file)))


# Card #90 (decided by Leonardo on 18/12): waiting keeps the player quiet for a
# few seconds, with every plaque off, while the time runs and may bring a
# lightning; then it is offered again, since each wait is another chance.
func test_waiting_keeps_the_plaques_off_for_a_while_then_offers_it_again() -> void:
	_door.set_process(false)
	_investigation(WAIT).pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.INVESTIGATED, {"action": WAIT}), 1)
	for button: Button in _door.find_children("*", "Button", true, false):
		if button.is_visible_in_tree():
			assert_true(button.disabled, "%s answers while the player waits" % button.name)
	_door.call(&"_process", DoorScreen.WAIT_SECONDS * 0.9)
	assert_true(_button("OpenButton").disabled, "the silence ended early")
	_door.call(&"_process", DoorScreen.WAIT_SECONDS * 0.2)
	assert_false(_button("OpenButton").disabled, "the silence never ended")
	assert_false(_investigation(WAIT).disabled, "waiting is taken once an encounter")
	assert_eq(_row_of(WAIT).modulate.a, 1.0, "waiting is offered unseen (review of #144)")
	_investigation(WAIT).pressed.emit()
	assert_eq(Game.rules.state.facts.count(FactTypes.INVESTIGATED, {"action": WAIT}), 2)


# The silence is the screen's, and the core may move the door on meanwhile (a
# hold from the map, a new day): the next visitor finds the plaques on.
func test_a_new_visitor_ends_the_silence() -> void:
	var defs: Array[Resource] = [ContentFixture.visitor(&"visitor.a"), ContentFixture.visitor(&"visitor.b")]
	_add_door_content(defs)
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	var door := _new_door()
	door.set_process(false)
	_investigation(WAIT, door).pressed.emit()
	assert_true(_button("OpenButton", door).disabled)
	Game.submit(HoldDoor.new(&"visitor.a"))
	assert_eq(Game.rules.visitor_at_door(), &"visitor.b")
	# Shorter than the wait's silence, which the new visitor ends.
	door._process(Portrait.departure_seconds(Game.rules, &"visitor.a"))
	assert_false(_button("OpenButton", door).disabled, "the silence outlived its visitor")
