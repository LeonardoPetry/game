# The catalog checks for the oil of card #57 (docs/arquitetura.md, section 5):
# a road of no length, a lantern that holds nothing or a door action that burns
# oil fails here, in the gate, instead of in a run. And the real catalog keeps
# what Leonardo decided on 17/12: the lantern search burns, the periscope and
# the lantern need the light. The lightning, no longer a search (card #90),
# needs none (tests/core/test_oil_rules.gd).
extends GutTest

const LANTERN := ContentFixture.LANTERN
const PERISCOPE := ContentFixture.PERISCOPE


func test_the_real_searches_burn_and_need_the_light_as_decided() -> void:
	var db := ContentDB.load_dir()
	assert_gt(db.investigation(LANTERN).oil_cost, 0, "the lantern search burns nothing")
	assert_eq(db.investigation(PERISCOPE).oil_cost, 0)
	assert_true(db.investigation(LANTERN).needs_light)
	assert_true(db.investigation(PERISCOPE).needs_light)


func test_a_road_of_no_length_to_a_stop_is_an_error() -> void:
	var defs := ContentFixture.region()
	(ContentFixture.find(defs, ContentFixture.NEAR) as MapNodeDef).stop = StopDef.new()
	(ContentFixture.find(defs, ContentFixture.GATE_NEAR) as RoadDef).length = 0
	_assert_error(defs, "%s: only the stretch to a crossroads has no length" % ContentFixture.GATE_NEAR)
	(ContentFixture.find(defs, ContentFixture.GATE_NEAR) as RoadDef).length = -1
	_assert_error(defs, "%s: length below zero" % ContentFixture.GATE_NEAR)


func test_a_lantern_that_holds_no_oil_is_an_error() -> void:
	var door := ContentFixture.door()
	(ContentFixture.find(door, &"balance.door") as BalanceDef).lantern_oil = 0
	_assert_error(door, "balance.door: the lantern holds no oil")


func test_a_flame_dying_before_it_burns_low_is_an_error() -> void:
	var door := ContentFixture.door()
	var balance := ContentFixture.find(door, &"balance.door") as BalanceDef
	balance.flame_low_from = 0.9
	balance.flame_dying_from = 0.5
	_assert_error(door, "balance.door: the flame must start full, then burn low, then die")


func test_a_flame_that_never_burns_full_is_an_error() -> void:
	var door := ContentFixture.door()
	(ContentFixture.find(door, &"balance.door") as BalanceDef).flame_low_from = 0.0
	_assert_error(door, "balance.door: the flame must start full, then burn low, then die")


func test_a_flame_that_never_burns_low_is_an_error() -> void:
	var door := ContentFixture.door()
	var balance := ContentFixture.find(door, &"balance.door") as BalanceDef
	balance.flame_dying_from = balance.flame_low_from
	_assert_error(door, "balance.door: the flame must start full, then burn low, then die")


func test_an_action_that_searches_no_stop_burns_no_oil() -> void:
	var door := ContentFixture.door()
	(ContentFixture.find(door, ContentFixture.ASK) as InvestigationDef).oil_cost = 1
	_assert_error(door, "%s: only a search of a stop burns or needs oil" % ContentFixture.ASK)


func test_an_action_that_searches_no_stop_needs_no_light() -> void:
	var door := ContentFixture.door()
	(ContentFixture.find(door, ContentFixture.ASK) as InvestigationDef).needs_light = true
	_assert_error(door, "%s: only a search of a stop burns or needs oil" % ContentFixture.ASK)


# Card #92: the lit lantern burns by the time and the dark weighs on the Feira's
# expedition, as decided in #85.
func test_the_real_lantern_burns_by_the_time_and_the_feira_s_dark_weighs() -> void:
	var db := ContentDB.load_dir()
	var feira := db.region(&"region.feira")
	assert_gt(db.balance().seconds_per_oil, 0.0)
	assert_gt(db.balance().strain_per_length, 0.0)
	assert_gt(db.balance().strain_per_minute, 0.0)
	assert_gt(feira.dark_strain_factor, 1.0)
	assert_gt(feira.dark_knock_factor, 1.0)


# The numbers of the Feira (docs/brainstorm.md, "Pressão"): the five roads fit
# with some light to spend, and never with the lantern lit the whole way.
func test_the_real_oil_takes_the_carriage_round_but_not_always_lit() -> void:
	var db := ContentDB.load_dir()
	var balance := db.balance()
	for map: MapDef in db.region(&"region.feira").every_map():
		var roads := _longest_way(map, map.entry) * balance.oil_per_length
		var minutes_lit := (balance.lantern_oil - roads) * balance.seconds_per_oil / 60.0
		assert_between(minutes_lit, 8.0, 14.0, "%s: minutes of light left by its longest way" % map.id)


# The length of the longest way from here back to the entry (each map goes only forward).
func _longest_way(map: MapDef, at: MapNodeDef) -> int:
	var longest := 0
	for road: RoadDef in map.roads:
		if road.from == at:
			longest = maxi(longest, road.length + (0 if road.to == map.entry else _longest_way(map, road.to)))
	return longest


func test_a_time_that_gives_oil_back_is_an_error() -> void:
	for field: StringName in [&"seconds_per_oil", &"strain_per_length", &"strain_per_minute"]:
		var door := ContentFixture.door()
		ContentFixture.find(door, &"balance.door").set(field, -1.0)
		_assert_error(door, "balance.door: the time gives oil back or the expedition strains below zero")


func test_a_dark_that_weighs_below_zero_is_an_error() -> void:
	for field: StringName in [&"dark_strain_factor", &"dark_knock_factor"]:
		var defs := ContentFixture.region()
		ContentFixture.find(defs, ContentFixture.REGION).set(field, -1.0)
		_assert_error(defs, "%s: its dark weighs below zero" % ContentFixture.REGION)


func _assert_error(defs: Array[Resource], expected: String) -> void:
	var db := ContentFixture.db(defs)
	for error: String in db.errors:
		if error.contains(expected):
			pass_test("found: %s" % error)
			return
	fail_test("expected an error containing '%s', got %s" % [expected, db.errors])
