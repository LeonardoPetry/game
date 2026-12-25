extends GutTest

const ROADS := [&"road.feira.gate_camp", &"road.feira.ferris_wheel_camp", &"road.feira.carousel_ferris_wheel"]
const PROPS := [&"find.page", &"find.rope", &"find.mask"]
const TRADE := &"choice.feira.page_oil"


func _wait_for_page(rules: RunRules) -> StringName:
	assert_does_not_have(rules.finds_in_plain_sight(), PROPS[0])
	rules.submit(PassTime.new(rules.state.next_knock - rules.state.time_of_day))
	var caller := rules.visitor_at_door()
	assert_ne(caller, &"")
	assert_not_null(rules.offered_prop(caller))
	assert_does_not_have(rules.finds_in_plain_sight(), PROPS[0])
	return caller


func _at_camp() -> RunRules:
	var rules := RunRules.start(ContentDB.load_dir(), 4)
	rules.submit(EnterRegion.new(&"region.feira"))
	rules.state.regions[&"region.feira"].siege_stop = &"stop.feira.mask_theater"
	rules.submit(TravelRoad.new(ROADS[0]))
	return rules


func test_boarding_hands_over_the_page_once(on_step: bool = use_parameters([true, false])) -> void:
	var rules := _at_camp()
	var caller := _wait_for_page(rules)
	var answer: Command = LetClimb.new(caller) if on_step else OpenDoor.new(caller)
	rules.submit(answer)
	rules.submit(answer)
	assert_true(rules.has_show_piece(&"page"))
	assert_eq(rules.state.facts.count(FactTypes.FIND_COLLECTED, {"find": PROPS[0]}), 1)
	assert_does_not_have(rules.finds_in_plain_sight(), PROPS[0])


func test_a_forced_entry_brings_the_page_inside() -> void:
	var rules := _at_camp()
	var caller := _wait_for_page(rules)
	var visitor: VisitorInstance = rules.state.visitors[caller]
	visitor.nature = VisitorInstance.IMPOSTOR
	visitor.patience_spent = 100
	rules.submit(Investigate.new(caller, RunRules.DOOR_GAP))
	assert_true(rules.has_show_piece(&"page"))
	assert_eq(visitor.place, VisitorInstance.INSIDE)


func test_trade_needs_the_gap_and_enough_oil_and_survives_a_save() -> void:
	var rules := _at_camp()
	var caller := _wait_for_page(rules)
	assert_does_not_have(rules.choices_offered(caller), TRADE)
	rules.submit(Investigate.new(caller, RunRules.DOOR_GAP))
	rules = RunRules.new(ContentDB.load_dir(), RunSave.from_text(RunSave.to_text(rules.state)))
	rules.state.oil = 1
	rules.submit(Choose.new(caller, TRADE))
	assert_false(rules.has_show_piece(&"page"))
	rules.state.oil = 3
	assert_has(rules.choices_offered(caller), TRADE)
	rules.submit(Choose.new(caller, TRADE))
	assert_eq(rules.oil_left(), 1)
	assert_true(rules.has_show_piece(&"page"))
	assert_eq(rules.visitor_at_door(), &"")
	assert_does_not_have(rules.finds_in_plain_sight(), PROPS[0])


func test_the_three_props_survive_a_save_after_each_catch(siege: StringName = use_parameters([&"stop.feira.camp", &"stop.feira.ferris_wheel", &"stop.feira.carousel", &"stop.feira.mask_theater"])) -> void:
	var db := ContentDB.load_dir()
	assert_eq(db.errors, PackedStringArray())
	var rules := RunRules.start(db, 17)
	rules.submit(EnterRegion.new(&"region.feira"))
	rules.state.regions[&"region.feira"].siege_stop = siege
	for i: int in ROADS.size():
		assert_false(rules.show_complete())
		rules.submit(TravelRoad.new(ROADS[i]))
		if rules.siege_active():
			# Leave the crowd behind, then return on the same road.
			rules.submit(TravelRoad.new(ROADS[i]))
			rules.submit(TravelRoad.new(ROADS[i]))
		if i == 0 and siege == &"stop.feira.camp":
			# Everybody was in the crowd. The page falls without a caller.
			rules.submit(PassTime.new(rules.state.next_knock - rules.state.time_of_day))
			assert_eq(rules.visitor_at_door(), &"")
			assert_has(rules.finds_in_plain_sight(), PROPS[0])
		elif i == 0:
			rules.submit(IgnoreVisitor.new(_wait_for_page(rules)))
			assert_has(rules.finds_in_plain_sight(), PROPS[0])
		rules.submit(SearchStop.new(&"investigation.lantern"))
		assert_has(rules.finds_to_hook(), PROPS[i])
		rules.submit(PullHook.new(PROPS[i], 1.0))
		if rules.held_by() != &"":
			rules.submit(InsistHook.new(1.0))
		assert_does_not_have(rules.finds_to_hook(), PROPS[i])
		rules = RunRules.new(db, RunSave.from_text(RunSave.to_text(rules.state)))
		assert_true(rules.has_show_piece(db.find(PROPS[i]).show_piece))
	assert_true(rules.show_complete())


func test_losing_a_prop_does_not_remove_it_from_the_only_stop_that_has_it() -> void:
	var rules := _at_camp()
	rules.submit(IgnoreVisitor.new(_wait_for_page(rules)))
	rules.submit(SearchStop.new(&"investigation.lantern"))
	rules.state.facts.record(FactTypes.FIND_LOST, 1, {"stop": rules.current_stop(), "find": PROPS[0]})
	assert_has(rules.finds_to_hook(), PROPS[0])
	assert_false(rules.has_show_piece(&"page"))
