extends GutTest

const REGION := &"region.feira"
const CAMP := &"road.feira.gate_camp"
const WHEEL := &"road.feira.ferris_wheel_camp"
const RESERVE := &"find.reserve"

var db: ContentDB


func before_each() -> void:
	db = OldRing.content()
	assert_eq(db.errors, PackedStringArray())


func _second(token: StringName) -> RunRules:
	var rules := RunRules.start(db, 4)
	assert_false(rules.submit(ChooseGraft.new(token)))
	rules.submit(EnterRegion.new(REGION))
	rules.submit(ReturnToRefuge.new())
	assert_false(rules.submit(ChooseGraft.new(token)))
	rules.submit(FeedCarriage.new("1", "keepsake"))
	assert_true(rules.can_graft())
	assert_false(rules.submit(ChooseGraft.new(&"ear")))
	assert_true(rules.submit(ChooseGraft.new(token)))
	assert_false(rules.submit(ChooseGraft.new(ChooseGraft.GLOVE)))
	rules = _reload(rules)
	assert_eq(rules.graft, token)
	assert_true(rules.submit(EnterRegion.new(REGION)))
	# Somebody already came to the door: no road owes the first knock.
	rules.state.facts.record(FactTypes.VISITOR_KNOCKED, 1, {"visitor": &"visitor.mother"})
	rules.state.regions[REGION].siege_stop = &"stop.feira.mask_theater"
	rules.state.pursuit.come(700)
	return rules


func _reload(rules: RunRules) -> RunRules:
	return RunRules.new(db, RunSave.from_text(RunSave.to_text(rules.state)))


func test_same_seed_three_departures() -> void:
	for token: StringName in ChooseGraft.OPTIONS:
		var rules := _second(token)
		assert_true(rules.submit(TravelRoad.new(CAMP)))
		assert_eq(rules.ringmaster_bows(), token == ChooseGraft.LAMP)
		rules.submit(PassTime.new(rules.state.road_left))
		Ride.take(rules, WHEEL)
		assert_true(rules.submit(SearchStop.new(&"investigation.periscope")))
		assert_eq(rules.finds_to_hook().has(RESERVE), token == ChooseGraft.GLOVE)
		if token != ChooseGraft.GLOVE:
			assert_false(rules.submit(PullHook.new(RESERVE, 1.0)))
			continue
		for i: int in db.balance().hold_capacity:
			rules.state.cargo.append({"find": "find.food", "stop": "stop.feira.camp", "owner": ""})
		rules.state.oil = 1
		assert_true(rules.submit(PullHook.new(RESERVE, 1.0)))
		if rules.held_by() != &"":
			rules = _reload(rules)
			assert_true(rules.submit(WindIn.new()))
		rules = _reload(rules)
		assert_eq(rules.oil_left(), 4)
		assert_eq(rules.state.facts.count(FactTypes.ARM_KEPT, {"amount": "1"}), 1)
		assert_true(rules.state.incoming.is_empty())
		assert_false(rules.submit(PullHook.new(RESERVE, 1.0)))


func test_same_road_new_crossing_but_no_second_bow_after_load_or_look() -> void:
	var rules := _second(ChooseGraft.LAMP)
	rules.submit(TravelRoad.new(CAMP))
	assert_true(rules.ringmaster_bows())
	rules = _reload(rules)
	assert_true(rules.submit(EnterPost.new(RunState.POST_DOOR)))
	assert_true(rules.submit(WatchRoad.new()))
	assert_eq(rules.state.facts.count(FactTypes.RINGMASTER_BOWED), 1)
	rules.submit(PassTime.new(rules.state.road_left))
	assert_true(rules.submit(TravelRoad.new(CAMP)))
	assert_eq(rules.state.facts.count(FactTypes.EYE_WATCHED), 2)
	assert_true(rules.eye_inward)
	assert_true(_reload(rules).eye_inward)


func test_loading_a_spent_eye_does_not_give_it_another_look() -> void:
	var rules := _second(ChooseGraft.LAMP)
	rules.submit(TravelRoad.new(CAMP))
	rules = _reload(rules)
	assert_true(rules.ringmaster_bows())
	# An early end of his rest on the same crossing is another appearance.
	rules.state.pursuit.rest(1, 500)
	rules.submit(PassTime.new(1))
	assert_false(rules.ringmaster_bows())
	assert_eq(rules.state.facts.count(FactTypes.EYE_WATCHED), 1)
	assert_eq(rules.state.facts.count(FactTypes.RINGMASTER_BOWED), 1)


func test_the_arm_never_charges_for_the_regular_oil_or_a_prop() -> void:
	var rules := _second(ChooseGraft.GLOVE)
	Ride.take(rules, CAMP)
	rules.submit(SearchStop.new(&"investigation.periscope"))
	rules.state.oil = 1
	assert_true(rules.submit(PullHook.new(&"find.lamp_oil", 1.0)))
	if rules.held_by() != &"":
		rules.submit(WindIn.new())
	assert_eq(rules.oil_left(), 3)
	assert_eq(rules.state.facts.count(FactTypes.ARM_KEPT), 0)
	for id: StringName in [&"find.rope", &"find.page", &"find.mask"]:
		assert_eq(db.find(id).arm_keeps, 0)


func test_waiting_for_him_and_a_siege() -> void:
	var rules := _second(ChooseGraft.LAMP)
	rules.state.pursuit.expect(1, 500)
	rules.submit(TravelRoad.new(CAMP))
	assert_false(rules.ringmaster_bows())
	rules = _reload(rules)
	rules.submit(PassTime.new(1))
	assert_true(rules.ringmaster_bows())
	var arm := _second(ChooseGraft.GLOVE)
	arm.state.regions[REGION].siege_stop = &"stop.feira.ferris_wheel"
	Ride.take(arm, CAMP)
	Ride.take(arm, WHEEL)
	assert_true(arm.siege_active())
	assert_false(arm.submit(PullHook.new(RESERVE, 1.0)))
	assert_eq(arm.state.facts.count(FactTypes.ARM_KEPT), 0)
