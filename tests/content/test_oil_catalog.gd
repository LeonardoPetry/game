# The catalog checks for the oil of card #57 (docs/arquitetura.md, section 5):
# a road of no length, a lantern that holds nothing or a door action that burns
# oil fails here, in the gate, instead of in a run. And the real catalog keeps
# what Leonardo decided on 17/12: the lantern search burns, the periscope and
# the lantern need the light, the lightning needs none.
extends GutTest

const LANTERN := ContentFixture.LANTERN
const PERISCOPE := ContentFixture.PERISCOPE
const LIGHTNING := &"investigation.lightning"


func test_the_real_searches_burn_and_need_the_light_as_decided() -> void:
	var db := ContentDB.load_dir()
	assert_gt(db.investigation(LANTERN).oil_cost, 0, "the lantern search burns nothing")
	assert_eq(db.investigation(PERISCOPE).oil_cost, 0)
	assert_eq(db.investigation(LIGHTNING).oil_cost, 0)
	assert_true(db.investigation(LANTERN).needs_light)
	assert_true(db.investigation(PERISCOPE).needs_light)
	assert_false(db.investigation(LIGHTNING).needs_light, "the lightning needs the lantern")


func test_a_road_of_no_length_is_an_error() -> void:
	var defs := ContentFixture.region()
	(ContentFixture.find(defs, ContentFixture.GATE_SIDE) as RoadDef).length = 0
	_assert_error(defs, "%s: length below one" % ContentFixture.GATE_SIDE)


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


func _assert_error(defs: Array[Resource], expected: String) -> void:
	var db := ContentFixture.db(defs)
	for error: String in db.errors:
		if error.contains(expected):
			pass_test("found: %s" % error)
			return
	fail_test("expected an error containing '%s', got %s" % [expected, db.errors])
