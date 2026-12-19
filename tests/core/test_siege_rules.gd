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


func test_a_region_with_a_siege_draws_its_stop() -> void:
	var rules := _rules([_visitor(KNOCKER)])
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	assert_eq(rules.state.regions[ContentFixture.REGION].siege_stop, STOP)


func test_a_region_without_a_siege_draws_none() -> void:
	var rules := RunRules.start(ContentFixture.db(ContentFixture.region_with_stop()), SEED)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	assert_eq(rules.state.regions[ContentFixture.REGION].siege_stop, &"")


# The siege is drawn after everything else of the world, so the seeds of the
# runs before it draw the same finds and rumors.
func test_the_siege_draws_nothing_else_differently() -> void:
	var plain := RunRules.start(ContentFixture.db(ContentFixture.region_with_stop()), SEED)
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


func _rules(visitors: Array[VisitorDef]) -> RunRules:
	return RunRules.start(_db(visitors), SEED)


# The region with its stop, besieged.
func _db(visitors: Array[VisitorDef]) -> ContentDB:
	var defs := ContentFixture.region_with_stop()
	(ContentFixture.find(defs, ContentFixture.REGION) as RegionDef).mechanic = SiegeDef.new()
	defs.append_array(visitors)
	return ContentFixture.db(defs)


func _visitor(id: StringName) -> VisitorDef:
	return ContentFixture.visitor(id, 0.0)
