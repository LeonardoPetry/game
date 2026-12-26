# The page the run ends on (card #50; docs/brainstorm.md, "A última noite").
#
# The tree is never left paused at the end of a test: GUT runs inside it. Its own
# waits stop with the tree too, so the ones here are the engine's.
extends GutTest

const MORNING_SCENE := "res://game/refuge/morning.tscn"
const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261222
const MOTHER := &"visitor.mother"
const BRIDE := &"visitor.bride"
const LAMPLIGHTER := &"visitor.lamplighter"
const BOY := &"visitor.masked_boy"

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
	Game.content = OldRing.content()


func after_each() -> void:
	get_tree().paused = false


func test_graft_is_visible_only_after_the_choice_and_leaves_with_the_run() -> void:
	Game.start_run(SEED)
	Game.submit(EnterRegion.new(&"region.feira"))
	Game.submit(ReturnToRefuge.new())
	Game.submit(FeedCarriage.new("1", "keepsake"))
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	var fittings := main.get_node("WorldView/World/Carriage/Cabin/Grafts") as CabinGrafts
	assert_null(fittings._eye)
	assert_true(Game.submit(ChooseGraft.new(ChooseGraft.LAMP)))
	assert_true(fittings._eye.visible)
	await _frames(3)
	Game.start_run(SEED)
	assert_false(fittings._eye.visible)


func test_the_floor_opens_once_and_departure_asks_before_taking_food() -> void:
	Game.start_run(SEED)
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	var screen := main.get_node("Interface/Hunger") as HungerScreen
	var floor_mesh := main.get_node("WorldView/World/Carriage/Cabin/Floor") as MeshInstance3D
	assert_true(Game.submit(EnterRegion.new(&"region.feira")))
	assert_true(Game.submit(ReturnToRefuge.new()))
	await _frames(3)
	assert_true(screen.visible)
	assert_not_null(floor_mesh.material_override)
	screen._process(HungerScreen.LESSON_SECONDS)
	assert_null(Game.rules.hunger)
	await _frames(2)
	assert_false(screen.visible)
	assert_true(Game.submit(EnterRegion.new(&"region.feira")))
	Game.rules.state.cargo.append({"find": "find.food", "stop": "stop.feira.camp", "owner": ""})
	assert_true(Game.submit(ReturnToRefuge.new()))
	await _frames(4)
	assert_true(screen.visible)
	assert_true(Rect2(0, 0, 480, 270).encloses((screen.get_child(0) as Control).get_global_rect()))
	(screen._rows.get_child(-1) as Button).pressed.emit()
	assert_true(screen.visible, "answered by the press that brought the carriage back")
	_past_the_guard(screen)
	(screen._rows.get_child(-1) as Button).pressed.emit()
	assert_false(screen.visible)
	(main.get_node("Interface/Departure") as Departure).ask()
	assert_true(screen.visible)
	assert_eq(Game.rules.current_region(), &"")
	(screen._rows.get_child(-1) as Button).pressed.emit()
	assert_eq(Game.rules.state.cargo.size(), 1, "given by the press on the rope")
	_past_the_guard(screen)
	(screen._rows.get_child(-1) as Button).pressed.emit()
	assert_true(Game.rules.state.cargo.is_empty())
	assert_true(Game.rules.can_set_out())
	await _frames(2)


func test_hunger_names_the_loss_and_allows_changing_ones_mind() -> void:
	Game.start_run(SEED)
	Game.submit(EnterRegion.new(&"region.feira"))
	Game.submit(ReturnToRefuge.new())
	Game.submit(FeedCarriage.new("1", "keepsake"))
	Game.submit(EnterRegion.new(&"region.feira"))
	Game.rules.state.visitors[MOTHER].place = VisitorInstance.INSIDE
	Game.submit(ReturnToRefuge.new())
	var screen := HungerScreen.new()
	add_child_autofree(screen)
	await _frames(3)
	_past_the_guard(screen)
	(screen._rows.get_child(-2) as Button).pressed.emit()
	assert_has(Game.rules.at_fire(), MOTHER)
	(screen._rows.get_child(-2) as Button).pressed.emit()
	assert_has(Game.rules.at_fire(), MOTHER)
	(screen._rows.get_child(-2) as Button).pressed.emit()
	(screen._rows.get_child(-1) as Button).pressed.emit()
	assert_does_not_have(Game.rules.at_fire(), MOTHER)
	assert_false(screen.visible)
	await _frames(2)


func test_it_comes_up_only_when_the_run_ends_and_stops_the_game() -> void:
	_back_with({MOTHER: VisitorInstance.HUMAN})
	var page := _page()
	assert_false(page.visible)
	assert_false(get_tree().paused)
	assert_true(Game.submit(SpendLastNight.new()))
	assert_true(page.visible)
	assert_true(get_tree().paused)


func test_each_one_has_a_row_and_the_impostor_a_scene() -> void:
	_back_with({MOTHER: VisitorInstance.IMPOSTOR, BRIDE: VisitorInstance.HUMAN})
	var page := _page()
	Game.submit(SpendLastNight.new())
	assert_eq(_texts(page), [
		"visitor.mother.name", "ui.morning.impostor", "line.mother.morning",
		"visitor.bride.name", "ui.morning.taken",
	])


# Card #160: whom the player gave away on a road is told, and never what they were.
func test_who_was_given_to_the_ringmaster_has_a_row_with_no_nature() -> void:
	_back_with({MOTHER: VisitorInstance.HUMAN, BRIDE: VisitorInstance.IMPOSTOR})
	Game.rules.state.visitors[BRIDE].place = VisitorInstance.LOST
	Game.rules.state.facts.record(FactTypes.RINGMASTER_TOOK, 1, {"visitor": BRIDE, "place": VisitorInstance.INSIDE})
	var page := _page()
	Game.submit(SpendLastNight.new())
	assert_eq(_texts(page), ["visitor.mother.name", "ui.morning.stayed", "visitor.bride.name", "ui.morning.given"])


func test_with_nobody_let_in_it_says_so() -> void:
	_back_with({})
	var page := _page()
	Game.submit(SpendLastNight.new())
	assert_eq(_texts(page), ["ui.morning.nobody"])


# Whoever sat at the fire is gone from it in this same frame: seen under a dark
# still closing, that told who before the page did.
func test_the_dark_is_whole_at_once() -> void:
	_back_with({})
	var page := _page()
	Game.submit(SpendLastNight.new())
	assert_eq((page.get_node("%Dark") as Control).modulate.a, 1.0)
	assert_eq((page.get_node("%Page") as Control).modulate.a, 0.0)


# The press that spent the night is still down when the page comes up.
func test_the_button_waits_for_the_page_to_be_read() -> void:
	_back_with({})
	var page := _page()
	watch_signals(page)
	Game.submit(SpendLastNight.new())
	var button := page.get_node("%AgainButton") as Button
	assert_true(button.disabled)
	_press(page, &"interact")
	assert_signal_not_emitted(page, "again")
	await get_tree().create_timer(MorningScreen.DARK_SECONDS + MorningScreen.WORDS_SECONDS + 0.3).timeout
	assert_false(button.disabled)
	assert_true(button.has_focus())
	_press(page, &"interact")
	assert_signal_emit_count(page, "again", 1)


# REGRESSÃO: interact is the left mouse button too, and a click anywhere on the
# page threw it away unread.
func test_a_click_beside_the_plank_does_not_leave_the_page() -> void:
	_back_with({})
	var page := _page()
	watch_signals(page)
	Game.submit(SpendLastNight.new())
	page._let_leave()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	assert_true(click.is_action_pressed(&"interact"), "the click is interact")
	page._unhandled_input(click)
	assert_signal_not_emitted(page, "again")


# REGRESSÃO: the main scene reloads as it hears `again`, which takes the page out
# of the tree: the event is marked as handled before, or there is no viewport.
func test_the_page_may_leave_the_tree_as_it_is_answered() -> void:
	_back_with({})
	var page := _page()
	Game.submit(SpendLastNight.new())
	page._let_leave()
	page.again.connect(func() -> void: page.get_parent().remove_child(page))
	_press(page, &"interact")
	assert_false(page.is_inside_tree())
	assert_engine_error_count(0)
	page.free()


func test_a_run_loaded_after_its_end_opens_on_the_page() -> void:
	_back_with({})
	Game.submit(SpendLastNight.new())
	assert_true(_page().visible)


# Every row, with the longest texts of the two languages, inside the screen.
func test_the_fullest_page_fits_the_screen() -> void:
	var locale := TranslationServer.get_locale()
	for language: String in ["pt_BR", "en"]:
		TranslationServer.set_locale(language)
		# Everyone the catalog has, all taken in and all impostors.
		var everyone := {}
		for def: VisitorDef in Game.content.visitors():
			everyone[def.id] = VisitorInstance.IMPOSTOR
		_back_with(everyone)
		var page := _page()
		Game.submit(SpendLastNight.new())
		await _frames(3)
		var box := (page.get_node("Page/Box") as Control).get_global_rect()
		assert_true(Rect2(0, 0, 480, 270).encloses(box), "%s: %s" % [language, box])
		var scroll := page.get_node("%Scroll") as ScrollContainer
		var last := (page.get_node("%Rows") as Control).get_children().back() as Control
		scroll.ensure_control_visible(last)
		await _frames(2)
		assert_lte(last.get_global_rect().end.y, scroll.get_global_rect().end.y + 1.0, "%s: the last row is out of reach" % language)
		get_tree().paused = false
		page.free()
	TranslationServer.set_locale(locale)


func test_neither_the_pause_nor_the_map_opens_over_it() -> void:
	_back_with({})
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	Game.submit(SpendLastNight.new())
	for action: StringName in [&"pause", &"interact"]:
		_send(action)
		await _frames(2)
	assert_false((main.get_node("Pause") as CanvasLayer).visible)
	assert_false((main.get_node("Interface/Map") as Control).visible)
	assert_true(get_tree().paused)


func test_asking_for_another_starts_a_new_run() -> void:
	_back_with({})
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	Game.submit(SpendLastNight.new())
	var page := main.get_node("Morning") as MorningScreen
	assert_true(page.visible)
	page.again.emit()
	assert_false(Game.rules.run_ended())
	assert_gt(Game.rules.expeditions_left(), 0)
	assert_false(page.visible)
	assert_false(get_tree().paused)


func _back_with(natures: Dictionary) -> void:
	Game.start_run(SEED)
	for time: int in Game.content.balance().expeditions:
		assert_true(Game.submit(EnterRegion.new(&"region.feira")))
		if time > 0:
			Game.rules.state.cargo.append({"find": "find.food", "stop": "stop.feira.camp", "owner": ""})
		assert_true(Game.submit(ReturnToRefuge.new()))
		assert_true(Game.submit(FeedCarriage.new(str(time + 1), Game.rules.meals()[0])))
	for visitor: VisitorInstance in Game.rules.state.visitors.values():
		visitor.place = VisitorInstance.INSIDE if natures.has(visitor.visitor_id) else VisitorInstance.AWAY
		visitor.nature = natures.get(visitor.visitor_id, VisitorInstance.HUMAN)


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _page() -> MorningScreen:
	var page := (load(MORNING_SCENE) as PackedScene).instantiate() as MorningScreen
	add_child_autofree(page)
	return page


func _texts(page: MorningScreen) -> Array:
	return page.get_node("%Rows").find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)


func _press(page: MorningScreen, action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	page._unhandled_input(event)


func _send(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		get_viewport().push_input(event)


func _past_the_guard(screen: HungerScreen) -> void:
	screen._opened_at = -1000
