# The map of a region in the core (card #54; docs/brainstorm.md, "Exploração
# das regiões"): entering a region, taking roads, the fog over what was not
# seen, rumors as notes, and the world drawn once per run when the carriage
# first enters.
# What each point holds is tested in test_stop_rules.gd.
# Left out on purpose: the oil of each road (#57), tested in test_oil_rules.gd; the map
# screen (tests/game/test_map_scene.gd).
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
const OTHER_REGION := &"region.other"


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
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)
	rules.submit(EnterRegion.new(REGION))
	assert_eq(rules.state.facts.count(FactTypes.RULE_FIRED, {"rule": ENTERED_RULE}), 1)


func test_before_entering_only_the_entry_shows() -> void:
	assert_eq(_start().revealed_nodes(REGION), [GATE])


func test_entering_reveals_the_points_a_road_away_and_leaves_the_rest_in_fog() -> void:
	assert_eq(_entered().revealed_nodes(REGION), [GATE, NEAR, SIDE])


# What the map draws in ink (card #137): seen from afar is not reached.
func test_a_point_is_reached_only_when_the_carriage_gets_there() -> void:
	assert_eq(_start().reached_nodes(REGION), [])
	var rules := _entered()
	assert_eq(rules.reached_nodes(REGION), [GATE])
	assert_true(rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR)))
	assert_eq(rules.reached_nodes(REGION), [GATE, NEAR])
	assert_eq(rules.reached_nodes(&"region.nowhere"), [])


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
		var first := ContentFixture.start_at_the_door(content, run_seed)
		var second := ContentFixture.start_at_the_door(content, run_seed)
		first.submit(EnterRegion.new(REGION))
		second.submit(EnterRegion.new(REGION))
		assert_eq(first.state.regions[REGION].rumor_truths, second.state.regions[REGION].rumor_truths)


func test_both_truths_come_up_across_runs() -> void:
	var content := _content_with_chance(0.5)
	var truths := {}
	for run_seed: int in range(40):
		var rules := ContentFixture.start_at_the_door(content, run_seed)
		rules.submit(EnterRegion.new(REGION))
		truths[rules.state.regions[REGION].rumor_truths[RUMOR_FAR]] = true
	assert_eq(truths.size(), 2, "a 50% rumor was always the same in 40 runs")


func test_what_was_heard_before_entering_does_not_change_the_world() -> void:
	var content := _content_with_chance(0.5)
	for run_seed: int in range(10):
		var heard_first := ContentFixture.start_at_the_door(content, run_seed)
		heard_first.submit(HearRumor.new(RUMOR_SIDE))
		heard_first.submit(EnterRegion.new(REGION))
		var entered_first := ContentFixture.start_at_the_door(content, run_seed)
		entered_first.submit(EnterRegion.new(REGION))
		assert_eq(heard_first.state.regions[REGION].rumor_truths, entered_first.state.regions[REGION].rumor_truths)


# Each region draws from its own generator, derived from the run seed and the
# region's id, so no generator of the run moves and no region's world depends
# on the others (review of #54).
func test_drawing_a_world_moves_no_generator_of_the_run() -> void:
	var rules := _start()
	var before := rules.state.rngs.to_dict()
	rules.submit(EnterRegion.new(REGION))
	assert_eq(rules.state.rngs.to_dict(), before)


# REGRESSÃO — review of #54, block 1: one world generator for every region made
# a region's world depend on which region the player entered first.
func test_a_regions_world_does_not_depend_on_the_regions_entered_before() -> void:
	var content := ContentFixture.db(_content_with_chance_defs(0.5) + _second_region())
	for run_seed: int in range(10):
		var other_first := ContentFixture.start_at_the_door(content, run_seed)
		other_first.submit(EnterRegion.new(REGION))
		other_first.submit(ReturnToRefuge.new())
		other_first.submit(EnterRegion.new(OTHER_REGION))
		var straight := ContentFixture.start_at_the_door(content, run_seed)
		straight.submit(EnterRegion.new(OTHER_REGION))
		assert_eq(other_first.state.regions[OTHER_REGION].rumor_truths, straight.state.regions[OTHER_REGION].rumor_truths)


# REGRESSÃO — review of #54, block 1: a rumor added to the content after a save
# drew the region's world had no truth, and the stops card would read nothing.
# The rumors are 50% here, so a load that drew every truth again would show
# (review of #54, block 2).
func test_a_rumor_added_after_the_draw_gets_its_truth_and_the_others_keep_theirs() -> void:
	var played_content := _content_with_chance(0.5)
	var defs := _content_with_chance_defs(0.5)
	defs.append(ContentFixture.rumor(&"rumor.test.later", ContentFixture.find(defs, NEAR), 1.0))
	var later_content := ContentFixture.db(defs)
	for run_seed: int in range(20):
		var played := ContentFixture.start_at_the_door(played_content, run_seed)
		played.submit(EnterRegion.new(REGION))
		var drawn: Dictionary = played.state.regions[REGION].rumor_truths.duplicate()
		# Forged as if the first draw had come out the other way, so a second
		# full draw would overwrite it.
		played.state.regions[REGION].rumor_truths[RUMOR_FAR] = not drawn[RUMOR_FAR]
		var loaded := RunRules.new(later_content, RunState.from_dict(played.state.to_dict()))
		var truths: Dictionary = loaded.state.regions[REGION].rumor_truths
		assert_eq(truths.get(&"rumor.test.later"), true)
		assert_eq(truths[RUMOR_FAR], not drawn[RUMOR_FAR], "a truth already drawn was drawn again")
		assert_eq(truths[RUMOR_SIDE], drawn[RUMOR_SIDE])


# The world follows the ids, not the order the files were found in: a PC that
# lists content/ in another order draws the same world (review of #54, block 2).
func test_the_world_follows_the_ids_not_the_order_of_the_files() -> void:
	var defs := _content_with_chance_defs(0.5)
	var reversed := defs.duplicate()
	reversed.reverse()
	var forward := ContentFixture.db(defs)
	var backward := ContentFixture.db(reversed)
	for run_seed: int in range(20):
		var a := ContentFixture.start_at_the_door(forward, run_seed)
		var b := ContentFixture.start_at_the_door(backward, run_seed)
		a.submit(EnterRegion.new(REGION))
		b.submit(EnterRegion.new(REGION))
		assert_eq(a.state.regions[REGION].rumor_truths, b.state.regions[REGION].rumor_truths)


# Two regions keep their maps apart: a rumor, a road taken or a road offered in
# one never shows in the other (review of #54, block 2).
func test_a_region_shows_only_its_own_rumors_and_roads() -> void:
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(ContentFixture.region() + _second_region()), SEED)
	rules.submit(HearRumor.new(RUMOR_FAR))
	rules.submit(EnterRegion.new(OTHER_REGION))
	assert_eq(rules.heard_rumors(OTHER_REGION), [])
	assert_false(rules.revealed_nodes(OTHER_REGION).has(FAR))
	assert_false(rules.submit(TravelRoad.new(GATE_NEAR)), "a road of the other region was taken")
	rules.submit(TravelRoad.new(&"road.other.gate_far"))
	assert_eq(rules.known_roads(REGION), [], "a road of the other region lifted this one's fog")


# REGRESSÃO — review of #54, block 1: a save on a point the content took off
# the map stranded the carriage, with no road and no way back.
func test_a_carriage_on_a_point_gone_from_the_map_can_go_back() -> void:
	var rules := _entered()
	rules.state.map_node = &"map_node.test.gone"
	assert_true(rules.can_return_to_refuge())
	assert_true(rules.submit(ReturnToRefuge.new()))


# REGRESSÃO — review of #54, block 1: the point where the carriage stands
# counted as reached only through the fact of the road it came by.
func test_where_the_carriage_stands_counts_as_reached_without_the_road_it_came_by() -> void:
	var rules := _entered()
	rules.state.map_node = NEAR
	assert_has(rules.revealed_nodes(REGION), FAR)
	assert_has(rules.known_roads(REGION), NEAR_FAR)


func test_entering_again_keeps_the_world_of_the_run() -> void:
	var rules := ContentFixture.start_at_the_door(_content_with_chance(0.5), SEED)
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
	return ContentFixture.start_at_the_door(ContentFixture.db(ContentFixture.region()), SEED)


func _entered() -> RunRules:
	var rules := _start()
	rules.submit(EnterRegion.new(REGION))
	return rules


func _content_with_chance(chance: float) -> ContentDB:
	return ContentFixture.db(_content_with_chance_defs(chance))


func _content_with_chance_defs(chance: float) -> Array[Resource]:
	var defs := ContentFixture.region()
	for def: Resource in defs:
		if def is RumorDef:
			(def as RumorDef).true_chance = chance
	return defs


# A second region, a road long, with a 50% rumor about its far point.
func _second_region() -> Array[Resource]:
	var gate := ContentFixture.map_node(&"map_node.other.gate")
	var far := ContentFixture.map_node(&"map_node.other.far")
	var road := ContentFixture.road(&"road.other.gate_far", gate, far)
	var map := MapDef.new()
	map.id = &"map.other"
	map.entry = gate
	map.nodes = [gate, far]
	map.roads = [road]
	var region := RegionDef.new()
	region.id = OTHER_REGION
	region.name_key = "region.other.name"
	region.map = map
	return [region, map, gate, far, road, ContentFixture.rumor(&"rumor.other.far", far, 0.5)]

