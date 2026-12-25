# Inside and outside on the road (card #96; docs/brainstorm.md, "Dentro e
# fora" and "O que o jogador fica sabendo"). Each road may lose whoever rides
# the step, all with the same chance: the human falls and screams, the impostor
# lets go without a sound, and either is gone for the run. An impostor riding
# inside may do small harm on a road: take some oil, or put the lantern out
# until the next road. Only who boarded in this expedition travels; whoever came
# back to the refuge waits there for the fogueira (#97). The draws come from the
# journey's own generator, so the knocks and the rest replay the same.
extends GutTest

const SEED := 20261218
const A := &"visitor.a"
const B := &"visitor.b"


func test_a_human_on_the_step_may_fall_and_scream() -> void:
	var rules := _riding(VisitorInstance.ON_STEP, 0.0)
	_certain_loss(rules)
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_eq(rules.state.visitors[A].place, VisitorInstance.LOST)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_FELL, {"visitor": A}), 1)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_FLED), 0)


func test_an_impostor_on_the_step_may_let_go_without_a_sound() -> void:
	var rules := _riding(VisitorInstance.ON_STEP, 1.0)
	_certain_loss(rules)
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_eq(rules.state.visitors[A].place, VisitorInstance.LOST)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_FLED, {"visitor": A}), 1)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_FELL), 0)


func test_nobody_is_lost_when_the_step_holds() -> void:
	var rules := _riding(VisitorInstance.ON_STEP, 0.0)
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_eq(rules.state.visitors[A].place, VisitorInstance.ON_STEP)
	assert_eq(rules.travellers(VisitorInstance.ON_STEP), [A])


# The same for a human and an impostor: the rate of losses gives nothing away,
# only the sound does (decided by Leonardo on 18/12).
func test_the_loss_grows_with_the_road_the_strain_and_the_dark() -> void:
	var rules := _riding(VisitorInstance.ON_STEP, 0.0)
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	var balance := rules._content.balance()
	balance.step_loss_chance = 0.1
	balance.step_loss_per_length = 0.05
	balance.step_loss_per_strain = 0.01
	balance.step_loss_most = 0.6
	balance.step_loss_dark_factor = 2.0
	rules._content.road(ContentFixture.NEAR_FAR).length = 2
	assert_gt(rules.expedition_strain(), 0)
	var lit := 0.1 + 0.05 * 2 + 0.01 * rules.expedition_strain()
	assert_almost_eq(rules.step_loss_chance_on(ContentFixture.NEAR_FAR), lit, 0.0001)
	balance.step_loss_per_length = 1.0
	assert_almost_eq(rules.step_loss_chance_on(ContentFixture.NEAR_FAR), 0.6, 0.0001, "never past the most")
	balance.step_loss_per_length = 0.05
	rules.state.oil = 0
	assert_false(rules.lantern_burns())
	assert_almost_eq(rules.step_loss_chance_on(ContentFixture.NEAR_FAR), lit * 2.0, 0.0001, "the dark multiplies it")


func test_whoever_is_lost_never_knocks_again_and_frees_the_place() -> void:
	var rules := _riding(VisitorInstance.ON_STEP, 0.0)
	var balance := rules._content.balance()
	_certain_loss(rules)
	balance.step_room = 1
	assert_false(rules.has_room(VisitorInstance.ON_STEP))
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_true(rules.has_room(VisitorInstance.ON_STEP))
	balance.knock_chance = 1.0
	# Back to the entry and out again over three expeditions, every road bringing
	# a knock: only B ever comes.
	for i: int in 3:
		for leg: int in 2:
			assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
			rules.submit(PassTime.new(100000))
			if rules.visitor_at_door() != &"":
				rules.submit(IgnoreVisitor.new(rules.visitor_at_door()))
			if leg == 0:
				assert_true(rules.submit(ReturnToRefuge.new()))
				assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_gt(rules.state.facts.count(FactTypes.VISITOR_KNOCKED, {"visitor": B}), 0)
	assert_eq(rules.state.visitors[A].place, VisitorInstance.LOST)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_KNOCKED, {"visitor": A}), 0)


# The fogueira (#97) chooses who travels again: until then, whoever came back
# stays at the refuge, and the road takes nobody from it.
func test_whoever_came_back_to_the_refuge_is_not_on_the_road() -> void:
	var rules := _riding(VisitorInstance.ON_STEP, 0.0)
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	_certain_loss(rules)
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_eq(rules.state.visitors[A].place, VisitorInstance.ON_STEP)
	assert_eq(rules.travellers(VisitorInstance.ON_STEP), [])


func test_an_impostor_inside_may_take_some_oil() -> void:
	var rules := _riding(VisitorInstance.INSIDE, 1.0)
	var balance := rules._content.balance()
	balance.mischief_chance = 1.0
	balance.mischief_snuff_share = 0.0
	balance.mischief_oil = 3
	var strain_before := rules.expedition_strain()
	var oil_before := rules.oil_left()
	var road := rules._content.road(ContentFixture.GATE_NEAR)
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_eq(rules.state.facts.count(FactTypes.OIL_TAKEN, {"visitor": A}), 1)
	var burned := road.length * balance.oil_per_length
	var strained := road.length * balance.strain_per_length
	assert_eq(rules.oil_left(), oil_before - burned - 3)
	assert_eq(rules.expedition_strain(), strain_before + strained, "taken oil is no distance: the knocks do not count it")
	assert_eq(rules.state.visitors[A].place, VisitorInstance.INSIDE)


func test_an_impostor_inside_may_put_the_lantern_out_until_the_next_road() -> void:
	var rules := _riding(VisitorInstance.INSIDE, 1.0)
	var balance := rules._content.balance()
	balance.mischief_chance = 1.0
	balance.mischief_snuff_share = 1.0
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_eq(rules.state.facts.count(FactTypes.LANTERN_SNUFFED, {"visitor": A}), 1)
	assert_gt(rules.oil_left(), 0)
	assert_false(rules.lantern_burns())
	assert_eq(rules.flame(), RunRules.FLAME_OUT)
	balance.mischief_chance = 0.0
	assert_true(Ride.take(rules, ContentFixture.NEAR_FAR))
	assert_true(rules.lantern_burns(), "lit again on the next road")


# REGRESSÃO — review of #96, finding 1: a lantern put out burns nothing.
# Raising it at the stop shows nothing, and must not cost the oil it still holds.
func test_a_lantern_put_out_burns_no_oil_at_the_stop() -> void:
	var defs := ContentFixture.region_with_stop()
	var lantern := ContentFixture.find(defs, ContentFixture.LANTERN) as InvestigationDef
	lantern.oil_cost = 1
	lantern.needs_light = true
	defs.append(ContentFixture.visitor(A, 1.0))
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)
	assert_true(rules.submit(OpenDoor.new(A)))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	var balance := rules._content.balance()
	balance.mischief_chance = 1.0
	balance.mischief_snuff_share = 1.0
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_false(rules.lantern_burns())
	var oil := rules.oil_left()
	var strain := rules.expedition_strain()
	assert_gt(oil, 0)
	assert_true(rules.submit(SearchStop.new(ContentFixture.LANTERN)))
	assert_eq(rules.oil_left(), oil)
	assert_eq(rules.expedition_strain(), strain)
	balance.mischief_chance = 0.0
	assert_true(Ride.take(rules, ContentFixture.NEAR_FAR))
	assert_true(rules.lantern_burns())
	var road := rules._content.road(ContentFixture.NEAR_FAR)
	assert_eq(rules.oil_left(), oil - road.length * balance.oil_per_length, "the search in the dark is never charged later")


# REGRESSÃO — review of #96, finding 2: every harm of one road reads the lantern
# and the oil as the road found them, so what an impostor does never hangs on
# what one before it in id order is (docs/arquitetura.md, section 6).
func test_one_impostor_harming_does_not_change_the_next_ones_harm() -> void:
	var outcomes: Array = []
	for first_chance: float in [0.0, 1.0]:
		var defs := ContentFixture.region()
		defs.append_array([ContentFixture.visitor(A, first_chance), ContentFixture.visitor(B, 1.0)])
		defs.append_array(ContentFixture.door())
		var rules := ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)
		assert_true(rules.submit(OpenDoor.new(A)))
		rules.state.visitors[B].knock_again()
		assert_true(rules.submit(OpenDoor.new(B)))
		assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
		var balance := rules._content.balance()
		balance.mischief_snuff_share = 1.0
		balance.mischief_chance = 0.5
		balance.mischief_dark_factor = 2.0
		# A's roll acts under a lit lantern, B's only in the dark: B is harmless
		# unless A's harm is read before B's.
		rules.state.rngs.get_rng(RunRngs.JOURNEY).state = _journey_state(0.5)
		assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
		outcomes.append(rules.state.facts.count(FactTypes.OIL_TAKEN, {"visitor": B}) + rules.state.facts.count(FactTypes.LANTERN_SNUFFED, {"visitor": B}))
	assert_eq(outcomes[0], outcomes[1], "B's harm hung on A's nature")


func test_a_lantern_put_out_counts_as_dark_for_the_knocks() -> void:
	var rules := _riding(VisitorInstance.INSIDE, 1.0)
	var balance := rules._content.balance()
	balance.knock_chance = 0.2
	rules._content.region(ContentFixture.REGION).dark_knock_factor = 2.0
	balance.mischief_chance = 1.0
	balance.mischief_snuff_share = 1.0
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_almost_eq(rules.knock_chance(), 0.4, 0.0001)


func test_a_human_inside_does_no_harm() -> void:
	var rules := _riding(VisitorInstance.INSIDE, 0.0)
	var balance := rules._content.balance()
	balance.mischief_chance = 1.0
	var oil_before := rules.oil_left()
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_eq(rules.state.facts.count(FactTypes.OIL_TAKEN), 0)
	assert_eq(rules.state.facts.count(FactTypes.LANTERN_SNUFFED), 0)
	assert_eq(rules.oil_left(), oil_before - rules._content.road(ContentFixture.GATE_NEAR).length * balance.oil_per_length)


# With nothing left to take or put out, nothing happens: a fact of harm that
# did none would be a lie in the log.
func test_with_the_lantern_dry_the_impostor_finds_nothing_to_harm() -> void:
	var rules := _riding(VisitorInstance.INSIDE, 1.0)
	var balance := rules._content.balance()
	rules.state.oil = 1
	balance.mischief_chance = 1.0
	balance.mischief_snuff_share = 1.0
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_eq(rules.state.facts.count(FactTypes.OIL_TAKEN), 0)
	assert_eq(rules.state.facts.count(FactTypes.LANTERN_SNUFFED), 0)


func test_the_impostor_harms_more_in_the_dark() -> void:
	var rules := _riding(VisitorInstance.INSIDE, 1.0)
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	var balance := rules._content.balance()
	balance.mischief_chance = 0.3
	balance.mischief_dark_factor = 2.0
	assert_almost_eq(rules.mischief_chance(), 0.3, 0.0001)
	rules.state.oil = 0
	assert_false(rules.lantern_burns())
	assert_almost_eq(rules.mischief_chance(), 0.6, 0.0001)
	balance.mischief_chance = 0.8
	assert_almost_eq(rules.mischief_chance(), 1.0, 0.0001, "never past certain")


# The journey draws from a generator of its own (docs/arquitetura.md, section
# 6): riders aboard change neither the knocks nor the weather.
func test_the_journey_draws_from_its_own_generator() -> void:
	var with_rider := _riding(VisitorInstance.ON_STEP, 0.0)
	var alone := ContentFixture.start_at_the_door(_content(0.0), SEED)
	alone.submit(IgnoreVisitor.new(A))
	assert_true(alone.submit(EnterRegion.new(ContentFixture.REGION)))
	for rules: RunRules in [with_rider, alone]:
		rules._content.balance().knock_chance = 0.5
		rules._content.balance().step_loss_chance = 0.5
		assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	for system: StringName in [RunRngs.DOOR, RunRngs.WEATHER, RunRngs.VISITORS, RunRngs.TELLS, RunRngs.HOOK]:
		assert_eq(with_rider.state.rngs.get_rng(system).state, alone.state.rngs.get_rng(system).state, String(system))
	assert_ne(with_rider.state.rngs.get_rng(RunRngs.JOURNEY).state, alone.state.rngs.get_rng(RunRngs.JOURNEY).state)


# Each traveller draws the same rolls whatever their nature and place, so what
# happens to one never depends on what the others are.
func test_the_journey_generator_moves_the_same_whatever_the_natures() -> void:
	var human := _riding(VisitorInstance.INSIDE, 0.0)
	var impostor := _riding(VisitorInstance.INSIDE, 1.0)
	for rules: RunRules in [human, impostor]:
		rules._content.balance().mischief_chance = 1.0
		assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_eq(human.state.rngs.get_rng(RunRngs.JOURNEY).state, impostor.state.rngs.get_rng(RunRngs.JOURNEY).state)


# REGRESSÃO — review of #156: putting the lantern out on the last second, to
# light it again at the stop, saved it from the impostor who would put it out.
func test_putting_the_lantern_out_before_arriving_does_not_save_it() -> void:
	var rules := _riding(VisitorInstance.INSIDE, 1.0)
	var balance := rules._content.balance()
	balance.mischief_chance = 1.0
	balance.mischief_snuff_share = 1.0
	rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	rules.submit(PutOutLantern.new())
	Ride.arrive(rules)
	assert_eq(rules.state.facts.count(FactTypes.LANTERN_SNUFFED), 1)
	assert_false(rules.submit(LightLantern.new()), "it burns again at the stop")


# REGRESSÃO — review of #156: the last oil taken on the road is dark for the
# knock of that road, as a lantern put out is.
func test_the_last_oil_taken_is_dark_for_the_knock() -> void:
	for oil: int in [1, 5]:
		var rules := _riding(VisitorInstance.INSIDE, 1.0)
		var balance := rules._content.balance()
		balance.mischief_chance = 1.0
		balance.mischief_snuff_share = 0.0
		balance.mischief_oil = 1
		balance.oil_per_length = 0
		balance.knock_chance = 1.0
		balance.knock_chance_most = 1.0
		rules._content.region(ContentFixture.REGION).dark_knock_factor = 0.0
		rules.state.facts.record(FactTypes.VISITOR_KNOCKED, 1, {"visitor": A})
		rules.state.oil = oil
		Ride.take(rules, ContentFixture.GATE_NEAR)
		assert_eq(rules.state.facts.count(FactTypes.OIL_TAKEN), 1)
		assert_eq(rules.state.next_knock == RunState.NO_KNOCK, oil == 1, "with %d of oil" % oil)


# REGRESSÃO — checklist of #156: the road's length took the last oil as the
# carriage set off, and its draws still counted the lantern as burning.
func test_a_road_that_empties_the_lantern_is_dark_for_its_draws() -> void:
	for oil: int in [2, 5]:
		var rules := _riding(VisitorInstance.ON_STEP, 0.0)
		_only_the_light_draws(rules)
		rules._content.balance().oil_per_length = 2
		rules.state.oil = oil
		Ride.take(rules, ContentFixture.GATE_NEAR)
		assert_eq(rules.state.visitors[A].place == VisitorInstance.LOST, oil == 5, "with %d of oil" % oil)
		assert_eq(rules.state.next_knock == RunState.NO_KNOCK, oil == 2, "with %d of oil" % oil)


func test_the_lantern_put_out_by_an_impostor_is_dark_for_the_knock() -> void:
	for snuffs: bool in [true, false]:
		var rules := _riding(VisitorInstance.INSIDE, 1.0)
		_only_the_light_draws(rules)
		rules._content.balance().mischief_chance = 1.0
		rules._content.balance().mischief_snuff_share = 1.0 if snuffs else 0.0
		Ride.take(rules, ContentFixture.GATE_NEAR)
		assert_eq(rules.state.facts.count(FactTypes.LANTERN_SNUFFED), int(snuffs))
		assert_eq(rules.state.next_knock == RunState.NO_KNOCK, snuffs, "snuffs: %s" % snuffs)


# The dark keeps everybody away and the light lets them all through, so what came
# of a road says which of the two it was drawn in.
func _only_the_light_draws(rules: RunRules) -> void:
	var balance := rules._content.balance()
	balance.step_loss_chance = 1.0
	balance.step_loss_most = 1.0
	balance.step_loss_dark_factor = 0.0
	balance.knock_chance = 1.0
	balance.knock_chance_most = 1.0
	rules._content.region(ContentFixture.REGION).dark_knock_factor = 0.0
	# Somebody already came to the door: no road owes the first knock.
	rules.state.facts.record(FactTypes.VISITOR_KNOCKED, 1, {"visitor": A})


# A out in the region, riding where the test says, on its first point; the knocks
# and the road's harms off until the test turns them on.
func _riding(place: StringName, impostor_chance: float) -> RunRules:
	var rules := ContentFixture.start_at_the_door(_content(impostor_chance), SEED)
	var command: Command = LetClimb.new(A) if place == VisitorInstance.ON_STEP else OpenDoor.new(A)
	assert_true(rules.submit(command))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	return rules


func _content(impostor_chance: float) -> ContentDB:
	var defs := ContentFixture.region()
	defs.append_array([ContentFixture.visitor(A, impostor_chance), ContentFixture.visitor(B, 0.0)])
	defs.append_array(ContentFixture.door())
	return ContentFixture.db(defs)


# A state of the journey generator whose first roll holds at `chance` and whose
# third (the second traveller's) does not.
func _journey_state(chance: float) -> int:
	var probe := RandomNumberGenerator.new()
	for candidate: int in range(1, 1000):
		probe.seed = candidate
		var start := probe.state
		var first := probe.randf()
		probe.randf()
		if first < chance and probe.randf() >= chance:
			return start
	fail_test("no seed under 1000 gives the rolls asked")
	return 0


func _certain_loss(rules: RunRules) -> void:
	rules._content.balance().step_loss_chance = 1.0
	rules._content.balance().step_loss_most = 1.0
