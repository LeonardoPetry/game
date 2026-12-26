# The first expedition teaches without a tutorial (card #181): whoever stops getting on is
# helped in three steps, a sound, a creak or a voice, and only then a line of text, and the
# run begins in a dark where the light finds the playbill first. The real catalog in the
# main scene; the help's time is driven by hand. The Game autoload is shared, so its run is
# put back.
# Left out on purpose: whether the help is enough, which only a new player tells (#183).
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261226
const FEIRA := &"region.feira"
const FirstLight := preload("res://game/carriage/first_light.gd")

var _main: Node
var _saved_rules: RunRules


func before_all() -> void:
	_saved_rules = Game.rules


func after_all() -> void:
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


func before_each() -> void:
	Game.start_run(SEED)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	(_main.get_node("Posts") as CabinPosts).drives_mouse = false
	add_child_autofree(_main)
	# The time is the test's.
	_main.get_node("Clock").set_process(false)
	_help().set_process(false)


func test_help_comes_as_a_sound_then_a_creak_then_a_line() -> void:
	watch_signals(_help())
	_help().advance(StuckHelp.STEPS[0] - 0.1)
	assert_signal_not_emitted(_help(), "nudged")
	assert_false(_help().visible)
	_help().advance(0.2)
	assert_signal_emitted_with_parameters(_help(), "nudged", [StuckHelp.SET_OUT, 1])
	assert_false(_help().visible, "a line before the sound had its time")
	_stand_still(StuckHelp.STEPS[1] - StuckHelp.STEPS[0])
	assert_signal_emitted_with_parameters(_help(), "nudged", [StuckHelp.SET_OUT, 2])
	assert_false(_help().visible)
	_stand_still(StuckHelp.STEPS[2] - StuckHelp.STEPS[1])
	assert_true(_help().visible, "still stuck, and nothing says it")
	assert_eq(_help().verb_key, "ui.use.pull_rope")
	assert_signal_emit_count(_help(), "nudged", 2, "the line makes a sound, or a step came twice")


func test_getting_on_puts_the_help_away_at_once() -> void:
	_stand_still(StuckHelp.STEPS[2])
	assert_true(_help().visible)
	assert_true(Game.submit(EnterRegion.new(FEIRA)))
	assert_false(_help().visible, "the line stays after the way was found")
	_help().advance(0.1)
	assert_eq(_help().goal(), StuckHelp.CHOOSE_ROAD)
	_help().advance(StuckHelp.STEPS[0] - 0.2)
	assert_eq(_help().step(), 0, "the time of one thing was counted for the next")


func test_each_place_says_what_leads_on() -> void:
	Game.submit(EnterRegion.new(FEIRA))
	_stand_still(StuckHelp.STEPS[2])
	assert_eq(_help().verb_key, "ui.help.choose_road")
	Game.submit(TravelRoad.new(&"road.feira.to_wreck"))
	_help().advance(0.1)
	assert_eq(_help().goal(), StuckHelp.NONE, "help on the road, where there is only to wait")
	Knocks.first(Game.rules)
	Game.state_changed.emit()
	_stand_still(StuckHelp.STEPS[2])
	assert_eq(_help().goal(), StuckHelp.ANSWER)
	assert_eq(_help().verb_key, "ui.help.answer")
	Game.submit(EnterPost.new(RunState.POST_DOOR))
	assert_false(_help().visible, "still told at the door")


func test_searching_is_not_being_stuck() -> void:
	Game.submit(EnterRegion.new(FEIRA))
	Ride.take(Game, &"road.feira.to_wreck")
	_let_everyone_go()
	_stand_still(StuckHelp.STEPS[0])
	assert_eq(_help().step(), 1)
	Game.fact_recorded.emit(Fact.new(FactTypes.STOP_SEARCHED, 1, {}))
	assert_eq(_help().step(), 0, "whoever searches the stop is told to leave")


func test_time_does_not_count_under_the_map_nor_at_a_post() -> void:
	(_main.get_node("Interface/Map") as Control).show()
	_stand_still(StuckHelp.STEPS[2])
	assert_eq(_help().step(), 0)
	(_main.get_node("Interface/Map") as Control).hide()
	_help().advance(StuckHelp.STEPS[0] + 0.1)
	assert_eq(_help().step(), 1)


# A whole camp to walk and people to talk with: none of it is being stuck.
func test_time_at_the_camp_does_not_count() -> void:
	var walker := _carriage().get_node("Walker") as CabinWalker
	walker.set_physics_process(false)
	walker.global_position = _carriage().to_global(Vector3(0.0, 0.0, -6.0))
	assert_true(walker.outside(), "nothing to compare with")
	_stand_still(StuckHelp.STEPS[2])
	assert_eq(_help().step(), 0)


func test_the_page_out_there_comes_before_leaving() -> void:
	_come_to_the_camp()
	_help().advance(0.1)
	assert_eq(_help().goal(), StuckHelp.PIECE)
	_stand_still(StuckHelp.STEPS[2])
	assert_eq(_help().verb_key, "ui.help.piece")


func test_from_the_second_expedition_on_nobody_is_helped() -> void:
	Game.rules.state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": FEIRA})
	_help().advance(0.1)
	assert_eq(_help().goal(), StuckHelp.SET_OUT, "the second setting out is still of the first lesson")
	Game.rules.state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": FEIRA})
	_stand_still(StuckHelp.STEPS[2])
	assert_eq(_help().goal(), StuckHelp.NONE)
	assert_false(_help().visible)


# Both ropes at a crossroads: one alone would choose for the player.
func test_the_ropes_stir_and_choose_no_side() -> void:
	Game.submit(EnterRegion.new(FEIRA))
	_help().advance(StuckHelp.STEPS[0] + 0.1)
	for rope: String in ["LeftRope", "RightRope"]:
		assert_true((_cabin().get_node(rope) as WindowRope).stirring(), "%s hangs still" % rope)


# The voice has no words, so who plays without sound reads that someone calls.
func test_whoever_waits_at_the_door_calls_once() -> void:
	Knocks.first(Game.rules)
	Game.state_changed.emit()
	_stand_still(StuckHelp.STEPS[1])
	assert_eq((_main.get_node("Interface/JourneyCaption") as Label).text, "ui.journey.call")


func test_the_line_fits_beside_the_lantern_s() -> void:
	(_main.get_node("Posts") as CabinPosts).call(&"_set_lantern_in_hand", true)
	_stand_still(StuckHelp.STEPS[2])
	var locale := TranslationServer.get_locale()
	for language: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(language)
		for verb: String in StuckHelp.VERBS.values() + [StuckHelp.MOVE_ON_KEY, StuckHelp.RETURN_KEY]:
			_help().verb_key = verb
			await wait_process_frames(2)
			var lantern := _main.get_node("Interface/LanternHint") as Control
			assert_true(lantern.visible, "nothing to compare with")
			assert_false(lantern.get_global_rect().intersects(_help().get_global_rect()), "%s: %s over the lantern's" % [language, verb])
	TranslationServer.set_locale(locale)


func test_a_new_run_begins_in_the_dark_and_the_playbill_is_lit_first() -> void:
	var light := _carriage().get_node("FirstLight") as FirstLight
	assert_true(light.busy(), "the run begins with the cabin lit")
	assert_eq(light.cabin(), 0.0)
	assert_eq(light.beam(), 0.0)
	light.advance(FirstLight.FINDS + FirstLight.RISES)
	assert_almost_eq(light.beam(), 1.0, 0.01, "the light does not find the playbill")
	assert_eq(light.cabin(), 0.0, "the cabin before the playbill")
	light.advance(60.0)
	assert_false(light.busy())
	assert_eq(light.cabin(), 1.0)
	assert_eq(light.beam(), 0.0, "the playbill's light stays")


func test_taking_the_lantern_does_not_wait_for_the_light() -> void:
	var light := _carriage().get_node("FirstLight") as FirstLight
	_carriage().set(&"lantern_in_hand", true)
	light.advance(FirstLight.OPENS + 0.1)
	assert_false(light.busy(), "the player carries a lantern that lights nothing")


# Taken in the dark, the light that had not come yet flashed whole on the playbill.
func test_the_lantern_taken_in_the_dark_does_not_flash_the_playbill() -> void:
	var light := _carriage().get_node("FirstLight") as FirstLight
	light.advance(FirstLight.FINDS * 0.5)
	_carriage().set(&"lantern_in_hand", true)
	for step: int in 20:
		light.advance(0.1)
		assert_eq(light.beam(), 0.0)
	assert_gt(light.cabin(), 0.9)


func test_a_run_already_going_opens_lit() -> void:
	Game.submit(EnterRegion.new(FEIRA))
	var other := (load(MAIN_SCENE) as PackedScene).instantiate()
	(other.get_node("Posts") as CabinPosts).drives_mouse = false
	add_child_autofree(other)
	assert_false((other.get_node("WorldView/World/Carriage/FirstLight") as FirstLight).busy())


# --- Helpers ---


# In small steps, as the frames bring it.
func _stand_still(seconds: float) -> void:
	for step: int in ceili(seconds / 0.5) + 1:
		_help().advance(0.5)


func _come_to_the_camp() -> void:
	Game.submit(EnterRegion.new(FEIRA))
	Ride.take(Game, &"road.feira.to_wreck")
	_let_everyone_go()
	Ride.take(Game, &"road.feira.wreck_camp")
	_let_everyone_go()
	# Whoever is still to come would bring it.
	Game.rules.state.next_knock = RunState.NO_KNOCK
	Game.state_changed.emit()


func _let_everyone_go() -> void:
	for visitor: VisitorInstance in Game.rules.state.visitors.values():
		visitor.place = VisitorInstance.AWAY
	Game.rules.state.next_knock = RunState.NO_KNOCK
	Game.state_changed.emit()
	(_main.get_node("Interface/Door") as Control)._process(60.0)


func _help() -> StuckHelp:
	return _main.get_node("Interface/StuckHelp") as StuckHelp


func _carriage() -> Node3D:
	return _main.get_node("WorldView/World/Carriage") as Node3D


func _cabin() -> Node3D:
	return _carriage().get_node("Cabin") as Node3D
