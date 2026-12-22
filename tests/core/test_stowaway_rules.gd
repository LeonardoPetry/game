# The stowaway (card #99; docs/brainstorm.md, "O clandestino"): one held off or
# ignored at the door may climb onto the roof instead of leaving, human or
# impostor, and the player is not told. From time to time they make a noise they
# did not mean to, which says that somebody is there and not who. Through the
# periscope, by the lantern's light, the player sees them and may call them to the
# door. At the refuge they are gone.
extends GutTest

const SEED := 20261222
const KNOCKER := &"visitor.knocker"
const SECOND := &"visitor.second"


func test_one_held_off_climbs_onto_the_roof() -> void:
	for impostor: float in [0.0, 1.0]:
		var rules := _on_the_road(1.0, impostor)
		assert_true(rules.submit(HoldDoor.new(KNOCKER, 1000)))
		assert_eq(rules.stowaway(), KNOCKER)
		assert_eq(rules.visitor_at_door(), &"")
		assert_eq(rules.state.facts.count(FactTypes.STOWAWAY_CLIMBED, {"visitor": KNOCKER}), 1)
		assert_gt(rules.state.next_noise, rules.state.time_of_day)


func test_one_ignored_who_would_leave_climbs_and_one_with_another_plan_does_not() -> void:
	var leaves := _on_the_road()
	leaves.submit(IgnoreVisitor.new(KNOCKER))
	assert_eq(leaves.stowaway(), KNOCKER)
	var waits := _on_the_road()
	_plan_only(waits, RunState.IGNORED_WAIT)
	waits.submit(IgnoreVisitor.new(KNOCKER))
	assert_eq(waits.stowaway(), &"")
	assert_eq(waits.state.ignored, KNOCKER)


func test_with_no_chance_nobody_climbs() -> void:
	var rules := _on_the_road(0.0)
	rules.submit(HoldDoor.new(KNOCKER, 1000))
	assert_eq(rules.stowaway(), &"")
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.AWAY)
	assert_eq(rules.state.next_noise, RunState.NO_NOISE)


# The door gave: the visitor is in, and nobody is on the roof.
func test_one_who_forces_the_door_is_inside_and_not_on_the_roof() -> void:
	var rules := _on_the_road(1.0, 1.0)
	(rules._content.visitor(KNOCKER) as VisitorDef).held_reaction = VisitorDef.HELD_FORCES
	assert_gt(rules.presses_to_hold(KNOCKER), 0)
	rules.submit(HoldDoor.new(KNOCKER, 0))
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.INSIDE)
	assert_eq(rules.stowaway(), &"")


# The refuge is the safe zone (card #97), and driving off leaves them behind.
func test_nobody_climbs_at_the_refuge_nor_when_the_carriage_drives_off() -> void:
	var at_refuge := ContentFixture.start_at_the_door(_db(1.0, 0.0), SEED)
	at_refuge.submit(HoldDoor.new(KNOCKER, 1000))
	assert_eq(at_refuge.stowaway(), &"")
	var driving := _on_the_road()
	assert_true(driving.submit(TravelRoad.new(ContentFixture.GATE_NEAR)))
	assert_eq(driving.stowaway(), &"")


func test_one_at_a_time() -> void:
	var rules := _on_the_road()
	rules.submit(HoldDoor.new(KNOCKER, 1000))
	rules.state.visitors[SECOND].knock_again()
	rules.submit(HoldDoor.new(SECOND, 1000))
	assert_eq(rules.stowaway(), KNOCKER)
	assert_eq(rules.state.visitors[SECOND].place, VisitorInstance.AWAY)


# The generator moves the same whether or not someone climbs (section 6).
func test_the_draw_moves_the_same_whatever_comes_out() -> void:
	var states: Array[int] = []
	for chance: float in [0.0, 1.0]:
		var rules := _on_the_road(chance)
		rules.submit(HoldDoor.new(KNOCKER, 1000))
		states.append(rules.state.rngs.get_rng(RunRngs.STOWAWAY).state)
	assert_eq(states[0], states[1])
	assert_ne(states[0], RunRngs.fresh_state(SEED, RunRngs.STOWAWAY))


func test_the_noises_come_again_and_again_and_name_one_of_the_kinds() -> void:
	var rules := _aboard()
	for heard: int in range(1, 6):
		var due := rules.state.next_noise
		var gap := due - rules.state.time_of_day
		assert_between(gap, 200, 400, "20 to 40 s")
		rules.submit(PassTime.new(gap - 1))
		assert_eq(rules.state.facts.count(FactTypes.STOWAWAY_HEARD), heard - 1, "too early")
		rules.submit(PassTime.new(1))
		assert_eq(rules.state.facts.count(FactTypes.STOWAWAY_HEARD), heard)
	for fact: Fact in rules.state.facts.entries():
		if fact.type == FactTypes.STOWAWAY_HEARD:
			assert_has(RunState.NOISES, StringName(fact.args["noise"]))


func test_a_long_step_hears_what_many_short_ones_hear() -> void:
	var long := _aboard()
	var short := _aboard()
	long.submit(PassTime.new(1500))
	for i: int in 1500:
		short.submit(PassTime.new(1))
	assert_gt(long.state.facts.count(FactTypes.STOWAWAY_HEARD), 2)
	assert_eq(long.state.to_dict(), short.state.to_dict())


func test_they_ride_along_and_no_knock_brings_them() -> void:
	var rules := _aboard()
	rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	assert_eq(rules.stowaway(), KNOCKER)
	assert_does_not_have(rules.travellers(VisitorInstance.ON_STEP), KNOCKER)
	assert_does_not_have(rules.travellers(VisitorInstance.INSIDE), KNOCKER)
	rules.state.next_knock = rules.state.time_of_day + 1
	rules.submit(PassTime.new(2))
	assert_ne(rules.visitor_at_door(), KNOCKER)


func test_the_periscope_finds_them_and_the_player_calls_them_to_the_door() -> void:
	var rules := _at_the_periscope()
	assert_true(rules.can_call_stowaway())
	assert_false(rules.submit(CallStowaway.new(SECOND)), "someone else is not up there")
	assert_true(rules.submit(CallStowaway.new(KNOCKER)))
	assert_eq(rules.visitor_at_door(), KNOCKER)
	assert_eq(rules.stowaway(), &"")
	assert_eq(rules.state.next_noise, RunState.NO_NOISE)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_KNOCKED, {"visitor": KNOCKER}), 1)
	# Found once, they do not climb again in this expedition.
	rules.submit(HoldDoor.new(KNOCKER, 1000))
	assert_eq(rules.stowaway(), &"")


# REGRESSÃO — review of #99: the road's knock was still on its way behind the one
# called, so a second one came with no road between them.
func test_the_one_called_takes_the_place_of_a_knock_on_its_way() -> void:
	var rules := _at_the_periscope()
	rules.state.next_knock = rules.state.time_of_day + 50
	assert_true(rules.submit(CallStowaway.new(KNOCKER)))
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK)
	rules.submit(HoldDoor.new(KNOCKER, 1000))
	rules.submit(PassTime.new(60))
	assert_eq(rules.visitor_at_door(), &"")


# A save made as the fact is recorded must be one the reader takes.
func test_a_save_made_as_they_climb_is_whole() -> void:
	var rules := _on_the_road()
	var saved: Array[RunState] = []
	rules.fact_recorded.connect(func(fact: Fact) -> void:
		if fact.type == FactTypes.STOWAWAY_CLIMBED:
			saved.append(RunSave.from_text(RunSave.to_text(rules.state))))
	rules.submit(HoldDoor.new(KNOCKER, 1000))
	assert_eq(saved.size(), 1)
	assert_not_null(saved[0])


func test_only_the_periscope_with_light_and_a_free_door_shows_them() -> void:
	var dark := _at_the_periscope()
	dark.submit(PutOutLantern.new())
	assert_false(dark.can_call_stowaway(), "in the dark")
	var walking := _at_the_periscope()
	walking.submit(LeavePost.new())
	assert_false(walking.can_call_stowaway(), "away from the periscope")
	assert_false(walking.submit(CallStowaway.new(KNOCKER)))
	var busy := _at_the_periscope()
	busy.state.visitors[SECOND].knock_again()
	assert_false(busy.can_call_stowaway(), "with someone at the door")
	var nobody := _on_the_road(0.0)
	assert_false(nobody.can_call_stowaway())


func test_at_the_refuge_and_on_a_new_day_they_are_gone() -> void:
	var back := _aboard()
	assert_true(back.submit(ReturnToRefuge.new()))
	var next_day := _aboard()
	next_day.submit(StartNextDay.new())
	for rules: RunRules in [back, next_day]:
		assert_eq(rules.stowaway(), &"")
		assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.AWAY)
		assert_eq(rules.state.next_noise, RunState.NO_NOISE)


func _aboard() -> RunRules:
	var rules := _on_the_road()
	rules.submit(HoldDoor.new(KNOCKER, 1000))
	assert_eq(rules.stowaway(), KNOCKER)
	return rules


func _at_the_periscope() -> RunRules:
	var rules := _aboard()
	rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	rules.state.next_knock = RunState.NO_KNOCK
	assert_eq(rules.current_stop(), ContentFixture.STOP)
	assert_true(rules.submit(EnterPost.new(RunState.POST_PERISCOPE)))
	return rules


func _on_the_road(chance: float = 1.0, impostor: float = 0.0) -> RunRules:
	var rules := ContentFixture.start_at_the_door(_db(chance, impostor), SEED)
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	rules.state.next_knock = RunState.NO_KNOCK
	for id: StringName in [KNOCKER, SECOND]:
		rules.state.visitors[id].place = VisitorInstance.AWAY
	rules.state.visitors[KNOCKER].knock_again()
	return rules


func _plan_only(rules: RunRules, plan: StringName) -> void:
	var balance := rules._content.balance()
	balance.ignored_leave_weight = 0
	balance.set("ignored_%s_weight" % plan, 1)


func _db(chance: float, impostor: float) -> ContentDB:
	var defs := ContentFixture.region_with_stop()
	var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
	balance.stowaway_chance = chance
	balance.noise_least = 20.0
	balance.noise_most = 40.0
	balance.ignored_leave_weight = 1
	balance.ignored_wait_weight = 0
	balance.ignored_window_weight = 0
	balance.ignored_later_weight = 0
	defs.append_array([ContentFixture.visitor(KNOCKER, impostor), ContentFixture.visitor(SECOND, 0.0)])
	return ContentFixture.db(defs)
