extends GutTest

const ROADS := [&"road.feira.gate_camp", &"road.feira.ferris_wheel_camp", &"road.feira.carousel_ferris_wheel"]
const PROPS := [&"find.page", &"find.rope", &"find.mask"]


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
	var db := ContentDB.load_dir()
	var rules := RunRules.start(db, 4)
	rules.submit(EnterRegion.new(&"region.feira"))
	rules.state.regions[&"region.feira"].siege_stop = &"stop.feira.mask_theater"
	rules.submit(TravelRoad.new(ROADS[0]))
	rules.submit(SearchStop.new(&"investigation.lantern"))
	rules.state.facts.record(FactTypes.FIND_LOST, 1, {"stop": rules.current_stop(), "find": PROPS[0]})
	assert_has(rules.finds_to_hook(), PROPS[0])
	assert_false(rules.has_show_piece(&"page"))
