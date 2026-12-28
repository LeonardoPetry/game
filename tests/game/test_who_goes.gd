# Setting out from the refuge (card #170, game/map/departure.gd) and who goes on the next
# expedition (card #133, game/map/who_goes.gd): the rope
# asks it when somebody sits at the refuge's fire, each row sends its recruit to
# the next place with room, and only setting out again leaves the refuge. The
# rule is the core's (tests/core/test_fire_rules.gd).
extends GutTest

const DEPARTURE_SCENE := "res://game/map/departure.tscn"
const SEED := 20261223
const A := &"visitor.a"
const B := &"visitor.b"
const C := &"visitor.c"

var _window: SubViewport
var _departure: Departure
var _saved_content: ContentDB
var _saved_rules: RunRules
var _saved_locale: String


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules
	_saved_locale = TranslationServer.get_locale()


func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


func after_each() -> void:
	TranslationServer.set_locale(_saved_locale)


func before_each() -> void:
	var defs := ContentFixture.region()
	for id: StringName in [A, B, C]:
		defs.append(ContentFixture.visitor(id, 0.0))
	defs.append_array(ContentFixture.door())
	Game.content = ContentFixture.db(defs)
	Game.start_run(SEED)
	for id: StringName in [A, B, C]:
		Game.rules.state.visitors[id].place = VisitorInstance.AWAY
	_window = SubViewport.new()
	_window.size = WorldView.WORLD_SIZE
	add_child_autofree(_window)
	_departure = (load(DEPARTURE_SCENE) as PackedScene).instantiate()
	_window.add_child(_departure)
	await wait_process_frames(2)


func test_with_nobody_at_the_fire_the_carriage_leaves_at_once() -> void:
	_departure.ask()
	assert_eq(Game.rules.current_region(), ContentFixture.REGION)
	assert_false(_departure.visible)
	assert_false(_who_goes().visible)


func test_setting_out_asks_who_goes_first() -> void:
	await _recruit([A, B])
	_departure.ask()
	assert_eq(Game.rules.current_region(), &"", "it left without asking")
	assert_true(_who_goes().is_visible_in_tree())
	assert_eq(_place(A).text, "ui.who_goes.stays")
	assert_true(_place(A).has_focus(), "a controller has nothing to press")
	assert_null(_row(C), "one who was never recruited is asked for")
	await _wait_the_guard()
	_set_out().pressed.emit()
	assert_eq(Game.rules.current_region(), ContentFixture.REGION)
	assert_false(_who_goes().visible)


# REGRESSÃO — card #133: a quick double press would leave with everybody still staying.
func test_a_double_press_does_not_answer_the_question() -> void:
	await _recruit([A])
	_departure.ask()
	_place(A).pressed.emit()
	assert_eq(Game.rules.travel_place(A), ChooseTraveller.STAYS, "moved by the press that opened it")
	_set_out().pressed.emit()
	assert_eq(Game.rules.current_region(), &"", "it left on the second press of the same gesture")
	assert_true(_who_goes().visible)
	await _wait_the_guard()
	_set_out().pressed.emit()
	assert_eq(Game.rules.current_region(), ContentFixture.REGION)


# The run changes under the open question: it goes, and the plank stays to be pressed.
func test_the_question_goes_when_nobody_is_left_to_choose_for() -> void:
	await _recruit([A, B])
	_departure.ask()
	Game.rules.state.visitors[B].place = VisitorInstance.LOST
	Game.state_changed.emit()
	assert_null(_row(B), "whoever was lost is still asked for")
	assert_true(_who_goes().visible)
	Game.rules.state.visitors[A].place = VisitorInstance.LOST
	Game.state_changed.emit()
	assert_false(_who_goes().visible)
	assert_true(_departure.visible)
	assert_true(_set_out().has_focus(), "a controller has nothing to press")


func test_a_press_moves_them_on_and_comes_round() -> void:
	await _recruit([A])
	_departure.ask()
	await _wait_the_guard()
	for expected: StringName in [VisitorInstance.INSIDE, VisitorInstance.ON_STEP, ChooseTraveller.STAYS]:
		_place(A).pressed.emit()
		assert_eq(Game.rules.travel_place(A), expected)
		assert_eq(_place(A).text, WhoGoes.PLACE_KEYS[expected])
		assert_true(_place(A).has_focus(), "the focus left the row")


func test_a_full_place_is_passed_over_and_the_room_is_told() -> void:
	Game.content.balance().inside_room = 1
	Game.content.balance().step_room = 1
	await _recruit([A, B, C])
	_departure.ask()
	await _wait_the_guard()
	_place(A).pressed.emit()
	_place(B).pressed.emit()
	assert_eq(Game.rules.travel_place(B), VisitorInstance.ON_STEP, "B was sent where there is no room")
	assert_true(_place(C).disabled, "C has nowhere to go")
	assert_eq(_place(C).focus_mode, Control.FOCUS_NONE)
	assert_eq((_departure.get_node("%RoomInside") as Label).text, tr("ui.who_goes.room_inside").format({"taken": 1, "room": 1}))
	assert_eq((_departure.get_node("%RoomOnStep") as Label).text, tr("ui.who_goes.room_on_step").format({"taken": 1, "room": 1}))
	_place(A).pressed.emit()
	assert_eq(Game.rules.travel_place(A), ChooseTraveller.STAYS)
	assert_false(_place(C).disabled, "the place A left is not offered")


func test_each_way_out_of_the_question_leaves_the_carriage_there() -> void:
	await _recruit([A])
	for action: StringName in [&"ui_cancel", &"leave_post"]:
		_departure.ask()
		assert_true(_departure.visible)
		_press(action)
		assert_false(_departure.visible, action)
		assert_false(_who_goes().visible)
		assert_eq(Game.rules.current_region(), &"")


# Everything through the viewport's input, by the actions a controller sends:
# interact on the focused row, down to Set out, and interact again.
func test_a_controller_reaches_every_row_and_sets_out() -> void:
	await _recruit([A, B])
	_departure.ask()
	assert_true(_who_goes().visible)
	# The rows take their places before the player can press again.
	await _wait_the_guard()
	_press(&"interact")
	assert_eq(Game.rules.travel_place(A), VisitorInstance.INSIDE)
	_press(&"ui_down")
	assert_true(_place(B).has_focus(), "down does not reach the next row")
	_press(&"ui_down")
	assert_true(_set_out().has_focus(), "down does not reach Set out")
	_press(&"interact")
	assert_eq(Game.rules.current_region(), ContentFixture.REGION)
	assert_eq(Game.rules.travellers(VisitorInstance.INSIDE), [A] as Array[StringName])


# The longest of the real names, in both languages, everyone at once: the list
# stays on the screen and clear of the keys below.
func test_the_list_of_the_real_visitors_fits_the_screen() -> void:
	_window.free()
	Game.content = _saved_content
	Game.start_run(SEED)
	_window = SubViewport.new()
	_window.size = WorldView.WORLD_SIZE
	add_child_autofree(_window)
	_departure = (load(DEPARTURE_SCENE) as PackedScene).instantiate()
	_window.add_child(_departure)
	var everyone: Array[StringName] = []
	for visitor: VisitorDef in Game.content.visitors():
		everyone.append(visitor.id)
	await _recruit(everyone)
	_departure.ask()
	for language: String in ["pt_BR", "en"]:
		TranslationServer.set_locale(language)
		_departure.propagate_notification(NOTIFICATION_TRANSLATION_CHANGED)
		await wait_process_frames(2)
		var box := _who_goes().get_global_rect()
		assert_true(Rect2(Vector2.ZERO, WorldView.WORLD_SIZE).encloses(box), "%s: %s runs off the screen" % [language, box])
		assert_false(box.intersects((_departure.get_node("Actions") as Control).get_global_rect()), "%s: it covers Set out" % language)
	# Whoever does not fit is still reached (review of #192).
	var last := _place(everyone[-1])
	last.grab_focus()
	await wait_process_frames(2)
	assert_true((_departure.get_node("%Scroll") as Control).get_global_rect().encloses(last.get_global_rect()), "the last row stays out of sight")


# Card #196: before the last night the box asks only of the one who asked for it, and
# the plank ends the run only with it answered.
func test_before_the_last_night_it_asks_whether_who_asks_stays() -> void:
	await _recruit([A, B])
	Game.content.balance().expeditions = 0
	Game.rules._record(FactTypes.IMPOSTOR_UNAWARE, {"visitor": B})
	Game.state_changed.emit()
	await wait_process_frames(2)
	_departure.ask()
	assert_true(_who_goes().is_visible_in_tree())
	assert_eq((_who_goes().get_node("List/Title") as Label).text, RunRules.ASKS_KEY)
	assert_false((_who_goes().get_node("List/Room") as Control).visible)
	assert_null(_row(A), "nobody else is asked about")
	assert_true(_place(B).has_focus())
	assert_eq(_place(B).text, "ui.who_goes.stays")
	await _wait_the_guard()
	_place(B).pressed.emit()
	assert_eq(Game.rules.night_choice(), DecideNight.GOES)
	assert_eq(_place(B).text, "ui.who_goes.leaves")
	# Closed, it asks again before the run ends.
	_press(&"ui_cancel")
	assert_false(_who_goes().visible)
	_departure.ask()
	assert_true(_who_goes().visible)
	assert_false(Game.rules.run_ended())
	await _wait_the_guard()
	_set_out().pressed.emit()
	assert_true(Game.rules.run_ended())


# A run that ends at the theater has no last night (card #179): it asks before the last
# departure, among the others, and going away is one more place of their row.
func test_before_the_last_departure_who_asks_may_also_be_sent_away() -> void:
	await _recruit([A, B])
	Game.content.balance().expeditions = 1
	Game.rules._record(FactTypes.IMPOSTOR_UNAWARE, {"visitor": B})
	Game.state_changed.emit()
	await wait_process_frames(2)
	_departure.ask()
	await _wait_the_guard()
	assert_eq((_who_goes().get_node("List/Title") as Label).text, "ui.who_goes.title")
	assert_not_null(_row(A), "the others are asked about too")
	var words := _who_goes().find_children("Asks", "Label", true, false)
	assert_eq(words.size(), 1, "only one of them asks")
	assert_eq((words[0] as Label).text, RunRules.ASKS_KEY)
	var seen: Array[String] = []
	for press: int in 8:
		_place(B).pressed.emit()
		seen.append(_place(B).text)
		if seen[-1] == "ui.who_goes.leaves":
			break
	assert_has(seen, "ui.who_goes.leaves")
	assert_has(seen, "ui.who_goes.inside")
	assert_eq(Game.rules.night_choice(), DecideNight.GOES)
	_place(B).pressed.emit()
	assert_eq(_place(B).text, "ui.who_goes.stays")


# REGRESSÃO — review of #196: the box takes the focus from the plank, and the second press
# of a quick double one fell on the row and sent them off unasked.
func test_a_double_press_does_not_send_off_who_asks() -> void:
	await _recruit([B])
	Game.content.balance().expeditions = 0
	Game.rules._record(FactTypes.IMPOSTOR_UNAWARE, {"visitor": B})
	Game.state_changed.emit()
	await wait_process_frames(2)
	_departure.ask()
	_place(B).pressed.emit()
	assert_eq(Game.rules.night_choice(), DecideNight.STAYS)
	await _wait_the_guard()
	_place(B).pressed.emit()
	assert_eq(Game.rules.night_choice(), DecideNight.GOES)


# It ends the run for good: the rope alone never does it, nor a quick double press.
func test_the_last_night_is_asked_by_the_plank() -> void:
	await _recruit([A])
	Game.content.balance().expeditions = 0
	Game.state_changed.emit()
	await wait_process_frames(2)
	_departure.ask()
	assert_true(_departure.visible)
	assert_false(_who_goes().visible, "nobody asked to be decided for")
	assert_eq(_set_out().text, "ui.map.end_journey")
	assert_true(_set_out().has_focus())
	_press(&"interact")
	assert_false(Game.rules.run_ended(), "a double press")
	await _wait_the_guard()
	_press(&"interact")
	assert_true(Game.rules.run_ended())
	assert_false(_departure.visible)


# What the carriage and the graft ask comes before the road, and nothing shows over it.
func test_the_hunger_and_the_graft_come_first() -> void:
	watch_signals(_departure)
	Game.rules.hunger = Fact.new(&"hunger", 1, {"expedition": "1", "keepsake": "x"})
	_departure.ask()
	assert_signal_emitted(_departure, "hunger_warning")
	assert_eq(Game.rules.current_region(), &"")
	Game.rules.hunger = null
	assert_signal_not_emitted(_departure, "graft_offered")


# Pulled on the road, by a stale press, it asks nothing.
func test_away_from_the_refuge_it_asks_nothing() -> void:
	await _recruit([A])
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_departure.ask()
	assert_false(_departure.visible)


func _recruit(ids: Array[StringName]) -> void:
	for id: StringName in ids:
		Game.rules.state.visitors[id].place = VisitorInstance.INSIDE
	Game.state_changed.emit()
	await wait_process_frames(2)
	assert_eq(Game.rules.at_fire().size(), ids.size())


func _wait_the_guard() -> void:
	# The guard counts real time, which a slow frame puts behind the tree's timers.
	var until := Time.get_ticks_msec() + int(Departure.GUARD_SECONDS * 1000.0) + 50
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		_window.push_input(event, true)


func _who_goes() -> WhoGoes:
	return _departure.get_node("%WhoGoes")


func _set_out() -> Button:
	return _departure.get_node("%SetOutButton")


func _row(visitor_id: StringName) -> Node:
	return _departure.get_node("%Rows").get_node_or_null(String(visitor_id).replace(".", "_"))


func _place(visitor_id: StringName) -> Button:
	return _row(visitor_id).get_node("Place")
