# The rules of one run (docs/arquitetura.md, sections 2 to 4): the screen sends
# commands, the core checks them, records the facts and fires the consequence
# rules at their checkpoints.
extends GutTest

const SEED := 20261214
const KNOCKER := &"visitor.knocker"
const OTHER := &"visitor.other"
const RULE := &"rule.opened_once"


func test_a_new_run_keeps_its_seed_and_starts_on_day_one() -> void:
	var rules := RunRules.start(_content(), SEED)
	assert_eq(rules.state.run_seed, SEED)
	assert_eq(rules.state.day, 1)
	assert_eq(rules.state.facts.size(), 0)


func test_every_visitor_starts_outside_with_a_drawn_nature() -> void:
	var rules := RunRules.start(_content(), SEED)
	assert_eq(rules.state.visitors.keys().size(), 2)
	for id: StringName in [KNOCKER, OTHER]:
		var visitor: VisitorInstance = rules.state.visitors[id]
		assert_eq(visitor.place, VisitorInstance.OUTSIDE)
		assert_has([VisitorInstance.HUMAN, VisitorInstance.IMPOSTOR], visitor.nature)


func test_the_same_seed_draws_the_same_natures() -> void:
	var first := RunRules.start(_content(), SEED)
	var second := RunRules.start(_content(), SEED)
	for id: StringName in [KNOCKER, OTHER]:
		assert_eq(first.state.visitors[id].nature, second.state.visitors[id].nature)


func test_nature_follows_the_impostor_chance() -> void:
	var content := ContentFixture.db([
		ContentFixture.visitor(KNOCKER, 0.0), ContentFixture.visitor(OTHER, 1.0)
	])
	for run_seed: int in range(20):
		var rules := RunRules.start(content, run_seed)
		assert_eq(rules.state.visitors[KNOCKER].nature, VisitorInstance.HUMAN)
		assert_eq(rules.state.visitors[OTHER].nature, VisitorInstance.IMPOSTOR)


func test_both_natures_come_up_across_runs() -> void:
	var natures := {}
	for run_seed: int in range(40):
		natures[RunRules.start(_content(), run_seed).state.visitors[KNOCKER].nature] = true
	assert_eq(natures.size(), 2, "a 50% visitor was always the same nature in 40 runs")


func test_the_door_shows_outside_visitors_in_id_order() -> void:
	var rules := RunRules.start(_content(), SEED)
	assert_eq(rules.visitor_at_door(), KNOCKER)
	rules.submit(OpenDoor.new(KNOCKER))
	assert_eq(rules.visitor_at_door(), OTHER)
	rules.submit(OpenDoor.new(OTHER))
	assert_eq(rules.visitor_at_door(), &"")


func test_opening_the_door_lets_the_visitor_in_and_records_it() -> void:
	var rules := RunRules.start(_content(), SEED)
	assert_true(rules.submit(OpenDoor.new(KNOCKER)))
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.INSIDE)
	assert_eq(rules.state.facts.count(FactTypes.DOOR_OPENED, {"visitor": KNOCKER}), 1)
	assert_eq(rules.state.facts.entries()[0].day, 1)


func test_holding_the_door_keeps_the_visitor_out_and_records_it() -> void:
	var rules := RunRules.start(_content(), SEED)
	assert_true(rules.submit(HoldDoor.new(KNOCKER)))
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.OUTSIDE)
	assert_eq(rules.state.facts.count(FactTypes.DOOR_HELD, {"visitor": KNOCKER}), 1)


func test_ignoring_keeps_the_visitor_out_and_records_it() -> void:
	var rules := RunRules.start(_content(), SEED)
	assert_true(rules.submit(IgnoreVisitor.new(KNOCKER)))
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.OUTSIDE)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_IGNORED, {"visitor": KNOCKER}), 1)


# Whoever was left out comes back (docs/esboco.md), so they can be answered
# again; whoever is inside cannot knock.
func test_a_visitor_already_inside_cannot_be_answered_again() -> void:
	var rules := RunRules.start(_content(), SEED)
	rules.submit(OpenDoor.new(KNOCKER))
	assert_false(rules.submit(OpenDoor.new(KNOCKER)))
	assert_false(rules.submit(HoldDoor.new(KNOCKER)))
	assert_false(rules.submit(IgnoreVisitor.new(KNOCKER)))
	assert_eq(rules.state.facts.size(), 1)


func test_a_visitor_left_out_can_knock_again() -> void:
	var rules := RunRules.start(_content(), SEED)
	rules.submit(IgnoreVisitor.new(KNOCKER))
	assert_true(rules.submit(OpenDoor.new(KNOCKER)))


func test_an_unknown_visitor_is_rejected_without_a_fact() -> void:
	var rules := RunRules.start(_content(), SEED)
	assert_false(rules.submit(OpenDoor.new(&"visitor.nobody")))
	assert_eq(rules.state.facts.size(), 0)


func test_returning_to_the_refuge_fires_a_rule_whose_condition_holds() -> void:
	var rules := RunRules.start(_content(), SEED)
	rules.submit(OpenDoor.new(KNOCKER))
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_eq(rules.state.facts.count(FactTypes.REFUGE_RETURNED), 1)
	assert_eq(rules.state.facts.count(FactTypes.RULE_FIRED, {"rule": RULE}), 1)


func test_a_rule_whose_condition_fails_does_not_fire() -> void:
	var rules := RunRules.start(_content(), SEED)
	rules.submit(HoldDoor.new(KNOCKER))
	rules.submit(ReturnToRefuge.new())
	assert_eq(rules.state.facts.count(FactTypes.RULE_FIRED), 0)


func test_a_rule_is_only_checked_at_its_checkpoint() -> void:
	var opened := ContentFixture.fact_count(FactTypes.DOOR_OPENED)
	var content := ContentFixture.db([
		ContentFixture.visitor(KNOCKER),
		ContentFixture.rule(&"rule.on_day_start", Checkpoints.DAY_START, opened),
	])
	var rules := RunRules.start(content, SEED)
	rules.submit(OpenDoor.new(KNOCKER))
	rules.submit(ReturnToRefuge.new())
	assert_eq(rules.state.facts.count(FactTypes.RULE_FIRED), 0)


# The rule in _content() guards itself with Not(rule_fired), which is how
# content says "only once"; the core does not decide that for every rule.
func test_a_rule_can_fire_only_once_through_its_own_condition() -> void:
	var rules := RunRules.start(_content(), SEED)
	rules.submit(OpenDoor.new(KNOCKER))
	rules.submit(ReturnToRefuge.new())
	rules.submit(ReturnToRefuge.new())
	assert_eq(rules.state.facts.count(FactTypes.RULE_FIRED, {"rule": RULE}), 1)


func test_the_screen_hears_each_fact_and_each_change() -> void:
	var rules := RunRules.start(_content(), SEED)
	watch_signals(rules)
	rules.submit(OpenDoor.new(KNOCKER))
	rules.submit(ReturnToRefuge.new())
	# door_opened, refuge_returned and rule_fired.
	assert_signal_emit_count(rules, "fact_recorded", 3)
	assert_signal_emit_count(rules, "state_changed", 2)


func test_a_rejected_command_changes_nothing_the_screen_hears() -> void:
	var rules := RunRules.start(_content(), SEED)
	watch_signals(rules)
	rules.submit(OpenDoor.new(&"visitor.nobody"))
	assert_signal_not_emitted(rules, "fact_recorded")
	assert_signal_not_emitted(rules, "state_changed")


func _content() -> ContentDB:
	var once := NotDef.new()
	once.condition = ContentFixture.fact_count(FactTypes.RULE_FIRED, FactCountDef.Comparison.AT_LEAST, 1, {"rule": RULE})
	var condition := AllOfDef.new()
	condition.conditions = [ContentFixture.fact_count(FactTypes.DOOR_OPENED), once]
	return ContentFixture.db([
		ContentFixture.visitor(OTHER),
		ContentFixture.visitor(KNOCKER),
		ContentFixture.rule(RULE, Checkpoints.REFUGE_RETURN, condition),
	])
