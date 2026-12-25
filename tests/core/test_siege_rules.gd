# The Feira's siege (card #49; docs/brainstorm.md, "A Feira: o cerco"): the
# region's world draws one of its stops for the siege, and arriving there the
# first time the crowd closes in. The named visitors still out in the world are
# in it; the player calls them to the door one at a time, the patience wears
# faster, the crowd hides the stop, and riding off abandons whoever waited.
# The fixture's numbers: patience 5 at 10 s a point (100 steps), N is 1, and
# away from the door the time leaves 320 steps for N (test_patience_rules.gd).
# Left out on purpose: how the crowd looks (tests/game/test_crowd_view.gd).
extends GutTest

const SEED := 20261219
const KNOCKER := &"visitor.knocker"
const SECOND := &"visitor.second"
const STOP := ContentFixture.STOP
## What the time leaves a visitor away from the door: 500 - 320 - 1.
# The most the siege's time wears off a visitor away from the door: 500 steps,
# less what N needs at the door at the siege's pace (each door second counts
# twice: 2×60 to answer, 200 for the action, 2×60 after it), less the step a
# visitor away never loses.
const MOST_WORN := 59


func test_a_region_with_a_siege_draws_its_stop() -> void:
	var rules := _rules([_visitor(KNOCKER)])
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	assert_eq(rules.state.regions[ContentFixture.REGION].siege_stop, STOP)


func test_a_region_without_a_siege_draws_none() -> void:
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(ContentFixture.region_with_stop()), SEED)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	assert_eq(rules.state.regions[ContentFixture.REGION].siege_stop, &"")


# The siege is drawn after everything else of the world, so the seeds of the
# runs before it draw the same finds and rumors.
func test_the_siege_draws_nothing_else_differently() -> void:
	var plain := ContentFixture.start_at_the_door(ContentFixture.db(ContentFixture.region_with_stop()), SEED)
	var besieged := _rules([])
	for rules: RunRules in [plain, besieged]:
		rules.submit(EnterRegion.new(ContentFixture.REGION))
	var before := plain.state.regions[ContentFixture.REGION]
	var after := besieged.state.regions[ContentFixture.REGION]
	assert_eq(after.finds, before.finds)
	assert_eq(after.rumor_truths, before.rumor_truths)


func test_entering_again_keeps_the_siege_stop() -> void:
	var rules := _rules([_visitor(KNOCKER)])
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.state.regions[ContentFixture.REGION].siege_stop = &"stop.kept"
	rules.submit(ReturnToRefuge.new())
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	assert_eq(rules.state.regions[ContentFixture.REGION].siege_stop, &"stop.kept")


# The siege takes the place of the run's first knock, and whoever waited in it is
# abandoned, which is no visit to the door: the next expedition's road is still
# sure to bring someone (card #134).
func test_a_siege_on_the_first_road_does_not_spend_the_first_knock() -> void:
	var db := _db([_visitor(KNOCKER), _visitor(SECOND)])
	db.balance().knock_chance = 0.0
	db.balance().knock_chance_per_strain = 0.0
	var rules := RunRules.start(db, SEED)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, ContentFixture.GATE_NEAR)
	assert_true(rules.siege_active())
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK)
	Ride.take(rules, ContentFixture.GATE_NEAR)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_ABANDONED), 2)
	rules.submit(PassTime.new(100000))
	assert_eq(rules.visitor_at_door(), &"", "one abandoned came back in the same expedition")
	assert_true(rules.submit(ReturnToRefuge.new()))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, ContentFixture.GATE_NEAR)
	assert_ne(rules.state.next_knock, RunState.NO_KNOCK)


func test_arriving_at_the_siege_stop_begins_the_siege() -> void:
	var rules := _besieged()
	assert_true(rules.siege_active())
	assert_eq(rules.state.facts.count(FactTypes.SIEGE_BEGAN, {"stop": STOP}), 1)
	assert_eq(rules.crowd(), [KNOCKER, SECOND] as Array[StringName])


# Card #156: the crowd hides the finds from afar as it does at the stop.
func test_the_siege_ahead_hides_the_finds_from_the_road() -> void:
	var rules := _rules([_visitor(KNOCKER), _visitor(SECOND)])
	rules.submit(IgnoreVisitor.new(KNOCKER))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	assert_true(rules.siege_ahead())
	assert_eq(rules.crowd(), [], "the siege began on the road")
	assert_eq(rules.crowd_in_view(), [KNOCKER, SECOND])
	assert_eq(rules.plain_finds_in_view(), [])
	rules.state.regions[ContentFixture.REGION].siege_stop = &""
	assert_eq(rules.plain_finds_in_view(), [ContentFixture.FIND_PLAIN], "nothing was there to hide")


func test_the_gate_and_the_refuge_are_never_besieged() -> void:
	var rules := _rules([_visitor(KNOCKER)])
	assert_false(rules.siege_active(), "at the refuge")
	assert_eq(rules.crowd(), [] as Array[StringName])
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	assert_false(rules.siege_active(), "at the gate")


# The crowd takes the place of the knock the road to it drew, and no road knock
# comes while it lasts: only the player calls someone to the door.
func test_no_road_knock_comes_during_the_siege() -> void:
	var rules := _besieged()
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK)
	rules.state.next_knock = rules.state.time_of_day + 1
	rules.submit(PassTime.new(10))
	assert_eq(rules.visitor_at_door(), &"")
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_KNOCKED), 0)


func test_the_siege_happens_once_a_run() -> void:
	var rules := _besieged()
	Ride.take(rules, ContentFixture.NEAR_FAR)
	Ride.take(rules, ContentFixture.NEAR_FAR)
	assert_eq(rules.current_stop(), STOP)
	assert_false(rules.siege_active())
	assert_eq(rules.state.facts.count(FactTypes.SIEGE_BEGAN), 1)


# The crowd hides the stop: nothing is searched, hooked or seen there, and the
# finds are there again once the siege is over.
func test_the_crowd_hides_the_stop() -> void:
	var rules := _besieged()
	assert_false(rules.can_search_stop())
	assert_false(rules.submit(SearchStop.new(ContentFixture.PERISCOPE)))
	assert_eq(rules.finds_in_plain_sight(), [] as Array[StringName])
	assert_false(rules.can_throw_hook())
	Ride.take(rules, ContentFixture.NEAR_FAR)
	Ride.take(rules, ContentFixture.NEAR_FAR)
	assert_true(rules.can_search_stop())
	assert_eq(rules.finds_in_plain_sight(), [ContentFixture.FIND_PLAIN] as Array[StringName])


# The stop is still there to look at during the siege, though not to search: the
# window and the periscope show the crowd. A knock takes the view, as always.
func test_the_besieged_stop_is_watched_but_not_searched() -> void:
	var rules := _besieged()
	assert_true(rules.can_watch_stop())
	assert_false(rules.can_search_stop())
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	rules.submit(CallFromCrowd.new(SECOND))
	assert_false(rules.can_watch_stop(), "someone is at the door")


func test_calling_from_the_window_brings_them_to_the_door() -> void:
	var rules := _besieged()
	assert_false(rules.can_call_from_crowd(), "walking")
	assert_false(rules.submit(CallFromCrowd.new(SECOND)))
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	assert_true(rules.can_call_from_crowd())
	assert_true(rules.submit(CallFromCrowd.new(SECOND)))
	assert_eq(rules.visitor_at_door(), SECOND)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_KNOCKED, {"visitor": SECOND}), 1)
	assert_eq(rules.crowd(), [KNOCKER] as Array[StringName])
	assert_false(rules.can_call_from_crowd(), "someone is at the door")
	assert_false(rules.submit(CallFromCrowd.new(KNOCKER)))


func test_a_covered_window_calls_nobody_but_the_periscope_does() -> void:
	var rules := _besieged()
	rules.submit(CoverWindow.new())
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	assert_false(rules.can_call_from_crowd())
	assert_false(rules.submit(CallFromCrowd.new(SECOND)))
	rules.submit(LeavePost.new())
	rules.submit(EnterPost.new(RunState.POST_PERISCOPE))
	assert_true(rules.submit(CallFromCrowd.new(SECOND)))


func test_only_who_is_in_the_crowd_is_called() -> void:
	var rules := _besieged()
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	assert_false(rules.submit(CallFromCrowd.new(&"visitor.nobody")))
	rules.submit(CallFromCrowd.new(SECOND))
	rules.submit(IgnoreVisitor.new(SECOND))
	assert_eq(rules.crowd(), [KNOCKER] as Array[StringName], "the ignored one is turned away")
	rules.state.ignored_plan = &""
	assert_false(rules.submit(CallFromCrowd.new(SECOND)))


func test_outside_the_siege_nobody_is_called() -> void:
	var rules := _besieged()
	Ride.take(rules, ContentFixture.NEAR_FAR)
	rules.submit(EnterPost.new(RunState.POST_PERISCOPE))
	assert_false(rules.can_call_from_crowd())
	assert_false(rules.submit(CallFromCrowd.new(KNOCKER)))


# Riding off is leaving them all: the one at the door is ignored, as on any
# road, and whoever waited in the crowd is abandoned. Both knock again only in a
# later expedition.
func test_riding_off_abandons_the_crowd() -> void:
	var rules := _besieged()
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	rules.submit(CallFromCrowd.new(SECOND))
	rules.submit(LeavePost.new())
	Ride.take(rules, ContentFixture.NEAR_FAR)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_IGNORED, {"visitor": SECOND}), 1)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_ABANDONED, {"visitor": KNOCKER}), 1)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_ABANDONED), 1)
	rules.state.ignored_plan = &""
	rules.state.next_knock = rules.state.time_of_day + 1
	rules.submit(PassTime.new(10))
	assert_eq(rules.visitor_at_door(), &"", "nobody left to knock this expedition")


# Waiting in the crowd wears the patience twice as fast (siege_wear_factor), but
# away from the door the time leaves what N needs at the door at that pace.
# REGRESSÃO — review of #49: the floor priced the door's seconds at the road's
# pace, so one called from a worn crowd waited out before N could be shown.
func test_the_crowd_wears_faster_but_keeps_what_n_needs() -> void:
	var rules := _besieged()
	rules.submit(PassTime.new(20))
	assert_eq(rules.state.visitors[KNOCKER].worn_steps, 40)
	assert_eq(rules.state.visitors[SECOND].worn_steps, 40)
	rules.submit(PassTime.new(10000))
	assert_eq(rules.state.visitors[KNOCKER].worn_steps, MOST_WORN)
	Ride.take(rules, ContentFixture.NEAR_FAR)
	rules.submit(PassTime.new(1000))
	assert_eq(rules.state.visitors[KNOCKER].worn_steps, MOST_WORN, "nobody waits away from the siege")


# A factor like 1.5 wears 3 steps every 2, whether the time passes a step at a
# time, as the clock passes it, or all at once.
func test_a_fractional_factor_wears_the_same_a_step_at_a_time() -> void:
	var stepped := _besieged(1.5)
	var at_once := _besieged(1.5)
	for i: int in 10:
		stepped.submit(PassTime.new(1))
	at_once.submit(PassTime.new(10))
	assert_eq(stepped.state.visitors[KNOCKER].worn_steps, 15)
	assert_eq(at_once.state.visitors[KNOCKER].worn_steps, 15)


func test_the_one_at_the_door_wears_faster_and_goes_at_half_the_time() -> void:
	var rules := _besieged()
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	rules.submit(CallFromCrowd.new(SECOND))
	rules.submit(LeavePost.new())
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(PassTime.new(240))
	assert_eq(rules.state.visitors[SECOND].worn_steps, 480)
	assert_eq(rules.state.facts.count(FactTypes.WAITED_OUT), 0)
	rules.submit(PassTime.new(20))
	assert_eq(rules.state.facts.count(FactTypes.WAITED_OUT, {"visitor": SECOND}), 1)


# Every named visitor still in the world is in the crowd: the first knocks
# before the expedition and is ignored before the expedition, so neither was turned
# away in it.
func _besieged(wear_factor := 2.0) -> RunRules:
	var db := _db([_visitor(KNOCKER), _visitor(SECOND)])
	db.balance().siege_wear_factor = wear_factor
	var rules := ContentFixture.start_at_the_door(db, SEED)
	rules.submit(IgnoreVisitor.new(KNOCKER))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, ContentFixture.GATE_NEAR)
	return rules


func _rules(visitors: Array[VisitorDef]) -> RunRules:
	return ContentFixture.start_at_the_door(_db(visitors), SEED)


# The region with its stop, besieged.
func _db(visitors: Array[VisitorDef]) -> ContentDB:
	var defs := ContentFixture.region_with_stop()
	(ContentFixture.find(defs, ContentFixture.REGION) as RegionDef).mechanic = SiegeDef.new()
	defs.append_array(visitors)
	var db := ContentFixture.db(defs)
	db.balance().siege_wear_factor = 2.0
	return db


func _visitor(id: StringName) -> VisitorDef:
	var visitor := ContentFixture.visitor(id, 0.0)
	visitor.seconds_per_patience = 10.0
	return visitor


# REGRESSÃO — review of #49: the lightning only lit a stop that could be
# searched, so at the besieged one it lit nothing, not even the crowd. It lights
# the stop and still shows no find there.
func test_the_lightning_lights_the_besieged_stop_and_shows_no_find() -> void:
	var rules := _besieged()
	rules.submit(EnterPost.new(RunState.POST_PERISCOPE))
	rules.state.weather = RunState.WEATHER_STORM
	rules.state.next_lightning = rules.state.time_of_day + 1
	rules.submit(PassTime.new(1))
	var strikes := rules.state.facts.entries().filter(func(fact: Fact) -> bool: return fact.type == FactTypes.LIGHTNING_STRUCK)
	assert_eq(strikes.size(), 1)
	assert_eq(StringName(strikes[0].args["stop"]), ContentFixture.STOP)
	assert_eq(rules.state.facts.count(FactTypes.FIND_SEEN), 0)


# REGRESSÃO — review of #49: an ignored visitor whose plan was to wait knocked
# again in the middle of the siege, though the crowd is the only way to the door
# while it lasts.
func test_one_ignored_in_the_siege_does_not_knock_again_in_it() -> void:
	var rules := _besieged()
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	rules.submit(CallFromCrowd.new(SECOND))
	rules.submit(LeavePost.new())
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	assert_true(rules.submit(IgnoreVisitor.new(SECOND)))
	# Whatever the ignored generator drew, the plan is to wait and knock again.
	rules.state.ignored = SECOND
	rules.state.ignored_plan = RunState.IGNORED_WAIT
	rules.state.ignored_due = rules.state.time_of_day + 5
	rules.submit(PassTime.new(10))
	assert_eq(rules.state.ignored, &"", "the plan came due")
	assert_eq(rules.visitor_at_door(), &"")
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_KNOCKED, {"visitor": SECOND}), 1, "only when called")


# REGRESSÃO — review of #49: with the siege at the region's entry, going back to
# the refuge left nobody behind and coming in again brought the siege back.
# Whoever waited is abandoned, and the siege, once, stays over.
func test_the_refuge_ends_a_siege_at_the_entry_for_good() -> void:
	var db := _db([_visitor(KNOCKER), _visitor(SECOND)])
	var map := db.region(ContentFixture.REGION).map
	map.entry.stop = map.nodes[1].stop
	map.nodes[1].stop = null
	var rules := ContentFixture.start_at_the_door(db, SEED)
	rules.submit(IgnoreVisitor.new(KNOCKER))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	assert_true(rules.siege_active())
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_ABANDONED), 2)
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_false(rules.siege_active())
	assert_eq(rules.state.facts.count(FactTypes.SIEGE_BEGAN), 1)
