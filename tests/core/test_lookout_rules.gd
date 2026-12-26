# One who rides inside keeps watch on the road behind (card #162; docs/run.md,
# section 4): whom may be asked, when they tell, what they get wrong, what stops
# them, and that a warning never holds the Apresentador as a look does.
# How often each nature errs over many runs is in
# tests/simulation/test_lookout_simulator.gd, how the bench asks and speaks in
# tests/game/test_lookout_scene.gd, and the save's refusals in tests/save.
extends GutTest

const SEED := 20261228
const A := &"visitor.a"
const B := &"visitor.b"
const C := &"visitor.c"
const GATE_NEAR := ContentFixture.GATE_NEAR
const IN := VisitorInstance.INSIDE
const STEP := VisitorInstance.ON_STEP
const FIRST := 40
const LATE := 70
const LEAST := 200
const MOST := 300
const NEAR := 250

var _wrong := 0.0
var _late := 0.0


func before_each() -> void:
	_wrong = 0.0
	_late = 0.0


# --- Whom may be asked ---


func test_only_who_rides_inside_and_has_the_words_is_asked() -> void:
	var rules := _out({A: IN, B: STEP, C: ChooseTraveller.STAYS})
	assert_true(rules.can_ask_lookout(A))
	for id: StringName in [B, C, &"visitor.nobody", &""]:
		assert_false(rules.can_ask_lookout(id), id)
		assert_false(rules.submit(AskLookout.new(id)), id)
	assert_eq(rules.lookout(), &"")
	assert_true(rules.submit(AskLookout.new(A)))
	assert_eq(rules.lookout(), A)
	assert_eq(_count(rules, FactTypes.LOOKOUT_ASKED), 1)
	assert_false(rules.submit(AskLookout.new(A)), "asked twice")
	rules = _out({A: IN})
	rules._content.visitor(A).lookout_answer_key = ""
	assert_false(rules.can_ask_lookout(A), "one with nothing to say")


func test_nobody_watches_from_the_refuge_and_coming_back_ends_it() -> void:
	var rules := _asked()
	rules.submit(PassTime.new(10))
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_eq(rules.lookout(), &"")
	assert_eq(rules.state.lookout.left, 0)
	assert_false(rules.submit(AskLookout.new(A)))


func test_he_waits_and_nobody_is_asked() -> void:
	var rules := _out({A: IN, B: IN})
	rules.state.pursuit.come(1)
	rules.submit(PassTime.new(1))
	assert_true(rules.ringmaster_waits())
	assert_false(rules.submit(AskLookout.new(A)))


# --- What they tell, and when ---


func test_the_first_look_comes_soon_and_the_others_keep_their_distance() -> void:
	var rules := _asked()
	rules.submit(PassTime.new(FIRST - 1))
	assert_eq(_told(rules), [])
	rules.submit(PassTime.new(1))
	assert_eq(_told(rules), [Lookout.NOBODY])
	assert_between(rules.state.lookout.left, LEAST, MOST)
	rules.submit(PassTime.new(rules.state.lookout.left - 1))
	assert_eq(_told(rules).size(), 1)
	rules.submit(PassTime.new(1))
	assert_eq(_told(rules).size(), 2)


func test_they_tell_nobody_someone_and_near() -> void:
	for case: Array in [[0, Lookout.NOBODY], [900, Lookout.SOMEONE], [NEAR + FIRST + 1, Lookout.SOMEONE], [NEAR + FIRST, Lookout.NEAR], [90, Lookout.NEAR]]:
		var rules := _asked()
		if case[0] > 0:
			rules.state.pursuit.come(case[0])
		rules.submit(PassTime.new(FIRST))
		assert_eq(_told(rules), [case[1]], "%d steps away" % case[0])


func test_one_not_there_yet_is_not_given_away() -> void:
	var rules := _asked()
	rules.state.pursuit.expect(500, 900)
	rules.submit(PassTime.new(FIRST))
	assert_eq(_told(rules), [Lookout.NOBODY])


func test_one_who_bows_is_still_on_the_road() -> void:
	var rules := _asked()
	rules.state.pursuit.come(900)
	rules.state.pursuit.bow(400)
	rules.submit(PassTime.new(FIRST))
	assert_eq(_told(rules), [Lookout.SOMEONE])


# The warning suggests a look; only the player's own holds him.
func test_a_warning_never_makes_him_bow() -> void:
	var rules := _asked()
	rules.state.pursuit.come(900)
	rules.submit(PassTime.new(FIRST))
	assert_eq(_told(rules), [Lookout.SOMEONE])
	assert_eq(rules.state.pursuit.phase, Pursuit.COMING)
	assert_eq(rules.state.pursuit.distance, 900 - FIRST)
	assert_eq(_count(rules, FactTypes.RINGMASTER_BOWED), 0)


# --- Errors ---


func test_the_wrong_ones_say_the_opposite() -> void:
	_wrong = 1.0
	for case: Array in [[0, Lookout.SOMEONE], [900, Lookout.NOBODY], [90, Lookout.NOBODY]]:
		var rules := _asked()
		if case[0] > 0:
			rules.state.pursuit.come(case[0])
		rules.submit(PassTime.new(FIRST))
		assert_eq(_told(rules), [case[1]], "%d steps away" % case[0])


func test_each_nature_errs_by_its_own_chance() -> void:
	for nature: StringName in VisitorInstance.NATURES:
		var rules := _out({A: IN})
		var balance := rules._content.balance()
		balance.lookout_wrong_human = 1.0 if nature == VisitorInstance.HUMAN else 0.0
		balance.lookout_wrong_impostor = 1.0 - balance.lookout_wrong_human
		rules.state.visitors[A].nature = nature
		rules.submit(AskLookout.new(A))
		rules.submit(PassTime.new(FIRST))
		assert_eq(_told(rules), [Lookout.SOMEONE], nature)


# Card #196: who does not know they are an impostor means to help, and errs as a human.
func test_the_impostor_who_does_not_know_errs_as_a_human() -> void:
	var rules := _out({A: IN})
	rules._content.balance().lookout_wrong_impostor = 1.0
	rules.state.visitors[A].nature = VisitorInstance.IMPOSTOR
	rules._record(FactTypes.IMPOSTOR_UNAWARE, {"visitor": A})
	rules.submit(AskLookout.new(A))
	rules.submit(PassTime.new(FIRST))
	assert_eq(_told(rules), [Lookout.NOBODY])


# What was so when they looked, told once it may no longer be.
func test_a_late_one_tells_what_they_saw_and_not_what_is() -> void:
	_late = 1.0
	var rules := _asked()
	rules.submit(PassTime.new(FIRST))
	assert_eq(_told(rules), [])
	rules.state.pursuit.come(900)
	rules.submit(PassTime.new(LATE - 1))
	assert_eq(_told(rules), [])
	rules.submit(PassTime.new(1))
	assert_eq(_told(rules), [Lookout.NOBODY])
	assert_between(rules.state.lookout.left, LEAST, MOST)


# --- How often, and what stops them ---


# Asking over and over would average the errors away.
func test_asking_again_or_another_brings_no_look_sooner() -> void:
	var rules := _asked()
	rules.submit(PassTime.new(FIRST))
	var left := rules.state.lookout.left
	assert_true(rules.submit(DismissLookout.new()))
	assert_eq(rules.lookout(), &"")
	assert_false(rules.submit(DismissLookout.new()), "nobody was watching")
	assert_true(rules.submit(AskLookout.new(B)))
	assert_eq(rules.state.lookout.left, left)
	rules.submit(DismissLookout.new())
	# The wait goes on with nobody at it, and then the next one looks at once they can.
	rules.submit(PassTime.new(left + 50))
	assert_eq(_told(rules).size(), 1)
	rules.submit(AskLookout.new(A))
	assert_eq(rules.state.lookout.left, FIRST)


func test_a_dismissed_one_keeps_what_they_saw() -> void:
	_late = 1.0
	var rules := _asked()
	rules.submit(PassTime.new(FIRST + 5))
	rules.submit(AskLookout.new(B))
	assert_eq(rules.state.lookout.saw, &"")
	rules.submit(PassTime.new(LATE - 6))
	assert_eq(_told(rules), [])


# Whoever knocks covers the road from them too, and their words come first.
func test_somebody_at_the_door_covers_the_road() -> void:
	_late = 1.0
	var rules := _asked()
	rules.submit(PassTime.new(FIRST))
	assert_eq(rules.state.lookout.saw, Lookout.NOBODY)
	rules.state.visitors[C].knock_again()
	rules.submit(PassTime.new(600))
	assert_eq(_told(rules), [])
	assert_eq(rules.state.lookout.saw, &"", "an old sight told after the visit")
	assert_eq(rules.lookout(), A, "still watching")
	rules.submit(IgnoreVisitor.new(C))
	assert_eq(_told(rules), [])
	assert_gte(rules.state.lookout.left, FIRST, "spoke over the goodbye")
	_late = 0.0


func test_the_one_he_takes_watches_no_more() -> void:
	var rules := _out({A: IN, B: IN})
	rules.submit(AskLookout.new(A))
	rules.submit(PassTime.new(FIRST - 1))
	rules.state.pursuit.come(1)
	# Both fall due in the same step: he comes first.
	rules.submit(PassTime.new(1))
	assert_true(rules.ringmaster_waits())
	assert_eq(_told(rules), [])
	rules.submit(PointOut.new(A))
	assert_eq(_told(rules), [])
	assert_eq(rules.lookout(), &"")
	rules.submit(PassTime.new(1000))
	assert_eq(_told(rules), [])


func test_after_he_took_another_the_lookout_waits_before_a_word() -> void:
	var rules := _out({A: IN, B: IN})
	rules.submit(AskLookout.new(A))
	rules.submit(PassTime.new(FIRST - 1))
	rules.state.pursuit.come(1)
	rules.submit(PassTime.new(1))
	rules.submit(PointOut.new(B))
	assert_eq(_told(rules), [])
	assert_eq(rules.lookout(), A)
	rules.submit(PassTime.new(FIRST))
	assert_eq(_told(rules).size(), 1)


# --- Time, draws and natures ---


func test_a_long_step_tells_the_same_as_many_short_ones() -> void:
	_wrong = 0.3
	_late = 0.4
	for run_seed: int in range(SEED, SEED + 6):
		var long := _asked(run_seed)
		var short := _asked(run_seed)
		for rules: RunRules in [long, short]:
			rules.state.pursuit.come(900)
			rules.submit(TravelRoad.new(GATE_NEAR))
		long.submit(PassTime.new(1500))
		for step: int in 1500:
			short.submit(PassTime.new(1))
		assert_gt(_told(long).size(), 2)
		assert_eq(var_to_str(long.state.to_dict()), var_to_str(short.state.to_dict()), "seed %d" % run_seed)


# Nothing else of the run may be drawn otherwise because somebody was asked.
func test_the_watch_draws_from_its_own_generator() -> void:
	var asked := _asked()
	var alone := _out({A: IN, B: IN})
	for rules: RunRules in [asked, alone]:
		rules.submit(PassTime.new(1000))
	for system: StringName in RunRngs.SYSTEMS:
		var same := asked.state.rngs.get_rng(system).state == alone.state.rngs.get_rng(system).state
		assert_eq(same, system != RunRngs.LOOKOUT, system)


# The draws move the same for a human and an impostor.
func test_the_nature_moves_no_draw() -> void:
	var states := []
	for nature: StringName in VisitorInstance.NATURES:
		var rules := _out({A: IN})
		rules.state.visitors[A].nature = nature
		rules.submit(AskLookout.new(A))
		rules.submit(PassTime.new(1000))
		states.append([rules.state.rngs.get_rng(RunRngs.LOOKOUT).state, _told(rules).size()])
	assert_eq(states[0], states[1])


# --- Helpers ---


func _told(rules: RunRules) -> Array:
	return rules.state.facts.entries().filter(func(fact: Fact) -> bool: return fact.type == FactTypes.LOOKOUT_TOLD).map(
		func(fact: Fact) -> StringName: return StringName(fact.args["sight"]))


func _count(rules: RunRules, type: StringName) -> int:
	return rules.state.facts.count(type)


func _asked(run_seed := SEED) -> RunRules:
	var rules := _out({A: IN, B: IN}, run_seed)
	assert_true(rules.submit(AskLookout.new(A)))
	return rules


# In the second expedition, with these riding where told and nobody on the road.
func _out(riders: Dictionary, run_seed := SEED) -> RunRules:
	var defs := ContentFixture.region_with_stop()
	for id: StringName in [A, B, C]:
		defs.append(ContentFixture.with_lookout(ContentFixture.visitor(id, 0.0)))
	var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
	balance.pursuit_start_seconds = 92.0
	balance.inside_room = 2
	balance.lookout_first_seconds = FIRST / 10.0
	balance.lookout_late_seconds = LATE / 10.0
	balance.lookout_least = LEAST / 10.0
	balance.lookout_most = MOST / 10.0
	balance.lookout_near_seconds = NEAR / 10.0
	var rules := RunRules.start(ContentFixture.db(defs), run_seed)
	# After the catalog's check, which refuses one who always or never errs.
	balance.lookout_wrong_human = _wrong
	balance.lookout_wrong_impostor = _wrong
	balance.lookout_late = _late
	rules.state.facts.record(FactTypes.VISITOR_KNOCKED, 1, {"visitor": A})
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.submit(ReturnToRefuge.new())
	for id: StringName in riders:
		rules.state.visitors[id].place = IN
		rules.submit(ChooseTraveller.new(id, riders[id]))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	return rules
