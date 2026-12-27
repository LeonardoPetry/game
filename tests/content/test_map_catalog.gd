# The catalog checks for the maps of card #54 (docs/arquitetura.md, section 5):
# a map whose drawing or graph is broken fails here, in the gate, instead of
# leaving a point the carriage can never reach or a road that goes nowhere.
# The stops at each point are checked in test_stop_catalog.gd.
# Left out on purpose: the length of a road (#57), checked in test_oil_catalog.gd.
extends GutTest

const REGION := ContentFixture.REGION
const GATE := ContentFixture.GATE
const NEAR := ContentFixture.NEAR
const FAR := ContentFixture.FAR
const SIDE := ContentFixture.SIDE
const FEIRA := &"region.feira"


# One map for each expedition (card #167), all in by the same gate, which holds no stop.
func test_the_real_catalog_has_a_map_of_the_feira_for_each_expedition() -> void:
	var db := ContentDB.load_dir()
	var feira := db.region(FEIRA)
	assert_not_null(feira)
	assert_not_null(feira.map.entry)
	assert_eq(feira.every_map().size(), db.balance().expeditions)
	for map: MapDef in feira.every_map():
		assert_true(map.forward_only)
		assert_eq(map.entry, feira.map.entry)
	assert_eq(feira.every_map().map(func(map: MapDef) -> bool: return map.last_chance), [false, false, true])
	assert_eq(feira.map_for(9), feira.map_for(3), "the last one serves the rest")
	assert_gt(db.rumors_of(FEIRA).size(), 0)


# The siege of a map with no place of its own for it (card #49) is drawn with the world:
# always at a stop of the region, and not the same one in every run. The maps of the Feira
# place theirs (card #176), and the draw stays for the order of the others.
func test_the_feira_draws_one_of_its_stops_for_the_siege() -> void:
	var db := ContentDB.load_dir()
	assert_true(db.region(FEIRA).mechanic is SiegeDef)
	var stops := {}
	for node: MapNodeDef in db.region(FEIRA).every_node():
		if node.stop != null:
			stops[node.stop.id] = true
	var drawn := {}
	for run_seed: int in range(1, 41):
		var rules := ContentFixture.start_at_the_door(db, run_seed)
		rules.submit(EnterRegion.new(FEIRA))
		var stop := rules.state.regions[FEIRA].siege_stop
		assert_true(stops.has(stop), "seed %d drew %s" % [run_seed, stop])
		drawn[stop] = true
	assert_gt(drawn.size(), 1, "every run besieged at the same stop")


func test_a_valid_region_has_no_errors() -> void:
	assert_eq(ContentFixture.db(ContentFixture.region()).errors, PackedStringArray())


func test_a_region_without_a_map_is_an_error() -> void:
	var defs := ContentFixture.region()
	_find(defs, REGION).set(&"map", null)
	_assert_error(defs, "%s: it has no map" % REGION)


func test_a_map_without_an_entry_is_an_error() -> void:
	var defs := ContentFixture.region()
	_find(defs, &"map.test").set(&"entry", null)
	_assert_error(defs, "map.test: it has no entry")


func test_an_entry_that_is_not_a_point_of_the_map_is_an_error() -> void:
	var defs := ContentFixture.region()
	var elsewhere := ContentFixture.map_node(&"map_node.test.elsewhere")
	defs.append(elsewhere)
	_find(defs, &"map.test").set(&"entry", elsewhere)
	_assert_error(defs, "map.test: the entry is not one of its points")


func test_a_road_to_a_point_outside_its_map_is_an_error() -> void:
	var defs := ContentFixture.region()
	var elsewhere := ContentFixture.map_node(&"map_node.test.elsewhere")
	var road := ContentFixture.road(&"road.test.out", _find(defs, GATE), elsewhere)
	defs.append_array([elsewhere, road])
	(_find(defs, &"map.test") as MapDef).roads.append(road)
	_assert_error(defs, "map.test: road.test.out leads to a point outside the map")


func test_a_road_from_a_point_to_itself_is_an_error() -> void:
	var defs := ContentFixture.region()
	var road := ContentFixture.road(&"road.test.loop", _find(defs, GATE), _find(defs, GATE))
	defs.append(road)
	(_find(defs, &"map.test") as MapDef).roads.append(road)
	_assert_error(defs, "road.test.loop: it starts and ends at the same point")


func test_a_road_without_both_ends_is_an_error() -> void:
	var defs := ContentFixture.region()
	_find(defs, ContentFixture.GATE_SIDE).set(&"to", null)
	_assert_error(defs, "%s: it needs a point at each end" % ContentFixture.GATE_SIDE)


func test_two_roads_between_the_same_points_are_an_error() -> void:
	var defs := ContentFixture.region()
	var again := ContentFixture.road(&"road.test.again", _find(defs, NEAR), _find(defs, GATE))
	defs.append(again)
	(_find(defs, &"map.test") as MapDef).roads.append(again)
	_assert_error(defs, "map.test: two roads join %s and %s" % [GATE, NEAR])


func test_a_point_no_road_reaches_from_the_entry_is_an_error() -> void:
	var defs := ContentFixture.region()
	var island := ContentFixture.map_node(&"map_node.test.island")
	defs.append(island)
	(_find(defs, &"map.test") as MapDef).nodes.append(island)
	_assert_error(defs, "map.test: no road reaches map_node.test.island from the entry")


func test_a_point_drawn_outside_the_sheet_is_an_error() -> void:
	var defs := ContentFixture.region()
	_find(defs, FAR).set(&"position", Vector2i(640, 60))
	_assert_error(defs, "%s: drawn at (640, 60), outside the 640×400 sheet" % FAR)


# The sheet runs from (0, 0) to (639, 399): the far edge is outside
# (checklist of #54, section 7).
func test_the_corners_of_the_sheet_are_inside_and_one_past_them_is_not() -> void:
	for inside: Vector2i in [Vector2i(0, 0), Vector2i(639, 399)]:
		var defs := ContentFixture.region()
		_find(defs, FAR).set(&"position", inside)
		assert_eq(ContentFixture.db(defs).errors, PackedStringArray(), "%s was refused" % inside)
	for outside: Vector2i in [Vector2i(0, 400), Vector2i(-1, 5)]:
		var defs := ContentFixture.region()
		_find(defs, FAR).set(&"position", outside)
		_assert_error(defs, "%s: drawn at %s" % [FAR, outside])


# The rest of what the sheet draws (card #137): a slip or a bend off the paper,
# a drawing it does not have, and one drawing for two places.
func test_what_the_sheet_cannot_draw_is_an_error() -> void:
	var defs := ContentFixture.region()
	_find(defs, FAR).set(&"note_position", Vector2i(640, 20))
	_assert_error(defs, "%s: its slip is at (640, 20), outside the 640×400 sheet" % FAR)
	defs = ContentFixture.region()
	_find(defs, ContentFixture.GATE_SIDE).set(&"bend", Vector2i(20, -1))
	_assert_error(defs, "%s: it bends at (20, -1), outside the 640×400 sheet" % ContentFixture.GATE_SIDE)
	for drawing: int in [-2, 5]:
		defs = ContentFixture.region()
		_find(defs, FAR).set(&"drawing", drawing)
		_assert_error(defs, "%s: the sheet has no drawing %d" % [FAR, drawing])
	defs = ContentFixture.region()
	for id: StringName in [FAR, SIDE]:
		_find(defs, id).set(&"drawing", 4)
	_assert_error(defs, "map.test: two of its points are drawing 4")


func test_a_point_on_two_maps_is_an_error() -> void:
	var defs := ContentFixture.region()
	var other := MapDef.new()
	other.id = &"map.other"
	other.entry = _find(defs, SIDE)
	other.nodes = [_find(defs, SIDE)]
	defs.append(other)
	_assert_error(defs, "%s: it is on the maps of more than one region" % SIDE)


# REGRESSÃO — review of #54, block 1: two regions on one map shared their fog
# and drew the same rumors twice.
func test_a_map_two_regions_use_is_an_error() -> void:
	var defs := ContentFixture.region()
	var twin := RegionDef.new()
	twin.id = &"region.twin"
	twin.name_key = "region.test.name"
	twin.map = _find(defs, &"map.test")
	defs.append(twin)
	_assert_error(defs, "map.test: more than one region uses it")


func test_a_map_no_region_uses_is_an_error() -> void:
	var defs := ContentFixture.region()
	defs.erase(_find(defs, REGION))
	_assert_error(defs, "map.test: no region uses it")


# REGRESSÃO — review of #54, block 2: a point or a road no map lists passed the
# catalog and never showed in the game.
func test_a_point_on_no_map_is_an_error() -> void:
	var defs := ContentFixture.region()
	defs.append(ContentFixture.map_node(&"map_node.test.forgotten"))
	_assert_error(defs, "map_node.test.forgotten: it is on no map")


func test_a_road_on_no_map_is_an_error() -> void:
	var defs := ContentFixture.region()
	defs.append(ContentFixture.road(&"road.test.forgotten", _find(defs, GATE), _find(defs, FAR)))
	_assert_error(defs, "road.test.forgotten: it is on no map")


func test_a_rumor_about_a_point_on_no_map_is_an_error() -> void:
	var defs := ContentFixture.region()
	var nowhere := ContentFixture.map_node(&"map_node.test.nowhere")
	defs.append_array([nowhere, ContentFixture.rumor(&"rumor.test.nowhere", nowhere)])
	_assert_error(defs, "rumor.test.nowhere: its point is on no map")


func test_a_rumor_without_a_point_is_an_error() -> void:
	var defs := ContentFixture.region()
	_find(defs, ContentFixture.RUMOR_FAR).set(&"node", null)
	_assert_error(defs, "%s: it is about no point" % ContentFixture.RUMOR_FAR)


func test_a_map_listing_a_point_outside_the_catalog_is_an_error() -> void:
	var defs := ContentFixture.region()
	defs.erase(_find(defs, FAR))
	_assert_error(defs, "map.test: '%s' is not in the catalog" % FAR)


func test_region_point_and_rumor_texts_need_their_translation() -> void:
	var db := ContentDB.from_defs(ContentFixture.region() + ContentFixture.door(), Translation.new())
	for key: String in ["region.test.name", "%s.name" % GATE, "%s.note" % ContentFixture.RUMOR_FAR]:
		_assert_has_error(db, "translation key '%s' is missing" % key)


func _find(defs: Array[Resource], id: StringName) -> Resource:
	return ContentFixture.find(defs, id)


func _assert_error(defs: Array[Resource], expected: String) -> void:
	_assert_has_error(ContentFixture.db(defs), expected)


func _assert_has_error(db: ContentDB, expected: String) -> void:
	for error: String in db.errors:
		if error.contains(expected):
			pass_test(error)
			return
	fail_test("no error mentions %s; errors: %s" % [expected, db.errors])


# A map that goes only forward and traps the carriage is refused when it loads (card #167).
func test_a_forward_map_with_no_way_back_is_refused() -> void:
	var cases := {
		"no road leaves %s" % FAR: [[GATE, NEAR], [GATE, SIDE], [NEAR, FAR], [SIDE, GATE]],
		"no road goes to %s" % SIDE: [[GATE, NEAR], [NEAR, FAR], [FAR, GATE], [SIDE, GATE]],
		"a way comes back to %s without the entry" % NEAR: [[GATE, NEAR], [GATE, SIDE], [NEAR, FAR], [FAR, NEAR], [FAR, GATE], [SIDE, GATE]],
		"%s forks in more than two" % GATE: [[GATE, NEAR], [GATE, FAR], [GATE, SIDE], [NEAR, GATE], [FAR, GATE], [SIDE, GATE]],
	}
	for error: String in cases:
		_assert_error(_forward(cases[error]), "map.test: " + error)
	var right := ContentFixture.db(_forward([[GATE, NEAR], [GATE, SIDE], [NEAR, FAR], [SIDE, FAR], [FAR, GATE]]))
	assert_eq(right.errors, PackedStringArray(), "a road each way between two points is two roads")


# Card #168: the choice is made by the windows, so each road of it needs something to show
# and no stop may stand in the way.
func test_a_choice_is_made_away_from_the_stops_with_a_sign_each_side() -> void:
	var ways := [[GATE, NEAR], [GATE, SIDE], [NEAR, FAR], [SIDE, FAR], [FAR, GATE]]
	var defs := _forward(ways)
	_map_in(defs).roads[1].sign_model = null
	_assert_error(defs, "map.test: no window can show road.test.way_1")
	defs = _forward(ways)
	_map_in(defs).roads[0].sign_model.lights.clear()
	_assert_error(defs, "map.test: no window can show road.test.way_0")
	defs = _forward(ways)
	_map_in(defs).roads[0].sign_model.pieces[0].model = null
	_assert_error(defs, "road.test.way_0: piece 0 of its model is empty")
	defs = _forward(ways)
	_map_in(defs).entry.stop = (ContentFixture.region_with_stop().filter(func(def: Resource) -> bool: return def is StopDef)[0] as StopDef)
	_assert_error(defs, "map.test: %s forks at a stop" % GATE)


func test_a_forward_map_needs_its_siege_at_one_of_its_stops() -> void:
	var ways := [[GATE, NEAR], [GATE, SIDE], [NEAR, FAR], [SIDE, FAR], [FAR, GATE]]
	var defs := _forward(ways)
	_map_in(defs).besieged = _map_in(defs).entry
	_assert_error(defs, "map.test: its siege needs one of its stops")
	defs = _forward(ways)
	_map_in(defs).forward_only = false
	_map_in(defs).last_chance = true
	_assert_error(defs, "map.test: only a map that goes forward places its siege or keeps the pieces")


# The region of the fixture, its map forward only and with these roads in place of its own.
func _forward(ways: Array) -> Array[Resource]:
	var defs := ContentFixture.region()
	var map := _map_in(defs)
	map.forward_only = true
	for road: RoadDef in map.roads:
		defs.erase(road)
	map.roads.clear()
	for way: Array in ways:
		var road := RoadDef.new()
		road.id = StringName("road.test.way_%d" % map.roads.size())
		road.from = map.nodes.filter(func(node: MapNodeDef) -> bool: return node.id == way[0])[0]
		road.to = map.nodes.filter(func(node: MapNodeDef) -> bool: return node.id == way[1])[0]
		road.bend = Vector2i(200, 200)
		road.sign_model = StopModelDef.new()
		var piece := StopPieceDef.new()
		piece.model = preload("res://assets/graphics/refuge/stump.glb")
		road.sign_model.pieces.append(piece)
		road.sign_model.lights.append(StopLightDef.new())
		map.roads.append(road)
		defs.append(road)
	return defs


func _map_in(defs: Array[Resource]) -> MapDef:
	return defs.filter(func(def: Resource) -> bool: return def is MapDef)[0]


func test_the_feira_marks_only_the_branches_described_on_the_map() -> void:
	var kinds := {
		&"road.feira.to_wreck": &"finds",
		&"road.feira.to_people": &"people",
		&"road.feira.turnoff_back": &"early_return",
		&"road.feira.turnoff_fork": &"dark",
		&"road.feira.fork_wheel": &"calm",
		&"road.feira.fork_camp": &"siege",
	}
	var db := ContentDB.load_dir()
	for map: MapDef in db.region(FEIRA).every_map():
		for road: RoadDef in map.roads:
			assert_eq(road.kind, kinds.get(road.id, &""), road.id)


func test_an_unknown_road_kind_is_an_error() -> void:
	var defs := ContentFixture.region()
	_find(defs, ContentFixture.GATE_SIDE).set(&"kind", &"lost")
	_assert_error(defs, "%s: unknown road kind 'lost'" % ContentFixture.GATE_SIDE)
