# The Apresentador behind the carriage (card #157; docs/run.md, section 4): when
# he comes in each expedition, how he walks, bows, reaches the carriage and rests.
# Left out on purpose: whom he takes (tests/core/test_taken_rules.gd), the gap on the screen (#158), and
# the save's own refusals (tests/save/test_run_save.gd).
extends GutTest

const SEED := 20261226
const GATE_NEAR := ContentFixture.GATE_NEAR
const NEAR_FAR := ContentFixture.NEAR_FAR
const START := 920
## Two who ride inside in every run, or being reached would end it.
const RIDERS: Array[StringName] = [&"visitor.r", &"visitor.s"]


func test_the_first_expedition_brings_him_from_afar_on_the_way_back_only() -> void:
	var rules := _out(1)
	Ride.take(rules, GATE_NEAR)
	Ride.take(rules, NEAR_FAR)
	rules.submit(PassTime.new(3000))
	assert_eq(rules.state.pursuit.phase, Pursuit.AWAY)
	Ride.take(rules, NEAR_FAR)
	assert_eq(rules.state.pursuit.phase, Pursuit.AWAY, "that road does not lead back")
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_eq(rules.state.pursuit.phase, Pursuit.AWAITED)
	assert_lt(rules.ringmaster_proximity(), 0.0)
	assert_between(rules.state.pursuit.left, 50, 250)
	rules.submit(PassTime.new(rules.state.pursuit.left))
	assert_eq(_count(rules, FactTypes.RINGMASTER_APPEARED), 1)
	assert_eq(rules.state.pursuit.distance, START * 2)
	assert_eq(rules.ringmaster_proximity(), 0.0)


func test_in_the_first_expedition_he_never_reaches_the_carriage() -> void:
	var rules := _pursued(1, 200)
	rules.submit(PassTime.new(20000))
	assert_eq(rules.state.pursuit.phase, Pursuit.COMING)
	assert_eq(rules.state.pursuit.distance, 100)
	assert_eq(_count(rules, FactTypes.RINGMASTER_REACHED), 0)


func test_the_second_expedition_brings_him_on_its_first_road_from_twice_as_far() -> void:
	var rules := _out(2)
	rules.submit(PassTime.new(3000))
	assert_eq(rules.state.pursuit.phase, Pursuit.AWAY, "waiting at the gate calls nobody")
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_eq(rules.state.pursuit.phase, Pursuit.AWAITED)
	rules.submit(PassTime.new(rules.state.pursuit.left))
	assert_eq(rules.state.pursuit.distance, START * 2)


func test_the_third_expedition_finds_him_on_the_road_already() -> void:
	var rules := _out(3)
	assert_eq(rules.state.pursuit.phase, Pursuit.COMING)
	assert_eq(rules.state.pursuit.distance, START)
	assert_eq(_count(rules, FactTypes.RINGMASTER_APPEARED), 1)


func test_coming_back_to_the_refuge_ends_the_pursuit() -> void:
	var rules := _pursued(2, 500)
	_look(rules)
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_eq_deep(rules.state.pursuit.to_dict(), Pursuit.new().to_dict())
	assert_eq(_count(rules, FactTypes.RINGMASTER_BOW_ENDED), 1)
	rules.submit(PassTime.new(5000))
	assert_eq(_count(rules, FactTypes.RINGMASTER_REACHED), 0)


func test_he_walks_a_step_a_step_and_the_applause_tells_it() -> void:
	var rules := _pursued(2, START)
	rules.submit(PassTime.new(230))
	assert_eq(rules.state.pursuit.distance, START - 230)
	assert_almost_eq(rules.ringmaster_proximity(), 0.25, 0.0001)


func test_each_look_holds_him_less_until_the_last_that_repeats() -> void:
	var rules := _pursued(2, START)
	for held: int in [140, 100, 60, 20, 20]:
		_look(rules)
		assert_true(rules.ringmaster_bows())
		assert_lt(rules.ringmaster_proximity(), 0.0, "he claps while he bows")
		assert_eq(rules.ringmaster_nearness(), 0.0, "bowing is not gone")
		assert_eq(rules.state.pursuit.left, held)
		rules.submit(StopWatchingRoad.new())
		assert_true(rules.ringmaster_bows(), "looking away cut the bow")
		rules.submit(PassTime.new(held - 1))
		assert_true(rules.ringmaster_bows())
		rules.submit(PassTime.new(1))
		assert_false(rules.ringmaster_bows())
	assert_eq(rules.state.pursuit.distance, START, "he walked while he bowed")
	assert_eq(_count(rules, FactTypes.RINGMASTER_BOWED), 5)
	assert_eq(_count(rules, FactTypes.RINGMASTER_BOW_ENDED), 5)


func test_a_look_held_past_the_bow_does_not_renew_it() -> void:
	var rules := _pursued(2, START)
	_look(rules)
	rules.submit(PassTime.new(400))
	assert_false(rules.submit(WatchRoad.new()), "it is the same look")
	assert_eq(rules.state.pursuit.distance, START - 260)
	assert_eq(_count(rules, FactTypes.RINGMASTER_BOWED), 1)
	rules.submit(StopWatchingRoad.new())
	rules.submit(WatchRoad.new())
	assert_true(rules.ringmaster_bows())


func test_looking_again_during_a_bow_does_not_renew_it() -> void:
	var rules := _pursued(2, START)
	_look(rules)
	rules.submit(PassTime.new(50))
	rules.submit(StopWatchingRoad.new())
	rules.submit(WatchRoad.new())
	assert_eq(rules.state.pursuit.left, 90)
	assert_eq(rules.state.pursuit.bows, 1)


func test_a_look_on_the_last_step_still_holds_him() -> void:
	var rules := _pursued(2, 50)
	rules.submit(PassTime.new(49))
	_look(rules)
	rules.submit(PassTime.new(140))
	assert_eq(_count(rules, FactTypes.RINGMASTER_REACHED), 0)
	rules.submit(PassTime.new(1))
	assert_eq(_count(rules, FactTypes.RINGMASTER_REACHED), 1)


func test_a_look_begun_before_he_comes_counts_as_he_comes_into_it() -> void:
	var rules := _out(2)
	rules.submit(TravelRoad.new(GATE_NEAR))
	_look(rules)
	assert_eq(_count(rules, FactTypes.RINGMASTER_BOWED), 0)
	rules.submit(PassTime.new(rules.state.pursuit.left))
	assert_true(rules.ringmaster_bows())


func test_the_road_is_seen_only_from_the_door_with_nothing_in_the_way() -> void:
	var refuge := _rules()
	refuge.submit(EnterPost.new(RunState.POST_DOOR))
	assert_false(refuge.submit(WatchRoad.new()), "at the refuge")
	var rules := _pursued(2, START)
	assert_false(rules.submit(WatchRoad.new()), "walking the cabin")
	assert_false(rules.submit(StopWatchingRoad.new()), "nobody was looking")
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	assert_false(rules.submit(WatchRoad.new()), "from the window")
	rules.submit(LeavePost.new())
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.state.visitors[&"visitor.a"].knock_again()
	assert_false(rules.submit(WatchRoad.new()), "through whoever knocks")
	assert_eq(_count(rules, FactTypes.RINGMASTER_BOWED), 0)


func test_leaving_the_door_or_a_knock_ends_the_look_and_not_the_bow() -> void:
	var rules := _pursued(2, START)
	_look(rules)
	rules.submit(LeavePost.new())
	assert_false(rules.watches_road())
	assert_true(rules.ringmaster_bows())
	rules.submit(PassTime.new(140))
	_look(rules)
	rules.state.next_knock = rules.state.time_of_day + 5
	rules.submit(PassTime.new(4))
	assert_true(rules.watches_road())
	rules.submit(PassTime.new(1))
	assert_ne(rules.visitor_at_door(), &"")
	assert_false(rules.watches_road())
	assert_true(rules.ringmaster_bows())


# Somebody knocks and goes away within one long step: the look they covered does
# not come back with the view.
func test_a_knock_come_and_gone_in_one_step_ends_the_look() -> void:
	var rules := _pursued(2, START)
	rules._content.visitor(&"visitor.a").seconds_per_patience = 1.0
	_look(rules)
	rules.state.next_knock = rules.state.time_of_day + 5
	rules.submit(PassTime.new(6000))
	assert_eq(_count(rules, FactTypes.WAITED_OUT), 1)
	assert_eq(rules.visitor_at_door(), &"")
	assert_false(rules.watches_road())
	assert_eq(_count(rules, FactTypes.RINGMASTER_BOWED), 1)


func test_setting_off_ends_the_bow_gives_a_lead_and_the_looks_back() -> void:
	var rules := _pursued(2, 500)
	_look(rules)
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_eq(rules.state.pursuit.phase, Pursuit.COMING)
	assert_eq(rules.state.pursuit.distance, 700)
	assert_eq(rules.state.pursuit.bows, 0)
	assert_eq(_count(rules, FactTypes.RINGMASTER_BOW_ENDED), 1)


func test_the_lead_never_passes_where_he_starts_nor_brings_him_nearer() -> void:
	for case: Array in [[START - 50, START], [START * 2, START * 2]]:
		var rules := _pursued(2, case[0])
		rules.submit(TravelRoad.new(GATE_NEAR))
		assert_eq(rules.state.pursuit.distance, case[1])


func test_he_reaches_once_rests_and_comes_again_from_his_usual_distance() -> void:
	var rules := _pursued(2, 300)
	rules.submit(PassTime.new(299))
	assert_eq(_count(rules, FactTypes.RINGMASTER_REACHED), 0)
	watch_signals(rules)
	rules.submit(PassTime.new(1))
	assert_eq(_count(rules, FactTypes.RINGMASTER_REACHED), 1)
	assert_signal_emit_count(rules, "state_changed", 1)
	assert_true(rules.ringmaster_waits())
	assert_lt(rules.ringmaster_proximity(), 0.0, "he claps while he waits")
	assert_true(rules.submit(PointOut.new(RIDERS[0])))
	assert_eq(rules.state.pursuit.phase, Pursuit.RESTING)
	assert_lt(rules.ringmaster_proximity(), 0.0)
	var rest := rules.state.pursuit.left
	assert_between(rest, 300, 450)
	_look(rules)
	rules.submit(StopWatchingRoad.new())
	assert_eq(_count(rules, FactTypes.RINGMASTER_BOWED), 0, "there is nobody to see")
	rules.submit(PassTime.new(rest))
	assert_eq(rules.state.pursuit.phase, Pursuit.COMING)
	assert_eq(rules.state.pursuit.distance, START)
	assert_eq(_count(rules, FactTypes.RINGMASTER_REACHED), 1)
	assert_true(rules.submit(TravelRoad.new(GATE_NEAR)), "being reached stranded the run")


# Every phase stands still in the siege, and the crowd covers the road.
func test_the_siege_holds_the_whole_pursuit() -> void:
	for phase: StringName in [Pursuit.COMING, Pursuit.BOWING, Pursuit.RESTING]:
		var rules := _pursued(2, 400)
		rules.state.map_node = ContentFixture.NEAR
		if phase == Pursuit.BOWING:
			_look(rules)
		elif phase == Pursuit.RESTING:
			rules.state.pursuit.rest(300, START)
		rules.state.facts.record(FactTypes.SIEGE_BEGAN, 1, {"stop": rules.current_stop()})
		assert_true(rules.siege_active())
		var before := [rules.state.pursuit.phase, rules.state.pursuit.distance, rules.state.pursuit.left]
		assert_lt(rules.ringmaster_proximity(), 0.0)
		assert_lt(rules.ringmaster_nearness(), 0.0)
		rules.submit(PassTime.new(2000))
		assert_eq([rules.state.pursuit.phase, rules.state.pursuit.distance, rules.state.pursuit.left], before, phase)
		assert_false(rules.watches_road())
		rules.submit(EnterPost.new(RunState.POST_DOOR))
		assert_false(rules.submit(WatchRoad.new()))


# He reaches the carriage and it arrives in the same step: he was on the road.
func test_he_reaches_before_the_carriage_arrives_in_the_same_step() -> void:
	var rules := _out(2)
	rules.submit(TravelRoad.new(GATE_NEAR))
	rules.state.pursuit.come(rules.state.road_left)
	Ride.arrive(rules)
	assert_eq(_count(rules, FactTypes.ROAD_TRAVELLED), 0, "the carriage arrived while he waits")
	rules.submit(PointOut.new(RIDERS[0]))
	assert_false(rules.on_road())
	var types := rules.state.facts.entries().map(func(fact: Fact) -> StringName: return fact.type)
	assert_gt(types.find(FactTypes.RINGMASTER_REACHED), -1)
	assert_gt(types.find(FactTypes.ROAD_TRAVELLED), types.find(FactTypes.RINGMASTER_REACHED))


# A long step ends as many short ones, through the wait, the walk, the bow, being
# reached and the rest, with a held look and a road in the middle.
func test_one_long_step_ends_as_many_short_ones() -> void:
	for expedition: int in [1, 2, 3]:
		for run_seed: int in range(SEED, SEED + 4):
			var long := _out(expedition, run_seed)
			var short := _out(expedition, run_seed)
			for rules: RunRules in [long, short]:
				Ride.take(rules, GATE_NEAR)
				rules.submit(TravelRoad.new(GATE_NEAR))
				_look(rules)
			# Given the last one, he is back for the player before the end.
			for stretch: int in [2500, 40, 1500]:
				long.submit(PassTime.new(stretch))
				for step: int in stretch:
					short.submit(PassTime.new(1))
				for rules: RunRules in [long, short]:
					rules.submit(PointOut.new(RIDERS[0]))
			assert_eq_deep(long.state.to_dict(), short.state.to_dict())
			assert_eq(_count(long, FactTypes.RINGMASTER_REACHED) > 0, expedition > 1)


func test_a_run_saved_in_any_phase_goes_on_the_same() -> void:
	for phase: StringName in [Pursuit.AWAITED, Pursuit.COMING, Pursuit.BOWING, Pursuit.RESTING]:
		var played := _out(2)
		played.submit(TravelRoad.new(GATE_NEAR))
		if phase != Pursuit.AWAITED:
			played.submit(PassTime.new(played.state.pursuit.left))
		if phase == Pursuit.BOWING:
			_look(played)
		elif phase == Pursuit.RESTING:
			played.submit(PassTime.new(START * 2))
			assert_true(played.submit(PointOut.new(RIDERS[0])))
		assert_eq(played.state.pursuit.phase, phase)
		var back := RunSave.from_text(RunSave.to_text(played.state))
		assert_not_null(back, phase)
		if back == null:
			continue
		var loaded := RunRules.new(played._content, back)
		for rules: RunRules in [played, loaded]:
			rules.submit(PassTime.new(3000))
		assert_eq_deep(loaded.state.to_dict(), played.state.to_dict())


func test_a_look_held_through_the_rest_counts_as_he_comes_back() -> void:
	var rules := _pursued(2, 300)
	rules.state.pursuit.rest(300, START)
	_look(rules)
	rules.submit(PassTime.new(299))
	assert_eq(_count(rules, FactTypes.RINGMASTER_BOWED), 0)
	rules.submit(PassTime.new(1))
	assert_true(rules.ringmaster_bows())


# The numbers are the balance's, whatever they are in the game today.
func test_the_pursuit_follows_other_numbers() -> void:
	var rules := _out(1)
	var balance := rules._content.balance()
	balance.pursuit_start_seconds = 60.0
	balance.pursuit_far_factor = 3.0
	balance.pursuit_wait_least = 40.0
	balance.pursuit_wait_most = 40.0
	balance.pursuit_first_nearest = 7.0
	balance.pursuit_lead_seconds = 11.0
	balance.pursuit_rest_least = 50.0
	balance.pursuit_rest_most = 50.0
	balance.bow_seconds = PackedFloat32Array([5.0, 3.0])
	Ride.take(rules, GATE_NEAR)
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_eq([rules.state.pursuit.left, rules.state.pursuit.distance], [400, 1800])
	rules.submit(PassTime.new(400 + 5000))
	assert_eq(rules.state.pursuit.distance, 70)
	for held: int in [50, 30, 30]:
		_look(rules)
		assert_eq(rules.state.pursuit.left, held)
		rules.submit(StopWatchingRoad.new())
		rules.submit(PassTime.new(held))
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_eq(rules.state.pursuit.distance, 180)
	var second := _out(2)
	second._content.balance().pursuit_rest_least = 50.0
	second._content.balance().pursuit_rest_most = 50.0
	second.state.pursuit.come(10)
	second._content.balance().pursuit_taking_seconds = 3.0
	second.submit(PassTime.new(10))
	assert_eq(second.state.pursuit.left, 30)
	second.submit(PointOut.new(RIDERS[0]))
	assert_eq(second.state.pursuit.left, 500)


func test_numbers_that_break_the_pursuit_are_refused_by_the_catalog() -> void:
	for case: Array in [
		["pursuit_start_seconds", -1.0], ["pursuit_lead_seconds", -1.0], ["pursuit_far_factor", 0.5],
		["pursuit_first_nearest", 0.0], ["pursuit_wait_least", 99.0], ["pursuit_wait_least", -1.0],
		["pursuit_taking_seconds", 0.0], ["pursuit_rest_least", 99.0], ["pursuit_rest_least", 0.0],
		["bow_seconds", PackedFloat32Array()], ["bow_seconds", PackedFloat32Array([14.0, 0.0])],
	]:
		var defs := ContentFixture.region_with_stop()
		ContentFixture.find(defs, &"balance.door").set(case[0], case[1])
		assert_ne(ContentFixture.db(defs).errors.size(), 0, "%s = %s was accepted" % case)


func _count(rules: RunRules, type: StringName) -> int:
	return rules.state.facts.count(type)


# From the door's post, with a look that just began.
func _look(rules: RunRules) -> void:
	if rules.state.post == RunState.WALKING:
		rules.submit(EnterPost.new(RunState.POST_DOOR))
	assert_true(rules.submit(WatchRoad.new()))


func _rules(run_seed := SEED) -> RunRules:
	var defs := ContentFixture.region_with_stop()
	for id: StringName in [&"visitor.a"] + RIDERS:
		defs.append(ContentFixture.visitor(id))
	for def: Resource in defs:
		if def is RoadDef:
			(def as RoadDef).seconds = 45
	(ContentFixture.find(defs, &"balance.door") as BalanceDef).pursuit_start_seconds = START / 10.0
	var rules := RunRules.start(ContentFixture.db(defs), run_seed)
	# Somebody already came to the door: no road owes the first knock.
	rules.state.facts.record(FactTypes.VISITOR_KNOCKED, 1, {"visitor": &"visitor.a"})
	return rules


# Out at the gate, in this expedition of the run.
func _out(expedition: int, run_seed := SEED) -> RunRules:
	var rules := _rules(run_seed)
	for time: int in expedition:
		if time > 0:
			rules.submit(ReturnToRefuge.new())
		for id: StringName in RIDERS:
			rules.state.visitors[id].place = VisitorInstance.INSIDE
			rules.state.facts.record(FactTypes.TRAVELLER_CHOSEN, 1, {"visitor": id, "place": VisitorInstance.INSIDE})
		rules.submit(EnterRegion.new(ContentFixture.REGION))
	return rules


# Standing at the gate with him this many steps behind.
func _pursued(expedition: int, steps_away: int) -> RunRules:
	var rules := _out(expedition)
	rules.state.pursuit.come(steps_away)
	return rules


# Where the road shows him (card #159): also while he bows, and nowhere in the
# phases he is not on it, nor behind the siege's crowd.
func test_the_seconds_behind_are_told_only_while_he_is_on_the_road() -> void:
	var rules := _pursued(2, 500)
	assert_eq(rules.ringmaster_seconds(), 50.0)
	_look(rules)
	rules.submit(PassTime.new(30))
	assert_eq(rules.ringmaster_seconds(), 50.0, "gone while he bows")
	rules.state.pursuit.rest(300, START)
	assert_lt(rules.ringmaster_seconds(), 0.0)
	rules.state.pursuit.expect(300, START)
	assert_lt(rules.ringmaster_seconds(), 0.0)


func test_the_road_behind_is_clear_whatever_the_post() -> void:
	assert_false(_rules().road_behind_clear(), "at the refuge")
	var rules := _pursued(2, START)
	assert_true(rules.road_behind_clear())
	assert_false(rules.can_watch_road(), "walking the cabin")
	rules.state.visitors[&"visitor.a"].knock_again()
	assert_false(rules.road_behind_clear())
