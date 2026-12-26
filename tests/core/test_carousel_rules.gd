# The carousel turns only with the lantern out, and the mask it carries is hooked
# only then (card #175).
extends GutTest

const MASK := &"find.mask"
const HERE := &"stop.feira.carousel"
const ROADS := [&"road.feira.gate_mask_theater", &"road.feira.mask_theater_carousel"]


func _at_carousel(siege := &"stop.feira.camp") -> RunRules:
	var rules := RunRules.start(ContentDB.load_dir(), 4)
	rules.submit(EnterRegion.new(&"region.feira"))
	rules.state.regions[&"region.feira"].siege_stop = siege
	for road: StringName in ROADS:
		Ride.take(rules, road)
	rules.state.next_knock = RunState.NO_KNOCK
	rules.state.next_lightning = RunState.NO_LIGHTNING
	rules.state.pursuit = Pursuit.new()
	return rules


func _whole_turn(rules: RunRules) -> int:
	return rules.turn_length()


func test_the_mask_is_seen_from_the_arrival_and_out_of_the_hooks_reach_in_the_light() -> void:
	var rules := _at_carousel()
	assert_eq(rules.current_stop(), HERE)
	assert_true(rules.lantern_burns())
	assert_has(rules.finds_in_plain_sight(), MASK)
	rules.submit(SearchStop.new(&"investigation.lantern"))
	rules.submit(SearchStop.new(&"investigation.periscope"))
	assert_does_not_have(rules.finds_to_hook(), MASK)
	assert_false(rules.submit(PullHook.new(MASK, 1.0)))
	assert_false(rules.has_show_piece(&"mask"))


func test_a_lightning_does_not_hand_the_mask_over_in_the_light() -> void:
	var rules := _at_carousel()
	rules.state.facts.record(FactTypes.LIGHTNING_STRUCK, 1, {"stop": HERE})
	assert_does_not_have(rules.finds_to_hook(), MASK)


func test_in_the_dark_the_hook_takes_the_mask_with_no_search() -> void:
	var rules := _at_carousel()
	rules.submit(PutOutLantern.new())
	assert_true(rules.can_throw_hook())
	assert_has(rules.finds_to_hook(), MASK)
	rules.submit(PullHook.new(MASK, 1.0))
	if rules.held_by() != &"":
		rules.submit(InsistHook.new(1.0))
	assert_true(rules.has_show_piece(&"mask"))
	assert_does_not_have(rules.finds_to_hook(), MASK)


func test_it_stands_in_the_light_and_goes_round_in_the_dark() -> void:
	var rules := _at_carousel()
	rules.submit(PassTime.new(50))
	assert_eq(rules.turn_share(), 0.0)
	rules.submit(PutOutLantern.new())
	var whole := _whole_turn(rules)
	assert_gt(whole, 0)
	@warning_ignore("integer_division")
	rules.submit(PassTime.new(whole / 2))
	assert_almost_eq(rules.turn_share(), 0.5, 0.01)
	rules.submit(PassTime.new(whole))
	assert_almost_eq(rules.turn_share(), 0.5, 0.01)


func test_with_the_light_back_it_only_ends_the_turn() -> void:
	var rules := _at_carousel()
	rules.submit(PutOutLantern.new())
	var whole := _whole_turn(rules)
	rules.submit(PassTime.new(whole - 10))
	rules.submit(LightLantern.new())
	assert_true(rules.lantern_burns())
	rules.submit(PassTime.new(5))
	assert_gt(rules.turn_share(), 0.9)
	rules.submit(PassTime.new(20))
	assert_eq(rules.turn_share(), 0.0)


# The oil may end in the middle of a long step.
func test_a_long_step_turns_it_as_far_as_many_short_ones() -> void:
	var per_oil := roundi(ContentDB.load_dir().balance().seconds_per_oil * PassTime.STEPS_PER_SECOND)
	for oil_steps: int in [per_oil - 100, per_oil - 107]:
		var long := _at_carousel()
		var short := _at_carousel()
		for rules: RunRules in [long, short]:
			rules.state.oil = 1
			rules.state.oil_steps = oil_steps
		long.submit(PassTime.new(400))
		for step: int in 400:
			short.submit(PassTime.new(1))
		assert_false(long.lantern_burns())
		assert_gt(long.turn_share(), 0.0)
		assert_eq(long.state.to_dict(), short.state.to_dict())


func test_nothing_turns_on_the_road_nor_at_a_stop_that_stands() -> void:
	var rules := _at_carousel()
	rules.submit(PutOutLantern.new())
	rules.submit(PassTime.new(40))
	assert_gt(rules.turn_share(), 0.0)
	rules.submit(TravelRoad.new(&"road.feira.carousel_ferris_wheel"))
	assert_eq(rules.turn_share(), 0.0)
	Ride.arrive(rules)
	rules.submit(PassTime.new(40))
	assert_eq(rules.state.turn_steps, 0)


func test_the_turn_survives_a_save() -> void:
	var rules := _at_carousel()
	rules.submit(PutOutLantern.new())
	rules.submit(PassTime.new(33))
	var share := rules.turn_share()
	rules = RunRules.new(ContentDB.load_dir(), RunSave.from_text(RunSave.to_text(rules.state)))
	assert_eq(rules.turn_share(), share)
	assert_has(rules.finds_to_hook(), MASK)
