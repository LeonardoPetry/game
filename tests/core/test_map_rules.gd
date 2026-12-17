# The map of a region in the core (card #54; docs/brainstorm.md, "Exploração
# das regiões"): entering a region, taking roads, the fog over what was not
# seen, rumors as notes, and the world drawn once per run when the carriage
# first enters.
extends GutTest

const SEED := 20261216
const REGION := ContentFixture.REGION
const GATE := ContentFixture.GATE
const NEAR := ContentFixture.NEAR
const FAR := ContentFixture.FAR
const SIDE := ContentFixture.SIDE
const GATE_NEAR := ContentFixture.GATE_NEAR
const NEAR_FAR := ContentFixture.NEAR_FAR
const GATE_SIDE := ContentFixture.GATE_SIDE
const RUMOR_FAR := ContentFixture.RUMOR_FAR
const RUMOR_SIDE := ContentFixture.RUMOR_SIDE
const ENTERED_RULE := &"rule.entered"


func test_a_new_run_starts_at_the_refuge() -> void:
	var rules := _start()
	assert_eq(rules.current_region(), &"")
	assert_eq(rules.carriage_node(), &"")
	assert_true(rules.can_return_to_refuge())


func test_entering_stops_at_the_entry_and_records_it() -> void:
	var rules := _start()
	assert_true(rules.submit(EnterRegion.new(REGION)))
	assert_eq(rules.current_region(), REGION)
	assert_eq(rules.carriage_node(), GATE)
	assert_eq(rules.state.facts.count(FactTypes.REGION_ENTERED, {"region": REGION}), 1)


func test_entering_again_without_going_back_is_refused() -> void:
	var rules := _entered()
	assert_false(rules.submit(EnterRegion.new(REGION)))
	assert_eq(rules.state.facts.count(FactTypes.REGION_ENTERED), 1)


func test_entering_a_region_outside_the_catalog_is_refused() -> void:
	var rules := _start()
	assert_false(rules.submit(EnterRegion.new(&"region.nowhere")))
	assert_eq(rules.current_region(), &"")
	assert_eq(rules.state.facts.size(), 0)


func test_entering_checks_the_region_enter_rules() -> void:
	var defs := ContentFixture.region()
	defs.append(ContentFixture.rule(ENTERED_RULE, Checkpoints.REGION_ENTER, ContentFixture.fact_count(FactTypes.REGION_ENTERED)))
	var rules := RunRules.start(ContentFixture.db(defs), SEED)
	rules.submit(EnterRegion.new(REGION))
	assert_eq(rules.state.facts.count(FactTypes.RULE_FIRED, {"rule": ENTERED_RULE}), 1)


func test_before_entering_only_the_entry_shows() -> void:
	assert_eq(_start().revealed_nodes(REGION), [GATE])


func test_entering_reveals_the_points_a_road_away_and_leaves_the_rest_in_fog() -> void:
	assert_eq(_entered().revealed_nodes(REGION), [GATE, NEAR, SIDE])


func test_taking_a_road_moves_the_carriage_and_records_both_ends() -> void:
	var rules := _entered()
	assert_true(rules.submit(TravelRoad.new(GATE_NEAR)))
	assert_eq(rules.carriage_node(), NEAR)
	assert_eq(rules.state.facts.count(FactTypes.ROAD_TRAVELLED, {"road": GATE_NEAR, "from": GATE, "to": NEAR}), 1)


func test_roads_run_both_ways() -> void:
	var rules := _entered()
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_true(rules.submit(TravelRoad.new(GATE_NEAR)))
	assert_eq(rules.carriage_node(), GATE)
	assert_eq(rules.state.facts.count(FactTypes.ROAD_TRAVELLED, {"road": GATE_NEAR, "from": NEAR, "to": GATE}), 1)


func test_a_road_away_from_the_carriage_is_refused() -> void:
	var rules := _entered()
	assert_false(rules.submit(TravelRoad.new(NEAR_FAR)))
	assert_eq(rules.carriage_node(), GATE)
	assert_eq(rules.state.facts.count(FactTypes.ROAD_TRAVELLED), 0)


func test_a_road_outside_the_catalog_is_refused() -> void:
	assert_false(_entered().submit(TravelRoad.new(&"road.nowhere")))


func test_no_road_is_taken_from_the_refuge() -> void:
	var rules := _start()
	assert_false(rules.submit(TravelRoad.new(GATE_NEAR)))
	assert_eq(rules.carriage_node(), &"")


func test_reaching_a_point_reveals_the_points_a_road_away() -> void:
	var rules := _entered()
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_eq(rules.revealed_nodes(REGION), [FAR, GATE, NEAR, SIDE])


func test_only_roads_from_a_point_the_carriage_reached_are_drawn() -> void:
	var rules := _entered()
	assert_eq(rules.known_roads(REGION), [GATE_NEAR, GATE_SIDE])
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_eq(rules.known_roads(REGION), [GATE_NEAR, GATE_SIDE, NEAR_FAR])


func test_the_screen_is_offered_the_road_to_each_point_a_road_away() -> void:
	var rules := _entered()
	assert_eq(rules.road_to(NEAR), GATE_NEAR)
	assert_eq(rules.road_to(SIDE), GATE_SIDE)
	assert_eq(rules.road_to(FAR), &"", "far is two roads away")
	assert_eq(rules.road_to(GATE), &"", "the carriage is already there")


func test_no_road_is_offered_from_the_refuge() -> void:
	assert_eq(_start().road_to(GATE), &"")


func test_a_heard_rumor_reveals_its_point_and_becomes_a_note() -> void:
	var rules := _start()
	assert_true(rules.submit(HearRumor.new(RUMOR_FAR)))
	assert_eq(rules.heard_rumors(REGION), [RUMOR_FAR])
	assert_eq(rules.revealed_nodes(REGION), [FAR, GATE])
	assert_eq(rules.state.facts.count(FactTypes.RUMOR_HEARD, {"rumor": RUMOR_FAR}), 1)


func test_a_rumor_point_shows_without_its_roads() -> void:
	var rules := _start()
	rules.submit(HearRumor.new(RUMOR_FAR))
	assert_eq(rules.known_roads(REGION), [])


func test_hearing_a_rumor_twice_is_refused() -> void:
	var rules := _start()
	rules.submit(HearRumor.new(RUMOR_FAR))
	assert_false(rules.submit(HearRumor.new(RUMOR_FAR)))
	assert_eq(rules.state.facts.count(FactTypes.RUMOR_HEARD), 1)


func test_a_rumor_outside_the_catalog_is_refused() -> void:
	assert_false(_start().submit(HearRumor.new(&"rumor.nowhere")))


func test_notes_come_in_the_order_they_were_heard() -> void:
	var rules := _start()
	rules.submit(HearRumor.new(RUMOR_SIDE))
	rules.submit(HearRumor.new(RUMOR_FAR))
	assert_eq(rules.heard_rumors(REGION), [RUMOR_SIDE, RUMOR_FAR])


func test_a_region_outside_the_catalog_shows_nothing() -> void:
	var rules := _entered()
	assert_eq(rules.revealed_nodes(&"region.nowhere"), [])
	assert_eq(rules.known_roads(&"region.nowhere"), [])
	assert_eq(rules.heard_rumors(&"region.nowhere"), [])


func test_the_world_is_drawn_only_when_the_carriage_first_enters() -> void:
	var rules := _start()
	rules.submit(HearRumor.new(RUMOR_FAR))
	assert_false(rules.state.regions.has(REGION))
	rules.submit(EnterRegion.new(REGION))
	var world: RegionInstance = rules.state.regions[REGION]
	assert_eq(world.rumor_truths, {RUMOR_FAR: true, RUMOR_SIDE: false})


func test_the_same_seed_draws_the_same_world() -> void:
	var content := _content_with_chance(0.5)
	for run_seed: int in range(10):
		var first := RunRules.start(content, run_seed)
		var second := RunRules.start(content, run_seed)
		first.submit(EnterRegion.new(REGION))
		second.submit(EnterRegion.new(REGION))
		assert_eq(first.state.regions[REGION].rumor_truths, second.state.regions[REGION].rumor_truths)


func test_both_truths_come_up_across_runs() -> void:
	var content := _content_with_chance(0.5)
	var truths := {}
	for run_seed: int in range(40):
		var rules := RunRules.start(content, run_seed)
		rules.submit(EnterRegion.new(REGION))
		truths[rules.state.regions[REGION].rumor_truths[RUMOR_FAR]] = true
	assert_eq(truths.size(), 2, "a 50% rumor was always the same in 40 runs")


func test_what_was_heard_before_entering_does_not_change_the_world() -> void:
	var content := _content_with_chance(0.5)
	for run_seed: int in range(10):
		var heard_first := RunRules.start(content, run_seed)
		heard_first.submit(HearRumor.new(RUMOR_SIDE))
		heard_first.submit(EnterRegion.new(REGION))
		var entered_first := RunRules.start(content, run_seed)
		entered_first.submit(EnterRegion.new(REGION))
		assert_eq(heard_first.state.regions[REGION].rumor_truths, entered_first.state.regions[REGION].rumor_truths)


func test_drawing_the_world_moves_only_the_world_generator() -> void:
	var rules := _start()
	var before := rules.state.rngs.to_dict()
	rules.submit(EnterRegion.new(REGION))
	var after := rules.state.rngs.to_dict()
	for system: StringName in RunRngs.SYSTEMS:
		if system == RunRngs.WORLD:
			assert_ne(after[String(system)], before[String(system)], "the world was not drawn from its generator")
		else:
			assert_eq(after[String(system)], before[String(system)], "%s moved" % system)


func test_entering_again_keeps_the_world_of_the_run() -> void:
	var rules := RunRules.start(_content_with_chance(0.5), SEED)
	rules.submit(EnterRegion.new(REGION))
	var truths: Dictionary = rules.state.regions[REGION].rumor_truths.duplicate()
	var world_rng: int = rules.state.rngs.to_dict()[String(RunRngs.WORLD)]
	rules.submit(ReturnToRefuge.new())
	assert_true(rules.submit(EnterRegion.new(REGION)))
	assert_eq(rules.state.regions[REGION].rumor_truths, truths)
	assert_eq(rules.state.rngs.to_dict()[String(RunRngs.WORLD)], world_rng)


func test_the_carriage_goes_back_only_from_the_entry() -> void:
	var rules := _entered()
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_false(rules.can_return_to_refuge())
	assert_false(rules.submit(ReturnToRefuge.new()))
	assert_eq(rules.state.facts.count(FactTypes.REFUGE_RETURNED), 0)
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_true(rules.can_return_to_refuge())
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_eq(rules.current_region(), &"")
	assert_eq(rules.carriage_node(), &"")
	assert_eq(rules.state.facts.count(FactTypes.REFUGE_RETURNED), 1)


func test_the_map_keeps_what_was_seen_after_going_back() -> void:
	var rules := _entered()
	rules.submit(TravelRoad.new(GATE_NEAR))
	rules.submit(TravelRoad.new(GATE_NEAR))
	rules.submit(ReturnToRefuge.new())
	assert_eq(rules.revealed_nodes(REGION), [FAR, GATE, NEAR, SIDE])
	assert_eq(rules.known_roads(REGION), [GATE_NEAR, GATE_SIDE, NEAR_FAR])


func test_no_road_is_offered_once_back_at_the_refuge() -> void:
	var rules := _entered()
	rules.submit(ReturnToRefuge.new())
	assert_eq(rules.road_to(NEAR), &"")


func _start() -> RunRules:
	return RunRules.start(ContentFixture.db(ContentFixture.region()), SEED)


func _entered() -> RunRules:
	var rules := _start()
	rules.submit(EnterRegion.new(REGION))
	return rules


func _content_with_chance(chance: float) -> ContentDB:
	var defs := ContentFixture.region()
	for def: Resource in defs:
		if def is RumorDef:
			(def as RumorDef).true_chance = chance
	return ContentFixture.db(defs)
