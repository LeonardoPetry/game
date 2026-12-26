# The carriage on the road (card #156; docs/arquitetura.md, section 17):
# TravelRoad only sets off, the time takes the carriage there, and what waits at
# the other end waits for the arrival.
# Left out on purpose: the ride on the screen (tests/game/test_stage_scene.gd)
# and the save on the road (tests/save/test_run_save.gd).
extends GutTest

const SEED := 20261225
const GATE := ContentFixture.GATE
const NEAR := ContentFixture.NEAR
const FAR := ContentFixture.FAR
const GATE_NEAR := ContentFixture.GATE_NEAR
const NEAR_FAR := ContentFixture.NEAR_FAR
const SECONDS := 4
const STEPS := SECONDS * PassTime.STEPS_PER_SECOND


func test_setting_off_leaves_the_carriage_on_the_road() -> void:
	var rules := _at_the_gate()
	assert_true(rules.submit(TravelRoad.new(GATE_NEAR)))
	assert_true(rules.on_road())
	assert_eq(rules.carriage_node(), GATE, "it is there already")
	assert_eq(rules.road_destination(), NEAR)
	assert_eq(rules.current_stop(), &"", "the stop opens before the arrival")
	assert_eq(rules.state.facts.count(FactTypes.ROAD_TAKEN, {"road": GATE_NEAR, "from": GATE, "lit": FactTypes.LIT}), 1)
	assert_eq(rules.state.facts.count(FactTypes.ROAD_TRAVELLED), 0)
	assert_eq(rules.reached_nodes(ContentFixture.REGION), [GATE])


func test_the_carriage_arrives_on_the_last_step_and_not_before() -> void:
	var rules := _at_the_gate()
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_almost_eq(rules.road_progress(), 0.0, 0.0001)
	rules.submit(PassTime.new(STEPS - 1))
	assert_true(rules.on_road(), "it arrived a step early")
	assert_almost_eq(rules.road_seconds_left(), 0.1, 0.0001)
	watch_signals(rules)
	rules.submit(PassTime.new(1))
	assert_false(rules.on_road())
	assert_eq(rules.carriage_node(), NEAR)
	assert_eq(rules.current_stop(), ContentFixture.STOP)
	assert_signal_emit_count(rules, "state_changed", 1, "the screens hear of the arrival")
	rules.submit(PassTime.new(1))
	assert_eq(rules.state.facts.count(FactTypes.ROAD_TRAVELLED, {"road": GATE_NEAR, "from": GATE, "to": NEAR}), 1, "it arrives once")


func test_the_way_back_takes_as_long() -> void:
	var rules := _at_the_gate()
	Ride.take(rules, GATE_NEAR)
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_eq(rules.road_destination(), GATE)
	assert_eq(rules.current_stop(), &"", "the stop it left can still be searched")
	assert_eq(rules.state.road_left, STEPS)
	Ride.arrive(rules)
	assert_eq(rules.carriage_node(), GATE)


func test_on_the_road_the_core_refuses_what_needs_the_carriage_to_stand() -> void:
	var rules := _at_the_gate()
	rules.submit(TravelRoad.new(GATE_NEAR))
	var facts := rules.state.facts.size()
	for command: Command in [
		TravelRoad.new(GATE_NEAR), TravelRoad.new(NEAR_FAR), ReturnToRefuge.new(), StartNextDay.new(),
		SearchStop.new(ContentFixture.LANTERN), PullHook.new(ContentFixture.FIND_PLAIN, 1.0),
	]:
		assert_false(rules.submit(command), "%s was taken on the road" % command.get_script().get_global_name())
	assert_false(rules.can_return_to_refuge())
	assert_eq(rules.road_to(NEAR), &"")
	assert_eq(rules.state.road_left, STEPS)
	assert_eq(rules.state.facts.size(), facts)


func test_a_road_refused_changes_nothing() -> void:
	var rules := _at_the_gate()
	assert_false(rules.submit(TravelRoad.new(NEAR_FAR)))
	assert_false(rules.on_road())
	assert_eq(rules.state.facts.count(FactTypes.ROAD_TAKEN), 0)


# The length is paid once, setting off; the lantern then burns by the time.
func test_the_length_is_paid_once_and_the_lantern_burns_on_the_way() -> void:
	var rules := _at_the_gate()
	var full := rules.state.oil
	rules._content.balance().seconds_per_oil = 60.0
	var per_length: int = rules._content.balance().oil_per_length
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_eq(rules.state.oil, full - per_length)
	Ride.arrive(rules)
	assert_eq(rules.state.oil * _per_oil(rules) - rules.state.oil_steps, (full - per_length) * _per_oil(rules) - STEPS)
	assert_eq(rules.state.steps_out, STEPS)


# Lighting the lantern on the last stretch does not undo a road taken in the dark.
func test_the_road_is_as_dark_as_it_was_taken() -> void:
	var rules := _at_the_gate()
	rules.submit(PutOutLantern.new())
	rules.submit(TravelRoad.new(GATE_NEAR))
	rules.submit(LightLantern.new())
	Ride.arrive(rules)
	assert_eq(rules.state.facts.count(FactTypes.ROAD_TRAVELLED, {"lit": FactTypes.DARK}), 1)


# The same for what the dark draws: here it is the dark that keeps everybody
# away, and the light that lets the one on the step fall and somebody knock.
func test_the_draws_read_the_light_the_road_was_taken_in() -> void:
	for dark: bool in [false, true]:
		var rules := _with_riders(SEED)
		var balance := rules._content.balance()
		balance.step_loss_chance = 1.0
		balance.step_loss_most = 1.0
		balance.step_loss_dark_factor = 0.0
		balance.mischief_chance = 0.0
		balance.knock_chance_most = 1.0
		rules._content.region(ContentFixture.REGION).dark_knock_factor = 0.0
		# Somebody already came to the door: no road owes the first knock.
		rules.state.facts.record(FactTypes.VISITOR_KNOCKED, 1, {"visitor": &"visitor.a"})
		if dark:
			rules.submit(PutOutLantern.new())
		rules.submit(TravelRoad.new(GATE_NEAR))
		rules.submit(LightLantern.new() if dark else PutOutLantern.new())
		Ride.arrive(rules)
		assert_eq(rules.state.visitors[&"visitor.b"].place == VisitorInstance.LOST, not dark, "dark: %s" % dark)
		assert_eq(rules.state.next_knock == RunState.NO_KNOCK, dark, "dark: %s" % dark)


func test_a_knock_still_on_its_way_does_not_follow_the_carriage() -> void:
	var rules := _at_the_gate()
	rules._content.balance().knock_chance = 1.0
	rules._content.balance().knock_chance_most = 1.0
	# Somebody already came to the door: no road owes the first knock.
	rules.state.facts.record(FactTypes.VISITOR_KNOCKED, 1, {"visitor": &"visitor.a"})
	rules.state.next_knock = rules.state.time_of_day + 2
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK)
	rules.submit(PassTime.new(STEPS - 1))
	assert_eq(rules.visitor_at_door(), &"")
	rules.submit(PassTime.new(1))
	assert_gt(rules.state.next_knock, rules.state.time_of_day, "the arrival brings its own")


# A long step crosses the arrival, the knock it brings and whoever answers it
# with the same state, facts and draws as many short ones.
func test_one_long_step_ends_as_many_short_ones() -> void:
	for run_seed: int in range(SEED, SEED + 12):
		var long := _with_riders(run_seed)
		var short := _with_riders(run_seed)
		for rules: RunRules in [long, short]:
			rules.submit(TravelRoad.new(GATE_NEAR))
		long.submit(PassTime.new(STEPS + 900))
		for step: int in STEPS + 900:
			short.submit(PassTime.new(1))
		assert_eq_deep(long.state.to_dict(), short.state.to_dict())


func test_the_stop_ahead_shows_only_on_the_way_to_it() -> void:
	var rules := _at_the_gate()
	assert_eq(rules.stop_in_view(), &"")
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_eq(rules.stop_in_view(), ContentFixture.STOP)
	assert_eq(rules.plain_finds_in_view(), [ContentFixture.FIND_PLAIN])
	assert_eq(rules.finds_in_plain_sight(), [], "it can be hooked from the road")
	Ride.arrive(rules)
	assert_eq(rules.stop_in_view(), ContentFixture.STOP)
	rules.submit(TravelRoad.new(NEAR_FAR))
	assert_eq(rules.stop_in_view(), &"")


func test_a_road_without_time_is_refused_by_the_catalog() -> void:
	var defs := ContentFixture.region()
	(ContentFixture.find(defs, GATE_NEAR) as RoadDef).seconds = 0
	var problems: PackedStringArray = ContentFixture.db(defs).errors
	assert_true("\n".join(problems).contains("%s: it takes less than a second" % GATE_NEAR), str(problems))


func _per_oil(rules: RunRules) -> int:
	return roundi(rules._content.balance().seconds_per_oil * PassTime.STEPS_PER_SECOND)


func _at_the_gate(run_seed: int = SEED) -> RunRules:
	var defs := ContentFixture.region_with_stop()
	defs.append(ContentFixture.visitor(&"visitor.a"))
	defs.append(ContentFixture.visitor(&"visitor.b"))
	defs.append(ContentFixture.visitor(&"visitor.c"))
	for def: Resource in defs:
		if def is RoadDef:
			(def as RoadDef).seconds = SECONDS
	var rules := RunRules.start(ContentFixture.db(defs), run_seed)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	return rules


# One inside, one on the step and one left in the world to knock.
func _with_riders(run_seed: int) -> RunRules:
	var rules := _at_the_gate(run_seed)
	var balance := rules._content.balance()
	balance.knock_chance = 1.0
	balance.step_loss_chance = 0.5
	balance.mischief_chance = 1.0
	balance.seconds_per_oil = 3.0
	for ride: Array in [[&"visitor.a", OpenDoor], [&"visitor.b", LetClimb]]:
		rules.state.visitors[ride[0]].knock_again()
		assert_true(rules.submit(ride[1].new(ride[0])))
	return rules
