# The rules of the door (card #43; docs/brainstorm.md, "A porta: sinais e
# investigação"): impostors show at least N of the creature's tells, humans
# show only their quirks, investigating reveals tells at a price in patience,
# and a visitor whose patience runs out leaves (human) or forces the door
# (impostor). Whoever was turned away knocks again only when a road brings them
# in a later expedition (card #94, tests/core/test_knock_rules.gd).
extends GutTest

const SEED := 20261214
const HUMAN := &"visitor.human"
const IMPOSTOR := &"visitor.impostor"
const ASK := ContentFixture.ASK
const LANTERN := ContentFixture.LANTERN
const NO_BREATH := ContentFixture.NO_BREATH
const EYE_SHINE := ContentFixture.EYE_SHINE


func test_an_impostor_shows_between_n_and_all_of_the_creature_tells() -> void:
	var content := _four_tells_content(2)
	var creature: Array[StringName] = [&"tell.a", &"tell.b", &"tell.c", &"tell.d"]
	var sizes := {}
	for run_seed: int in range(60):
		var tells := Knocks.everyone(ContentFixture.start_at_the_door(content, run_seed)).state.visitors[IMPOSTOR].tells
		assert_between(tells.size(), 2, 4, "seed %d" % run_seed)
		for tell: StringName in tells:
			assert_has(creature, tell)
		assert_eq(tells.size(), _distinct(tells).size(), "a tell drawn twice")
		sizes[tells.size()] = true
	assert_eq(sizes.size(), 3, "60 runs never drew some size between N and all")


func test_a_human_draws_no_tells() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	assert_eq(rules.state.visitors[HUMAN].tells, [] as Array[StringName])


func test_the_same_seed_draws_the_same_tells() -> void:
	var content := _four_tells_content(1)
	var first := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED)).state.visitors[IMPOSTOR].tells
	var second := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED)).state.visitors[IMPOSTOR].tells
	assert_eq(first, second)


# One generator per system (docs/arquitetura.md, section 6): drawing tells must
# not move the nature draw.
func test_drawing_tells_does_not_change_the_natures() -> void:
	var catalogs: Array[ContentDB] = [_coin_visitors(1), _coin_visitors(4), ContentFixture.db(_coins())]
	for run_seed: int in range(20):
		var drawn: Array[Array] = []
		for content: ContentDB in catalogs:
			var state := Knocks.everyone(ContentFixture.start_at_the_door(content, run_seed)).state
			# The generator's state too: a draw that comes later in the visitors
			# system must not move with the tells either.
			drawn.append([
				state.visitors[&"visitor.a"].nature,
				state.visitors[&"visitor.b"].nature,
				state.rngs.get_rng(RunRngs.VISITORS).state,
			])
		assert_eq(drawn[0], drawn[1], "seed %d" % run_seed)
		assert_eq(drawn[0], drawn[2], "seed %d" % run_seed)


# REGRESSÃO — review of #43, finding 11: only impostors took numbers from the
# tells generator, so whether an earlier visitor was drawn human changed the
# tells of the impostors after them.
func test_an_impostor_tells_do_not_depend_on_the_visitors_before_it() -> void:
	for run_seed: int in range(20):
		var drawn: Array = []
		for earlier_chance: float in [0.0, 1.0]:
			var content := _four_tells_content(1, [ContentFixture.visitor(&"visitor.a", earlier_chance)])
			drawn.append(Knocks.everyone(ContentFixture.start_at_the_door(content, run_seed)).state.visitors[IMPOSTOR].tells)
		assert_eq(drawn[0], drawn[1], "seed %d" % run_seed)


func test_an_action_reveals_only_the_tells_it_can_reach() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	assert_true(rules.submit(Investigate.new(IMPOSTOR, ASK)))
	assert_eq(rules.seen_tells(IMPOSTOR), [NO_BREATH] as Array[StringName])
	assert_eq(rules.state.facts.count(FactTypes.INVESTIGATED, {"visitor": IMPOSTOR, "action": ASK}), 1)
	assert_eq(rules.state.facts.count(FactTypes.TELL_SEEN, {"visitor": IMPOSTOR, "tell": NO_BREATH}), 1)
	rules.submit(Investigate.new(IMPOSTOR, LANTERN))
	assert_eq(rules.seen_tells(IMPOSTOR), [NO_BREATH, EYE_SHINE] as Array[StringName])


func test_a_human_shows_only_their_quirks() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(Investigate.new(HUMAN, ASK))
	rules.submit(Investigate.new(HUMAN, LANTERN))
	assert_eq(rules.seen_tells(HUMAN), [EYE_SHINE] as Array[StringName], "the quirk, and nothing drawn")


func test_a_tell_seen_once_is_not_recorded_again() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(Investigate.new(IMPOSTOR, ASK))
	rules.submit(Investigate.new(IMPOSTOR, ASK))
	assert_eq(rules.state.facts.count(FactTypes.INVESTIGATED, {"visitor": IMPOSTOR}), 2)
	assert_eq(rules.state.facts.count(FactTypes.TELL_SEEN, {"visitor": IMPOSTOR}), 1)


# docs/brainstorm.md: the first actions are almost free and the price rises
# with insistence. The price is never shown (card #45): the mood carries it.
func test_the_price_rises_after_the_free_actions() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	var prices: Array[int] = []
	for i: int in 4:
		prices.append(rules.action_cost(HUMAN, ASK))
		rules.submit(Investigate.new(HUMAN, ASK))
	# free_actions 2, insistence_step 1, ask costs 1.
	assert_eq(prices, [1, 1, 2, 3] as Array[int])


func test_the_sore_point_costs_double() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	assert_eq(rules.action_cost(HUMAN, LANTERN), 4, "the lantern costs 2, doubled for this visitor")
	assert_eq(rules.action_cost(IMPOSTOR, LANTERN), 2)


# REGRESSÃO — review of #43, finding 10: the sore point doubled the
# insistence too; the brainstorm doubles the action's price.
func test_the_sore_point_doubles_the_price_not_the_insistence() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(Investigate.new(HUMAN, ASK))
	rules.submit(Investigate.new(HUMAN, ASK))
	# Third action: the lantern's 2, doubled, plus 1 of insistence.
	assert_eq(rules.action_cost(HUMAN, LANTERN), 5)


func test_there_is_no_price_for_an_action_that_cannot_happen() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	assert_eq(rules.action_cost(HUMAN, &"investigation.nothing"), -1)
	assert_eq(rules.action_cost(&"visitor.nobody", ASK), -1)
	rules.submit(OpenDoor.new(HUMAN))
	assert_eq(rules.action_cost(HUMAN, ASK), -1, "the visitor is no longer at the door")


func test_a_human_out_of_patience_leaves() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	# Patience 5: the lantern costs 4 for them, then asking costs 1.
	rules.submit(Investigate.new(HUMAN, LANTERN))
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.OUTSIDE)
	rules.submit(Investigate.new(HUMAN, ASK))
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.AWAY)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_LEFT, {"visitor": HUMAN}), 1)
	assert_false(rules.submit(OpenDoor.new(HUMAN)))


func test_an_impostor_out_of_patience_forces_the_door() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	for i: int in 3:
		rules.submit(Investigate.new(IMPOSTOR, LANTERN))
	# 2 + 2 + 3 = 7 against patience 5, so the third one ends it.
	assert_eq(rules.state.visitors[IMPOSTOR].place, VisitorInstance.INSIDE)
	assert_eq(rules.state.facts.count(FactTypes.DOOR_FORCED, {"visitor": IMPOSTOR}), 1)
	assert_eq(rules.state.facts.count(FactTypes.DOOR_OPENED), 0, "the player never opened")
	assert_false(rules.submit(Investigate.new(IMPOSTOR, ASK)))


# The action that ends the patience still happens: what it showed was seen as
# the visitor went.
func test_the_last_action_still_reveals_its_tell() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(Investigate.new(IMPOSTOR, LANTERN))
	rules.submit(Investigate.new(IMPOSTOR, LANTERN))
	rules.submit(Investigate.new(IMPOSTOR, ASK))
	rules.submit(Investigate.new(IMPOSTOR, ASK))
	assert_has(rules.seen_tells(IMPOSTOR), NO_BREATH)


# The screen holds the visitor who goes for as long as that last action takes to
# show (card #74): it asks which action sent them away.
func test_the_action_that_ends_the_patience_is_the_one_that_sent_them_away() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	for i: int in 3:
		rules.submit(Investigate.new(IMPOSTOR, LANTERN))
	assert_eq(rules.action_that_sent_away(IMPOSTOR), LANTERN, "the impostor who forced the door")
	rules.submit(Investigate.new(HUMAN, LANTERN))
	rules.submit(Investigate.new(HUMAN, ASK))
	assert_eq(rules.action_that_sent_away(HUMAN), ASK, "the human who left")


func test_nobody_was_sent_away_while_knocking_or_when_the_player_answered() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(Investigate.new(HUMAN, ASK))
	assert_eq(rules.action_that_sent_away(HUMAN), &"", "still knocking")
	rules.submit(HoldDoor.new(HUMAN))
	assert_eq(rules.action_that_sent_away(HUMAN), &"", "held out")
	rules.submit(Investigate.new(IMPOSTOR, ASK))
	rules.submit(OpenDoor.new(IMPOSTOR))
	assert_eq(rules.action_that_sent_away(IMPOSTOR), &"", "let in")


func test_whoever_comes_back_was_not_sent_away_this_encounter() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(Investigate.new(HUMAN, LANTERN))
	rules.submit(Investigate.new(HUMAN, ASK))
	Knocks.again(rules)
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.OUTSIDE, "back in a new encounter")
	assert_eq(rules.action_that_sent_away(HUMAN), &"")


func test_an_investigation_that_cannot_happen_changes_nothing() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	watch_signals(rules)
	assert_false(rules.submit(Investigate.new(HUMAN, &"investigation.nothing")))
	assert_false(rules.submit(Investigate.new(&"visitor.nobody", ASK)))
	rules.submit(OpenDoor.new(HUMAN))
	assert_false(rules.submit(Investigate.new(HUMAN, ASK)))
	assert_eq(rules.state.facts.size(), 1, "only the door_opened")
	assert_eq(rules.state.visitors[HUMAN].actions_taken, 0)
	assert_signal_emit_count(rules, "state_changed", 1)


# REGRESSÃO — review of #43, finding 3: a tell listed twice was recorded as
# seen twice, against "first time in the run".
func test_a_tell_listed_twice_is_seen_once() -> void:
	var door := ContentFixture.door()
	(door[4] as BalanceDef).human_max_false_tells = 2
	var human := ContentFixture.visitor(HUMAN, 0.0)
	human.quirks = [door[3], door[3]]
	var defs: Array[Resource] = [human]
	defs.append_array(door)
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED))
	rules.submit(Investigate.new(HUMAN, LANTERN))
	assert_eq(rules.state.facts.count(FactTypes.TELL_SEEN), 1)


# REGRESSÃO — review of #43, finding 7: the catalog only logs its errors and
# the game goes on, so an empty reference in a .tres reached the rules.
func test_an_empty_reference_in_content_does_not_stop_the_door() -> void:
	var door := ContentFixture.door()
	(door[3] as TellDef).revealed_by = [null, door[1]]
	var human := ContentFixture.visitor(HUMAN, 0.0)
	human.quirks = [null, door[3]]
	var defs: Array[Resource] = [human]
	defs.append_array(door)
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED))
	assert_true(rules.submit(Investigate.new(HUMAN, LANTERN)))
	assert_eq(rules.seen_tells(HUMAN), [EYE_SHINE] as Array[StringName])


func test_whoever_was_left_out_knocks_again_in_a_new_encounter() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(Investigate.new(HUMAN, LANTERN))
	rules.submit(HoldDoor.new(HUMAN))
	Knocks.again(rules)
	var human: VisitorInstance = rules.state.visitors[HUMAN]
	assert_eq(human.place, VisitorInstance.OUTSIDE)
	assert_eq(human.actions_taken, 0, "a new encounter")
	assert_eq(human.patience_spent, 4, "the patience spent does not come back")
	assert_eq(rules.action_cost(HUMAN, ASK), 1)
	assert_eq(rules.seen_tells(HUMAN), [EYE_SHINE] as Array[StringName], "what was seen stays seen")


# REGRESSÃO — review of #43, finding 1: only those sent away started a new
# encounter, so a visitor investigated and left unanswered carried yesterday's
# insistence and spent patience into the new day.
func test_knocking_again_is_a_new_encounter_for_whoever_was_left_knocking() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	for i: int in 3:
		rules.submit(Investigate.new(HUMAN, ASK))
	Knocks.again(rules)
	assert_eq(rules.state.visitors[HUMAN].actions_taken, 0)
	assert_eq(rules.state.visitors[HUMAN].patience_spent, 4)
	assert_eq(rules.action_cost(HUMAN, ASK), 1)


# REGRESSÃO — review of #43, finding 6, decided by Leonardo on 14/12: the
# insistence starts over each encounter, but the patience spent is for the
# whole run. Otherwise holding the door and knocking again would buy endless
# cheap actions, and investigating would stop costing.
func test_holding_and_knocking_again_does_not_buy_more_patience() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(Investigate.new(HUMAN, ASK))
	rules.submit(Investigate.new(HUMAN, ASK))
	rules.submit(HoldDoor.new(HUMAN))
	Knocks.again(rules)
	rules.submit(Investigate.new(HUMAN, ASK))
	rules.submit(Investigate.new(HUMAN, ASK))
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.OUTSIDE, "4 of 5 spent")
	rules.submit(Investigate.new(HUMAN, ASK))
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.AWAY, "the fifth point of patience")


func test_the_next_day_leaves_whoever_is_inside_inside() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(OpenDoor.new(HUMAN))
	rules.submit(StartNextDay.new())
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.INSIDE)


func test_the_next_day_checks_the_day_start_rules() -> void:
	var visitor := ContentFixture.visitor(HUMAN, 0.0)
	var rule := ContentFixture.rule(&"rule.someone_held", Checkpoints.DAY_START, ContentFixture.fact_count(FactTypes.DOOR_HELD))
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(ContentFixture.db([visitor, rule]), SEED))
	rules.submit(HoldDoor.new(HUMAN))
	rules.submit(StartNextDay.new())
	var fired := rules.state.facts.entries().filter(func(fact: Fact) -> bool: return fact.type == FactTypes.RULE_FIRED)
	assert_eq(fired.size(), 1)
	assert_eq(fired[0].day, 2, "checked on the new day")


# What the door shows (card #42): the gap stays open and the lantern stays
# raised from the action until the visitor leaves the door.
func test_an_action_shows_until_the_visitor_leaves_the_door() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	assert_false(rules.investigated_this_encounter(HUMAN, LANTERN))
	rules.submit(Investigate.new(HUMAN, LANTERN))
	assert_true(rules.investigated_this_encounter(HUMAN, LANTERN))
	assert_false(rules.investigated_this_encounter(HUMAN, ASK), "an action not taken")
	rules.submit(HoldDoor.new(HUMAN))
	assert_false(rules.investigated_this_encounter(HUMAN, LANTERN), "the visitor left the door")


func test_an_action_on_one_visitor_does_not_show_on_another() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(Investigate.new(IMPOSTOR, LANTERN))
	assert_false(rules.investigated_this_encounter(HUMAN, LANTERN))


# Knocking again is a new encounter, even for a visitor left knocking, so the
# door does not reopen yesterday's gap. The impostor, since the lantern is the
# human's sore point and two days of actions would spend all their patience.
func test_a_new_encounter_starts_with_nothing_shown() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(Investigate.new(IMPOSTOR, LANTERN))
	Knocks.again(rules)
	assert_false(rules.investigated_this_encounter(IMPOSTOR, LANTERN))
	rules.submit(Investigate.new(IMPOSTOR, ASK))
	assert_eq(rules.state.visitors[IMPOSTOR].place, VisitorInstance.OUTSIDE)
	assert_false(rules.investigated_this_encounter(IMPOSTOR, LANTERN), "an older encounter")
	assert_true(rules.investigated_this_encounter(IMPOSTOR, ASK))


func test_nothing_shows_for_a_visitor_the_run_does_not_have() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	assert_false(rules.investigated_this_encounter(&"visitor.nobody", LANTERN))


# The human is never an impostor and the impostor always is; the human fears
# the lantern and blinks into it (eye_shine is their quirk).
func _content() -> ContentDB:
	var door := ContentFixture.door()
	var lantern: InvestigationDef = door[1]
	var eye_shine: TellDef = door[3]
	var human := ContentFixture.visitor(HUMAN, 0.0)
	human.sore_point = lantern
	human.quirks = [eye_shine]
	var balance: BalanceDef = door[4]
	balance.impostor_min_tells = 2
	var defs: Array[Resource] = [human, ContentFixture.visitor(IMPOSTOR, 1.0)]
	defs.append_array(door)
	return ContentFixture.db(defs)


# An impostor among four creature tells, all revealed by asking.
func _four_tells_content(min_tells: int, others: Array[Resource] = []) -> ContentDB:
	var ask := ContentFixture.investigation(ASK)
	var tells: Array[TellDef] = []
	for id: StringName in [&"tell.d", &"tell.b", &"tell.a", &"tell.c"]:
		tells.append(ContentFixture.tell(id, [ask]))
	var defs: Array[Resource] = [ContentFixture.visitor(IMPOSTOR, 1.0), ask, ContentFixture.balance(tells, min_tells)]
	defs.append_array(others)
	defs.append_array(tells)
	return ContentFixture.db(defs)


# Two visitors with an even chance, among four creature tells drawn N to all.
func _coin_visitors(min_tells: int) -> ContentDB:
	var ask := ContentFixture.investigation(ASK)
	var tells: Array[TellDef] = []
	for id: StringName in [&"tell.a", &"tell.b", &"tell.c", &"tell.d"]:
		tells.append(ContentFixture.tell(id, [ask]))
	var defs := _coins()
	defs.append_array([ask, ContentFixture.balance(tells, min_tells)])
	defs.append_array(tells)
	return ContentFixture.db(defs)


func _coins() -> Array[Resource]:
	return [ContentFixture.visitor(&"visitor.a"), ContentFixture.visitor(&"visitor.b")]


func _distinct(values: Array[StringName]) -> Dictionary:
	var found := {}
	for value: StringName in values:
		found[value] = true
	return found


# Card #45 (decided by Matheus on 15/12): the price of an action is never shown.
# The player reads the visitor's patience from how they react, so the rules
# answer a mood, never the patience left.
func test_a_visitor_nobody_has_questioned_is_calm() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	assert_eq(rules.visitor_mood(HUMAN), RunRules.MOOD_CALM)


func test_the_mood_follows_the_patience_spent() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	var moods: Array[StringName] = [rules.visitor_mood(HUMAN)]
	for i: int in 3:
		rules.submit(Investigate.new(HUMAN, ASK))
		moods.append(rules.visitor_mood(HUMAN))
	# Patience 5; asking costs 1, 1, then 2 with insistence: spent 1, 2, 4.
	var expected: Array[StringName] = [
		RunRules.MOOD_CALM, RunRules.MOOD_UNEASY, RunRules.MOOD_IMPATIENT, RunRules.MOOD_AT_LIMIT,
	]
	assert_eq(moods, expected)


# REGRESSÃO — card #113: with patience 3 or 4, two paid questions left the mood
# at impatient (50% or 67% spent) and the third, dearer by the insistence, ended
# the encounter: "nobody will wait much longer" never showed, and the talk ended
# with no warning. The mood is at the limit once any action would be the last.
func test_the_mood_warns_before_the_action_that_ends_the_patience() -> void:
	for patience: int in [3, 4]:
		var content := _content()
		content.visitor(HUMAN).patience = patience
		var rules := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED))
		rules.submit(Investigate.new(HUMAN, ASK))
		assert_ne(rules.visitor_mood(HUMAN), RunRules.MOOD_AT_LIMIT, "patience %d: warned with an action to spare" % patience)
		rules.submit(Investigate.new(HUMAN, ASK))
		assert_eq(rules.visitor_mood(HUMAN), RunRules.MOOD_AT_LIMIT, "patience %d: no warning" % patience)
		rules.submit(Investigate.new(HUMAN, ASK))
		assert_eq(rules.encounter_end(HUMAN), FactTypes.VISITOR_LEFT, "patience %d: the warning was false" % patience)


func test_the_mood_thresholds_come_from_the_balance() -> void:
	var content := _content()
	content.balance().impatient_from = 0.2
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED))
	rules.submit(Investigate.new(HUMAN, ASK))
	assert_eq(rules.visitor_mood(HUMAN), RunRules.MOOD_IMPATIENT, "1 of 5 spent, impatient from 20%")


func test_a_visitor_left_knocking_comes_back_as_impatient_as_they_left() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(Investigate.new(HUMAN, ASK))
	rules.submit(Investigate.new(HUMAN, ASK))
	rules.submit(HoldDoor.new(HUMAN))
	Knocks.again(rules)
	assert_eq(rules.visitor_mood(HUMAN), RunRules.MOOD_IMPATIENT)


func test_a_visitor_away_from_the_door_has_no_mood() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(IgnoreVisitor.new(HUMAN))
	assert_eq(rules.visitor_mood(HUMAN), &"")
	assert_eq(rules.visitor_mood(&"visitor.nobody"), &"")


func test_hitting_the_sore_point_shows_until_the_next_action() -> void:
	var content := _content()
	# Enough patience to stay at the door after the doubled lantern and a question.
	content.visitor(HUMAN).patience = 20
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED))
	rules.submit(Investigate.new(HUMAN, LANTERN))
	assert_true(rules.last_action_hit_sore_point(HUMAN), "the lantern is this visitor's sore point")
	rules.submit(Investigate.new(HUMAN, ASK))
	assert_eq(rules.visitor_at_door(), HUMAN, "still at the door")
	assert_false(rules.last_action_hit_sore_point(HUMAN), "asking is not")


func test_an_action_that_is_not_the_sore_point_does_not_show_as_one() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	assert_false(rules.last_action_hit_sore_point(HUMAN), "nothing done yet")
	rules.submit(Investigate.new(IMPOSTOR, LANTERN))
	assert_false(rules.last_action_hit_sore_point(IMPOSTOR), "the impostor has no sore point")


func test_a_new_encounter_starts_without_the_sore_point_showing() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(Investigate.new(HUMAN, LANTERN))
	rules.submit(HoldDoor.new(HUMAN))
	Knocks.again(rules)
	assert_false(rules.last_action_hit_sore_point(HUMAN))


# Abrir and Deixar subir (card #94; docs/brainstorm.md, "A jornada da porta, dos
# visitantes e do refúgio"): the visitor travels inside or on the step, and 2
# fit in each.
func test_letting_climb_puts_the_visitor_on_the_step() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	assert_true(rules.submit(LetClimb.new(HUMAN)))
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.ON_STEP)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_CLIMBED, {"visitor": HUMAN}), 1)
	assert_false(rules.submit(LetClimb.new(HUMAN)), "only someone knocking climbs")


func test_the_door_refuses_a_third_inside() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_three_visitors(), SEED))
	assert_true(rules.submit(OpenDoor.new(&"visitor.a")))
	assert_true(rules.submit(OpenDoor.new(&"visitor.b")))
	assert_false(rules.has_room(VisitorInstance.INSIDE))
	assert_false(rules.submit(OpenDoor.new(&"visitor.c")))
	assert_eq(rules.state.visitors[&"visitor.c"].place, VisitorInstance.OUTSIDE)
	assert_eq(rules.state.facts.count(FactTypes.DOOR_OPENED, {"visitor": &"visitor.c"}), 0)
	assert_true(rules.has_room(VisitorInstance.ON_STEP), "the step is apart from the inside")


func test_the_step_refuses_a_third() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_three_visitors(), SEED))
	assert_true(rules.submit(LetClimb.new(&"visitor.a")))
	assert_true(rules.submit(LetClimb.new(&"visitor.b")))
	assert_false(rules.has_room(VisitorInstance.ON_STEP))
	assert_false(rules.submit(LetClimb.new(&"visitor.c")))
	assert_eq(rules.state.visitors[&"visitor.c"].place, VisitorInstance.OUTSIDE)
	assert_true(rules.has_room(VisitorInstance.INSIDE))


# Card #103: the door's screen says how many fit ("A cabine está cheia (2 de
# 2)."), so the core says it, from the same place has_room reads it.
func test_each_place_tells_how_many_fit() -> void:
	var content := _three_visitors()
	content.balance().inside_room = 3
	content.balance().step_room = 1
	var rules := ContentFixture.start_at_the_door(content, SEED)
	assert_eq(rules.room(VisitorInstance.INSIDE), 3)
	assert_eq(rules.room(VisitorInstance.ON_STEP), 1)
	assert_eq(rules.room(VisitorInstance.OUTSIDE), 0, "outside is no place to travel")


func test_the_room_comes_from_the_balance() -> void:
	var content := _three_visitors()
	content.balance().inside_room = 1
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED))
	assert_true(rules.submit(OpenDoor.new(&"visitor.a")))
	assert_false(rules.submit(OpenDoor.new(&"visitor.b")))


# Forcing the door asks no room: whoever forces it is in.
func test_an_impostor_forces_in_with_no_room() -> void:
	var content := _three_visitors()
	content.balance().inside_room = 0
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED))
	var impostor := &"visitor.c"
	rules.state.visitors[impostor].nature = VisitorInstance.IMPOSTOR
	while rules.state.visitors[impostor].place == VisitorInstance.OUTSIDE:
		assert_true(rules.submit(Investigate.new(impostor, ASK)))
	assert_eq(rules.state.visitors[impostor].place, VisitorInstance.INSIDE)
	assert_eq(rules.state.facts.count(FactTypes.DOOR_FORCED, {"visitor": impostor}), 1)


func test_encounter_end_names_how_it_ended() -> void:
	var ends := {
		OpenDoor: FactTypes.DOOR_OPENED,
		LetClimb: FactTypes.VISITOR_CLIMBED,
		HoldDoor: FactTypes.DOOR_HELD,
		IgnoreVisitor: FactTypes.VISITOR_IGNORED,
	}
	for command: GDScript in ends:
		var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
		assert_eq(rules.encounter_end(HUMAN), &"", "knocking, nothing ended")
		rules.submit(command.new(HUMAN) as Command)
		assert_eq(rules.encounter_end(HUMAN), ends[command])
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(Investigate.new(HUMAN, LANTERN))
	rules.submit(Investigate.new(HUMAN, ASK))
	assert_eq(rules.encounter_end(HUMAN), FactTypes.VISITOR_LEFT)
	for i: int in 3:
		rules.submit(Investigate.new(IMPOSTOR, LANTERN))
	assert_eq(rules.encounter_end(IMPOSTOR), FactTypes.DOOR_FORCED)
	assert_eq(rules.encounter_end(&"visitor.nobody"), &"")


# A new encounter is not ended by how the last one ended.
func test_a_new_encounter_has_not_ended() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules.submit(HoldDoor.new(HUMAN))
	rules.state.visitors[HUMAN].knock_again()
	assert_eq(rules.encounter_end(HUMAN), &"")


func _three_visitors() -> ContentDB:
	var defs: Array[Resource] = [
		ContentFixture.visitor(&"visitor.a", 0.0),
		ContentFixture.visitor(&"visitor.b", 0.0),
		ContentFixture.visitor(&"visitor.c", 0.0),
	]
	defs.append_array(ContentFixture.door())
	return ContentFixture.db(defs)


# Holding the door (card #94; docs/brainstorm.md, "Recusar: Segurar e
# Ignorar"): the scene comes from the personality, the same for a human and an
# impostor. Only one who forces the door asks for a contest, measured on the
# screen as presses and decided here.
func test_holding_a_sad_visitor_sends_them_away() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	assert_eq(rules._content.visitor(HUMAN).held_reaction, VisitorDef.HELD_SAD)
	assert_eq(rules.presses_to_hold(HUMAN), 0)
	assert_true(rules.submit(HoldDoor.new(HUMAN)))
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.AWAY)
	assert_eq(rules.state.facts.count(FactTypes.DOOR_HELD, {"visitor": HUMAN}), 1)


func test_holding_one_who_forces_with_enough_presses_keeps_them_out() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_forcing(HUMAN), SEED))
	var needed := rules.presses_to_hold(HUMAN)
	assert_gt(needed, 0)
	assert_true(rules.submit(HoldDoor.new(HUMAN, needed)))
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.AWAY)
	assert_eq(rules.state.facts.count(FactTypes.DOOR_HELD, {"visitor": HUMAN}), 1)
	assert_eq(rules.state.facts.count(FactTypes.DOOR_FORCED), 0)


# A human who forces the door gets in too: the contest is the same for both.
func test_holding_one_who_forces_with_too_few_lets_them_in() -> void:
	for id: StringName in [HUMAN, IMPOSTOR]:
		var rules := Knocks.everyone(ContentFixture.start_at_the_door(_forcing(id), SEED))
		assert_true(rules.submit(HoldDoor.new(id, rules.presses_to_hold(id) - 1)))
		assert_eq(rules.state.visitors[id].place, VisitorInstance.INSIDE, "%s" % id)
		assert_eq(rules.state.facts.count(FactTypes.DOOR_HELD, {"visitor": id}), 1, "the player held")
		assert_eq(rules.state.facts.count(FactTypes.DOOR_FORCED, {"visitor": id}), 1)
		assert_eq(rules.encounter_end(id), FactTypes.DOOR_FORCED)


func test_forcing_through_a_hold_asks_no_room() -> void:
	var content := _forcing(HUMAN)
	content.balance().inside_room = 0
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED))
	rules.submit(HoldDoor.new(HUMAN))
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.INSIDE)


func test_the_less_patient_push_harder() -> void:
	var content := _forcing(HUMAN)
	content.visitor(IMPOSTOR).held_reaction = VisitorDef.HELD_FORCES
	content.visitor(HUMAN).patience = 20
	content.visitor(IMPOSTOR).patience = 1
	var balance := content.balance()
	balance.hold_seconds = 2.0
	balance.hold_presses_per_second_least = 1.0
	balance.hold_presses_per_second_most = 20.0
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED))
	assert_eq(rules.presses_to_hold(HUMAN), 2, "the most patient: 2 s at 1 a second")
	assert_eq(rules.presses_to_hold(IMPOSTOR), 40, "the least patient: 2 s at 20 a second")
	assert_eq(rules.presses_to_hold(&"visitor.nobody"), 0)


func test_a_hold_with_negative_presses_is_refused() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_forcing(HUMAN), SEED))
	assert_false(rules.submit(HoldDoor.new(HUMAN, -1)))
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.OUTSIDE)


func _forcing(id: StringName) -> ContentDB:
	var content := _content()
	content.visitor(id).held_reaction = VisitorDef.HELD_FORCES
	return content
