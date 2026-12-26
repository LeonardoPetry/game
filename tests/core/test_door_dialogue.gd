# The conversation at the door (card #89; docs/brainstorm.md, "O diálogo com os
# visitantes"): the visitor says their greeting, the player picks an option, the
# visitor answers with a new line and new options, until the talk ends. An
# option that costs patience is asking (or waiting, for the "…"), with its own
# price; one that costs nothing is only talk. The tones of the encounter unlock
# the opening, with no sign (card #79), and the questions of the script before
# #89 are options now, with their ids.
extends GutTest

const SEED := 20261218
const HUMAN := &"visitor.human"
const IMPOSTOR := &"visitor.impostor"
const PLAIN := &"visitor.plain"
const ASK := ContentFixture.ASK
const LANTERN := ContentFixture.LANTERN
const WAIT := &"investigation.wait"
const NO_BREATH := ContentFixture.NO_BREATH
const WHO := &"who"
const IS_OK := &"is_ok"
const ALONE := &"alone"
const HELLO := &"hello"
const NAME := &"name"
const SILENCE := &"silence"
const BYE := &"bye"
const OIL := &"oil"
const GIVEN := 3


func test_the_greeting_comes_first_with_its_options_in_order() -> void:
	var rules := _rules()
	assert_eq(rules.line_pages(HUMAN), ["human.greeting"] as Array[String])
	assert_eq(rules.choices_offered(HUMAN), _ids(HUMAN, [WHO, IS_OK, ALONE, HELLO, SILENCE, BYE, OIL]))


func test_a_line_takes_the_talk_to_the_answer_and_its_options() -> void:
	var rules := _rules()
	assert_true(rules.submit(Choose.new(HUMAN, _id(HUMAN, WHO))))
	assert_eq(rules.line_pages(HUMAN), ["human.who.answer"] as Array[String])
	assert_eq(rules.choices_offered(HUMAN), _ids(HUMAN, [IS_OK, ALONE, BYE]), "the opening is still locked")


func test_a_line_said_in_pages_comes_whole() -> void:
	var rules := _rules()
	rules.submit(Choose.new(HUMAN, _id(HUMAN, IS_OK)))
	assert_eq(rules.line_pages(HUMAN), ["human.is_ok.answer.1", "human.is_ok.answer.2"] as Array[String])


# The slip in the text (card #192): said only by an impostor whose draw holds the
# line's tell, so the plain answer never proves a human.
func test_a_line_slips_only_for_an_impostor_who_shows_its_tell() -> void:
	var rules := _rules()
	var said := ContentFixture.line(["plain"] as Array[String])
	said.slip_page_keys = ["slip"] as Array[String]
	said.slip_tell = ContentFixture.tell(NO_BREATH, [])
	assert_eq(rules.pages_of(said, HUMAN), ["plain"] as Array[String], "a human")
	rules.state.visitors[IMPOSTOR].tells = [NO_BREATH] as Array[StringName]
	assert_eq(rules.pages_of(said, IMPOSTOR), ["slip"] as Array[String], "an impostor with the tell")
	rules.state.visitors[IMPOSTOR].tells = [&"tell.other"] as Array[StringName]
	assert_eq(rules.pages_of(said, IMPOSTOR), ["plain"] as Array[String], "an impostor without it")
	said.slip_page_keys = [] as Array[String]
	rules.state.visitors[IMPOSTOR].tells = [NO_BREATH] as Array[StringName]
	assert_eq(rules.pages_of(said, IMPOSTOR), ["plain"] as Array[String], "a slip with nothing to say")


# Who accuses the one on the bench (card #194). HUMAN rides inside; the others knock.
func _with_someone_inside(rules: RunRules, told: String) -> void:
	var quirk := ContentFixture.tell(&"tell.of_the_bench", [])
	quirk.told_key = told
	rules._content.visitor(HUMAN).quirks = [quirk] as Array[TellDef]
	var other := ContentFixture.tell(&"tell.of_another", [])
	other.told_key = "told.z_other"
	rules._content.visitor(PLAIN).quirks = [other] as Array[TellDef]
	rules.state.visitors[HUMAN].place = VisitorInstance.INSIDE
	rules.state.facts.record(FactTypes.TRAVELLER_CHOSEN, 0, {"visitor": HUMAN, "place": VisitorInstance.INSIDE})


func _accusation() -> LineDef:
	var said := ContentFixture.line(["plain"] as Array[String])
	said.bench_page_keys = ["accuses"] as Array[String]
	return said


func test_nobody_is_accused_with_the_bench_empty() -> void:
	var rules := _rules()
	assert_eq(rules.accused_by(IMPOSTOR), &"")
	assert_eq(rules.pages_of(_accusation(), IMPOSTOR), ["plain"] as Array[String])


func test_whoever_rides_inside_is_accused() -> void:
	var rules := _rules()
	_with_someone_inside(rules, "told.a_mania")
	assert_eq(rules.accused_by(IMPOSTOR), HUMAN)
	assert_eq(rules.pages_of(_accusation(), IMPOSTOR), ["plain", "accuses"] as Array[String])
	assert_eq(rules.accused_by(HUMAN), &"", "accuses themself")


# Card #196: one who means it goes for the human; one who does not know accuses as a human
# would, the first on the bench.
func test_the_impostor_who_does_not_know_does_not_hunt_the_human() -> void:
	var human := ContentFixture.visitor(&"visitor.z", 0.0)
	var other := ContentFixture.visitor(&"visitor.m", 1.0)
	for def: VisitorDef in [human, other]:
		var quirk := ContentFixture.tell(StringName("tell.of_%s" % String(def.id).get_extension()), [])
		quirk.told_key = "told.%s" % def.id
		def.quirks = [quirk] as Array[TellDef]
	var content := ContentFixture.db([human, other, ContentFixture.visitor(&"visitor.a", 1.0)])
	var rules := RunRules.start(content, 7)
	for def: VisitorDef in [human, other]:
		rules.state.visitors[def.id].place = VisitorInstance.INSIDE
		rules._record(FactTypes.DOOR_OPENED, {"visitor": def.id})
	rules.state.visitors[&"visitor.a"].place = VisitorInstance.OUTSIDE
	assert_eq(rules.accused_by(&"visitor.a"), &"visitor.z")
	rules._record(FactTypes.IMPOSTOR_UNAWARE, {"visitor": &"visitor.a"})
	assert_eq(rules.accused_by(&"visitor.a"), &"visitor.m")


# REGRESSÃO — review of #160: the Apresentador took the accused in the middle of the
# talk, and the visitor went on about somebody else, or about nobody.
func test_the_accused_stays_the_same_when_he_takes_them_in_the_talk() -> void:
	var rules := _rules()
	_with_someone_inside(rules, "told.a_mania")
	rules.state.visitors[IMPOSTOR].encounter_from = rules.state.facts.size()
	rules.state.visitors[HUMAN].place = VisitorInstance.LOST
	rules.state.facts.record(FactTypes.RINGMASTER_TOOK, 0, {"visitor": HUMAN, "place": VisitorInstance.INSIDE})
	assert_eq(rules.accused_by(IMPOSTOR), HUMAN)
	assert_eq(rules.pages_of(_accusation(), IMPOSTOR), ["plain", "accuses"] as Array[String])
	# Whoever knocks afterwards never saw them.
	rules.state.visitors[IMPOSTOR].encounter_from = rules.state.facts.size()
	assert_eq(rules.accused_by(IMPOSTOR), &"")


func test_one_with_no_mania_to_tell_is_not_accused() -> void:
	var rules := _rules()
	_with_someone_inside(rules, "")
	assert_eq(rules.accused_by(IMPOSTOR), &"")


# Always wrong in an impostor, and asking her would settle every run.
func test_the_mania_told_is_wrong_only_with_the_tell_drawn() -> void:
	var rules := _rules()
	_with_someone_inside(rules, "told.a_mania")
	var said := ContentFixture.line(["how"] as Array[String])
	said.tells_mania = true
	said.slip_tell = ContentFixture.tell(NO_BREATH, [])
	rules.state.visitors[IMPOSTOR].tells = [] as Array[StringName]
	assert_eq(rules.pages_of(said, IMPOSTOR), ["how", "told.a_mania"] as Array[String])
	rules.state.visitors[IMPOSTOR].tells = [NO_BREATH] as Array[StringName]
	assert_eq(rules.pages_of(said, IMPOSTOR), ["how", "told.z_other"] as Array[String])
	assert_eq(said.page_keys, ["how"] as Array[String], "the catalog's line was written over")


func test_an_option_about_the_bench_comes_with_someone_on_it() -> void:
	var rules := _rules()
	var option := rules._content.choice(_id(IMPOSTOR, WHO))
	option.about_bench = true
	assert_does_not_have(rules.choices_offered(IMPOSTOR), option.id)
	_with_someone_inside(rules, "told.a_mania")
	assert_has(rules.choices_offered(IMPOSTOR), option.id)


func test_the_talk_at_the_door_says_the_slip() -> void:
	var rules := _rules()
	var greeting := rules._content.visitor(IMPOSTOR).greeting
	greeting.slip_page_keys = ["slip"] as Array[String]
	greeting.slip_tell = ContentFixture.tell(NO_BREATH, [])
	rules.state.visitors[IMPOSTOR].tells = [NO_BREATH] as Array[StringName]
	assert_eq(rules.line_pages(IMPOSTOR), ["slip"] as Array[String])


func test_an_option_that_costs_patience_is_asking_with_its_tone() -> void:
	var rules := _rules()
	rules.submit(Choose.new(HUMAN, _id(HUMAN, ALONE)))
	var visitor := rules.state.visitors[HUMAN]
	assert_eq(visitor.patience_spent, 1)
	assert_eq(visitor.actions_taken, 1)
	var types: Array[StringName] = []
	for fact: Fact in rules.state.facts.entries():
		types.append(fact.type)
	assert_eq(types, [FactTypes.INVESTIGATED, FactTypes.QUESTION_ASKED] as Array[StringName], "in this order")
	assert_eq(rules.state.facts.count(FactTypes.INVESTIGATED, {"visitor": HUMAN, "action": ASK}), 1)
	assert_eq(rules.state.facts.count(FactTypes.QUESTION_ASKED, {
		"visitor": HUMAN, "question": _id(HUMAN, ALONE), "tone": ChoiceDef.CONFRONT,
	}), 1)


func test_an_option_not_offered_now_is_refused() -> void:
	var rules := _rules()
	assert_false(rules.submit(Choose.new(HUMAN, _id(HUMAN, NAME))), "the opening, locked and on another line")
	assert_false(rules.submit(Choose.new(HUMAN, _id(IMPOSTOR, WHO))), "another visitor's")
	assert_false(rules.submit(Choose.new(HUMAN, &"choice.nobody.who")), "none of the catalog")
	assert_false(rules.submit(Choose.new(PLAIN, _id(HUMAN, WHO))), "a visitor who does not talk")
	assert_eq(rules.choice_cost(HUMAN, _id(HUMAN, NAME)), -1)
	assert_eq(rules.state.facts.size(), 0)


func test_talk_that_costs_nothing_is_no_investigation() -> void:
	var rules := _rules()
	assert_eq(rules.choice_cost(HUMAN, _id(HUMAN, HELLO)), 0)
	assert_true(rules.submit(Choose.new(IMPOSTOR, _id(IMPOSTOR, HELLO))))
	var visitor := rules.state.visitors[IMPOSTOR]
	assert_eq(visitor.patience_spent, 0)
	assert_eq(visitor.actions_taken, 0)
	assert_eq(rules.state.facts.count(FactTypes.INVESTIGATED), 0)
	assert_eq(rules.seen_tells(IMPOSTOR), [] as Array[StringName], "talk shows no tell")
	assert_eq(rules.state.facts.count(FactTypes.QUESTION_ASKED, {"question": _id(IMPOSTOR, HELLO), "tone": ChoiceDef.WELCOME}), 1)


func test_talk_that_costs_nothing_does_not_raise_the_insistence() -> void:
	var rules := _rules()
	rules.submit(Choose.new(HUMAN, _id(HUMAN, HELLO)))
	rules.submit(Choose.new(HUMAN, _id(HUMAN, WHO)))
	rules.submit(Choose.new(HUMAN, _id(HUMAN, ALONE)))
	# Second action of the encounter: within the free actions.
	assert_eq(rules.state.visitors[HUMAN].patience_spent, 2)


func test_an_option_that_costs_patience_shows_what_asking_shows() -> void:
	var rules := _rules()
	rules.submit(Choose.new(IMPOSTOR, _id(IMPOSTOR, WHO)))
	assert_has(rules.seen_tells(IMPOSTOR), NO_BREATH)


func test_an_option_costs_its_own_price_and_the_insistence() -> void:
	var content := _content()
	content.choice(_id(HUMAN, ALONE)).patience_cost = 2
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED))
	assert_eq(rules.choice_cost(HUMAN, _id(HUMAN, ALONE)), 2)
	rules.submit(Investigate.new(HUMAN, ContentFixture.PERISCOPE))
	rules.submit(Investigate.new(HUMAN, ContentFixture.PERISCOPE))
	# Third action: its price 2, insistence 1.
	assert_eq(rules.choice_cost(HUMAN, _id(HUMAN, ALONE)), 2 + 1)


# REGRESSÃO — card #89: the encounter was counted back by its investigations, so
# a welcome said in free talk before any action fell outside it, and the
# opening never came.
func test_a_welcome_in_free_talk_unlocks_the_opening() -> void:
	var rules := _rules()
	rules.submit(Choose.new(HUMAN, _id(HUMAN, HELLO)))
	assert_eq(rules.choices_offered(HUMAN), _ids(HUMAN, [WHO, NAME, BYE]))


func test_the_opening_closes_when_the_posture_breaks() -> void:
	var rules := _rules()
	rules.submit(Choose.new(HUMAN, _id(HUMAN, HELLO)))
	rules.submit(Investigate.new(HUMAN, LANTERN))
	assert_eq(rules.choices_offered(HUMAN), _ids(HUMAN, [WHO, BYE]))


func test_another_tone_does_not_unlock_the_opening() -> void:
	var rules := _rules()
	rules.submit(Choose.new(HUMAN, _id(HUMAN, WHO)))
	assert_does_not_have(rules.choices_offered(HUMAN), _id(HUMAN, NAME))


# The nature never shows in what is offered: the impostor imitates the talk.
func test_an_impostor_is_offered_the_same_talk() -> void:
	var rules := _rules()
	rules.submit(Choose.new(HUMAN, _id(HUMAN, HELLO)))
	rules.submit(Choose.new(IMPOSTOR, _id(IMPOSTOR, HELLO)))
	assert_eq(rules.choices_offered(IMPOSTOR), _ids(IMPOSTOR, [WHO, NAME, BYE]))


func test_the_opening_records_that_the_visitor_opened_up() -> void:
	var rules := _rules()
	rules.submit(Choose.new(HUMAN, _id(HUMAN, HELLO)))
	assert_eq(rules.state.facts.count(FactTypes.OPENED_UP), 0)
	assert_true(rules.submit(Choose.new(HUMAN, _id(HUMAN, NAME))))
	assert_eq(rules.state.facts.count(FactTypes.OPENED_UP, {"visitor": HUMAN}), 1)
	assert_eq(rules.line_pages(HUMAN), ["human.name.answer"] as Array[String])


func test_the_opening_costs_less_by_the_balance_discount() -> void:
	for discount: int in [0, 1, 2]:
		var rules := _rules(discount)
		rules.submit(Choose.new(HUMAN, _id(HUMAN, HELLO)))
		assert_eq(rules.choice_cost(HUMAN, _id(HUMAN, WHO)), 1, "discount %d" % discount)
		assert_eq(rules.choice_cost(HUMAN, _id(HUMAN, NAME)), maxi(0, 1 - discount), "discount %d" % discount)


func test_the_opening_discount_comes_off_the_insistence_too() -> void:
	for discount: int in [1, 2]:
		var rules := _rules(discount)
		rules.submit(Choose.new(HUMAN, _id(HUMAN, HELLO)))
		for i: int in 3:
			rules.submit(Investigate.new(HUMAN, ContentFixture.PERISCOPE))
		# Fourth action: price 1, insistence 2 (two past the free actions).
		assert_eq(rules.choice_cost(HUMAN, _id(HUMAN, NAME)), 3 - discount, "discount %d" % discount)
		var spent := rules.state.visitors[HUMAN].patience_spent
		rules.submit(Choose.new(HUMAN, _id(HUMAN, NAME)))
		assert_eq(rules.state.visitors[HUMAN].patience_spent - spent, 3 - discount, "discount %d" % discount)


# The "…" is the wait of card #90: the visitor says nothing new, and it is
# offered again, each silence another chance.
func test_saying_nothing_is_waiting_and_keeps_the_line() -> void:
	var rules := _rules()
	assert_true(rules.submit(Choose.new(HUMAN, _id(HUMAN, SILENCE))))
	assert_eq(rules.state.facts.count(FactTypes.INVESTIGATED, {"visitor": HUMAN, "action": WAIT}), 1)
	assert_eq(rules.line_pages(HUMAN), ["human.greeting"] as Array[String])
	assert_has(rules.choices_offered(HUMAN), _id(HUMAN, SILENCE))
	assert_true(rules.submit(Choose.new(HUMAN, _id(HUMAN, SILENCE))))
	assert_eq(rules.dialogue_turn(HUMAN), 2)


func test_the_core_says_whether_the_last_option_kept_the_line() -> void:
	var rules := _rules()
	assert_false(rules.last_choice_kept_the_line(HUMAN), "nothing chosen yet")
	rules.submit(Choose.new(HUMAN, _id(HUMAN, SILENCE)))
	assert_true(rules.last_choice_kept_the_line(HUMAN))
	rules.submit(Choose.new(HUMAN, _id(HUMAN, WHO)))
	assert_false(rules.last_choice_kept_the_line(HUMAN))


func test_the_sore_point_doubles_the_option_that_is_its_action() -> void:
	var content := _content()
	content.visitor(HUMAN).sore_point = content.investigation(WAIT)
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED))
	assert_eq(rules.choice_cost(HUMAN, _id(HUMAN, SILENCE)), 2)
	assert_eq(rules.choice_cost(HUMAN, _id(HUMAN, WHO)), 1)
	rules.submit(Choose.new(HUMAN, _id(HUMAN, SILENCE)))
	assert_true(rules.last_action_hit_sore_point(HUMAN))


func test_ending_the_talk_leaves_the_visitor_waiting_for_the_answer() -> void:
	var rules := _rules()
	assert_eq(rules.choice_cost(HUMAN, _id(HUMAN, BYE)), 0)
	assert_true(rules.submit(Choose.new(HUMAN, _id(HUMAN, BYE))))
	assert_eq(rules.line_pages(HUMAN), [] as Array[String])
	assert_eq(rules.choices_offered(HUMAN), [] as Array[StringName])
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.OUTSIDE)
	assert_eq(rules.state.visitors[HUMAN].patience_spent, 0)
	assert_false(rules.submit(Choose.new(HUMAN, _id(HUMAN, WHO))), "the talk is over")
	assert_true(rules.submit(Investigate.new(HUMAN, LANTERN)), "the investigations go on")
	assert_true(rules.submit(OpenDoor.new(HUMAN)))


func test_giving_oil_sends_the_visitor_away_satisfied() -> void:
	var rules := _rules()
	var oil := rules.oil_left()
	assert_true(rules.submit(Choose.new(IMPOSTOR, _id(IMPOSTOR, OIL))))
	assert_eq(rules.oil_left(), oil - GIVEN)
	assert_eq(rules.state.visitors[IMPOSTOR].place, VisitorInstance.AWAY, "an impostor too: a trade")
	assert_eq(rules.state.facts.count(FactTypes.OIL_GIVEN, {"visitor": IMPOSTOR, "choice": _id(IMPOSTOR, OIL)}), 1)
	assert_eq(rules.encounter_end(IMPOSTOR), FactTypes.OIL_GIVEN)
	assert_eq(rules.choice_that_sent_away(IMPOSTOR), _id(IMPOSTOR, OIL))
	assert_eq(rules.action_that_sent_away(IMPOSTOR), &"", "no investigation sent them")
	assert_eq(rules.state.facts.count(FactTypes.INVESTIGATED), 0)


func test_oil_is_offered_only_while_the_lantern_has_it() -> void:
	var content := _content()
	content.balance().lantern_oil = GIVEN - 1
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED))
	assert_does_not_have(rules.choices_offered(HUMAN), _id(HUMAN, OIL))
	assert_false(rules.submit(Choose.new(HUMAN, _id(HUMAN, OIL))))


# REGRESSÃO — review of #92: the time burns the oil under a talk, and the option
# to give it stayed on the screen with too little left, answering no press.
func test_the_time_that_burns_the_oil_of_an_option_repaints() -> void:
	var content := _content()
	content.balance().lantern_oil = 100
	content.balance().seconds_per_oil = 0.1
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED))
	rules.state.region = &"region.any"
	rules.state.oil = GIVEN + 2
	var talking := rules.visitor_at_door()
	assert_has(rules.choices_offered(talking), _id(talking, OIL))
	watch_signals(rules)
	rules.submit(PassTime.new(1))
	assert_signal_emit_count(rules, "state_changed", 0, "the option is still good")
	rules.submit(PassTime.new(2))
	assert_does_not_have(rules.choices_offered(talking), _id(talking, OIL))
	assert_signal_emit_count(rules, "state_changed", 1)


# With a visitor who talks, asking and waiting are the options of the talk; one
# who does not talk is asked as before #89.
func test_asking_and_waiting_go_through_the_talk_of_one_who_talks() -> void:
	var rules := _rules()
	assert_false(rules.submit(Investigate.new(HUMAN, ASK)))
	assert_false(rules.submit(Investigate.new(HUMAN, WAIT)))
	assert_eq(rules.action_cost(HUMAN, ASK), -1)
	assert_true(rules.submit(Investigate.new(PLAIN, ASK)))
	assert_true(rules.submit(Investigate.new(PLAIN, WAIT)))
	assert_eq(rules.line_pages(PLAIN), [] as Array[String])
	assert_eq(rules.choices_offered(PLAIN), [] as Array[StringName])


func test_a_new_encounter_starts_the_talk_over() -> void:
	var rules := _rules()
	rules.submit(Choose.new(HUMAN, _id(HUMAN, HELLO)))
	rules.submit(Choose.new(HUMAN, _id(HUMAN, BYE)))
	rules.submit(HoldDoor.new(HUMAN))
	Knocks.again(rules)
	assert_eq(rules.line_pages(HUMAN), ["human.greeting"] as Array[String])
	assert_eq(rules.dialogue_turn(HUMAN), 0)
	assert_does_not_have(rules.choices_offered(HUMAN), _id(HUMAN, NAME))


# Who keeps knocking starts a new encounter on the next day (card #94), with no
# fact of its own between the two: the talk starts over all the same.
func test_a_new_day_starts_the_talk_over() -> void:
	var rules := _rules()
	rules.submit(Choose.new(HUMAN, _id(HUMAN, HELLO)))
	assert_true(rules.submit(StartNextDay.new()))
	assert_eq(rules.line_pages(HUMAN), ["human.greeting"] as Array[String])
	assert_eq(rules.choices_offered(HUMAN), _ids(HUMAN, [WHO, IS_OK, ALONE, HELLO, SILENCE, BYE, OIL]))


func test_nobody_away_from_the_door_talks() -> void:
	var rules := _rules()
	rules.submit(HoldDoor.new(HUMAN))
	assert_eq(rules.line_pages(HUMAN), [] as Array[String])
	assert_eq(rules.choices_offered(HUMAN), [] as Array[StringName])
	assert_eq(rules.choices_offered(&"visitor.nobody"), [] as Array[StringName])


func test_the_option_that_spends_the_last_patience_is_what_sent_the_visitor_away() -> void:
	var content := _content()
	content.visitor(HUMAN).patience = 2
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED))
	rules.submit(Choose.new(HUMAN, _id(HUMAN, WHO)))
	assert_eq(rules.choice_that_sent_away(HUMAN), &"", "still knocking")
	rules.submit(Choose.new(HUMAN, _id(HUMAN, ALONE)))
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.AWAY)
	assert_eq(rules.action_that_sent_away(HUMAN), ASK)
	assert_eq(rules.choice_that_sent_away(HUMAN), _id(HUMAN, ALONE))


# An earlier option of the same encounter is not what they said as they went.
func test_an_action_outside_the_talk_sends_the_visitor_away_with_no_option() -> void:
	var content := _content()
	content.visitor(HUMAN).patience = 2
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED))
	rules.submit(Choose.new(HUMAN, _id(HUMAN, WHO)))
	rules.submit(Investigate.new(HUMAN, ContentFixture.PERISCOPE))
	assert_eq(rules.action_that_sent_away(HUMAN), ContentFixture.PERISCOPE)
	assert_eq(rules.choice_that_sent_away(HUMAN), &"")


func test_the_turn_counts_the_options_of_the_encounter() -> void:
	var rules := _rules()
	assert_eq(rules.dialogue_turn(HUMAN), 0)
	rules.submit(Choose.new(HUMAN, _id(HUMAN, HELLO)))
	rules.submit(Investigate.new(HUMAN, LANTERN))
	assert_eq(rules.dialogue_turn(HUMAN), 1, "an investigation is no turn of the talk")
	rules.submit(Choose.new(HUMAN, _id(HUMAN, WHO)))
	assert_eq(rules.dialogue_turn(HUMAN), 2)


# REGRESSÃO — revisão do #89: encerrada a conversa, esperar sumia junto com o
# "…", e cada espera é outra chance (card #90). Perguntar acaba com a conversa.
func test_once_the_talk_is_over_waiting_is_a_plaque_again() -> void:
	var rules := _rules()
	assert_true(rules.taken_in_dialogue(HUMAN, WAIT))
	rules.submit(Choose.new(HUMAN, _id(HUMAN, BYE)))
	assert_false(rules.taken_in_dialogue(HUMAN, WAIT))
	assert_true(rules.taken_in_dialogue(HUMAN, ASK))
	assert_true(rules.submit(Investigate.new(HUMAN, WAIT)), "waiting went with the talk")
	assert_false(rules.submit(Investigate.new(HUMAN, ASK)))
	assert_false(rules.taken_in_dialogue(PLAIN, WAIT), "one who does not talk")


# REGRESSÃO — revisão do #89: a opção escolhida voltava a ser oferecida quando
# a fala ficava (um "…" que é a abertura, ou um save antigo com as perguntas
# fora da ordem da árvore), e a abertura se repetia com desconto.
func test_an_option_chosen_is_not_offered_again_but_the_silence() -> void:
	var content := _content()
	var opening_silence := ContentFixture.choice(&"choice.human.opening_silence", null, ChoiceDef.NEUTRAL, ChoiceDef.WAIT)
	opening_silence.opening = true
	opening_silence.condition = ContentFixture.fact_count(FactTypes.QUESTION_ASKED, FactCountDef.Comparison.AT_LEAST, 0)
	content.visitor(HUMAN).greeting.choices.append(opening_silence)
	content = ContentFixture.db([content.visitor(HUMAN), content.investigation(WAIT)] as Array[Resource])
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED))
	assert_true(rules.submit(Choose.new(HUMAN, &"choice.human.opening_silence")))
	assert_does_not_have(rules.choices_offered(HUMAN), &"choice.human.opening_silence", "the opening twice")
	assert_has(rules.choices_offered(HUMAN), _id(HUMAN, SILENCE), "the silence is another chance")
	assert_eq(rules.state.facts.count(FactTypes.OPENED_UP), 1)


# REGRESSÃO — revisão do #89: o piso que o tempo deixa longe da porta (card
# #91) contava perguntar pelo custo da investigação, mais barato que a opção
# que a fala oferece, e o impostor forçava a porta antes de mostrar N sinais.
func test_the_floor_prices_asking_by_the_dialogue_s_dearest_option() -> void:
	var ask := ContentFixture.investigation(ASK)
	ask.choice_effect = ChoiceDef.SAY
	var wait := ContentFixture.investigation(WAIT)
	wait.choice_effect = ChoiceDef.WAIT
	var talk_tell := ContentFixture.tell(NO_BREATH, [ask])
	var balance := ContentFixture.balance([talk_tell], 1)
	balance.door_seconds_per_action = 6.0
	var impostor := ContentFixture.visitor(IMPOSTOR, 1.0)
	impostor.patience = 4
	impostor.seconds_per_patience = 10.0
	var dear := ContentFixture.choice(_id(IMPOSTOR, WHO), ContentFixture.line(["impostor.who.answer"]), ChoiceDef.NEUTRAL, ChoiceDef.SAY, 2)
	var silence := ContentFixture.choice(_id(IMPOSTOR, SILENCE), null, ChoiceDef.NEUTRAL, ChoiceDef.WAIT)
	impostor.greeting = ContentFixture.line(["impostor.greeting"], [dear, silence])
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(ContentFixture.db([impostor, ask, wait, talk_tell, balance] as Array[Resource]), SEED))
	var door_steps := roundi(balance.door_seconds_per_action * PassTime.STEPS_PER_SECOND)
	rules.submit(PassTime.new(100000))
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(PassTime.new(door_steps))
	assert_true(rules.submit(Choose.new(IMPOSTOR, _id(IMPOSTOR, WHO))))
	assert_has(rules.seen_tells(IMPOSTOR), NO_BREATH)
	rules.submit(PassTime.new(door_steps))
	assert_eq(rules.state.visitors[IMPOSTOR].place, VisitorInstance.OUTSIDE, "the time left too little for the dear option and the answer")


# REGRESSÃO — revisão do #89: dar o último óleo apagava a lanterna no meio da
# visita, ou não, conforme a parada já tivesse sido revistada. A lanterna que
# chegou acesa queima a visita toda; o óleo dado conta a partir da próxima.
func test_the_last_oil_given_leaves_the_lantern_burning_this_visit() -> void:
	var defs := ContentFixture.region()
	defs.append(_talker(HUMAN, 0.0))
	var wait := ContentFixture.investigation(WAIT)
	wait.choice_effect = ChoiceDef.WAIT
	defs.append(wait)
	var content := ContentFixture.db(defs)
	content.balance().lantern_oil = GIVEN
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(content, SEED))
	assert_true(rules.submit(Choose.new(HUMAN, _id(HUMAN, OIL))))
	assert_eq(rules.oil_left(), 0)
	assert_true(rules.lantern_burns(), "the gift put the lantern out mid-visit")
	assert_eq(rules.flame(), RunRules.FLAME_DYING)
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_false(rules.lantern_burns(), "the next visit came with no oil and a flame")


func test_the_catalog_finds_an_option_by_id() -> void:
	var content := _content()
	var found := content.choice(_id(HUMAN, IS_OK))
	assert_not_null(found)
	assert_eq(found.tone, String(ChoiceDef.WELCOME))
	assert_not_null(content.choice(_id(HUMAN, NAME)), "one reached only deeper in the talk")


func _rules(discount: int = 1) -> RunRules:
	return Knocks.everyone(ContentFixture.start_at_the_door(_content(discount), SEED))


func _content(discount: int = 1) -> ContentDB:
	var door := ContentFixture.door()
	var balance: BalanceDef = door[4]
	balance.opening_discount = discount
	var wait := ContentFixture.investigation(WAIT)
	wait.choice_effect = ChoiceDef.WAIT
	var periscope := ContentFixture.investigation(ContentFixture.PERISCOPE)
	var defs: Array[Resource] = [_talker(HUMAN, 0.0), _talker(IMPOSTOR, 1.0), ContentFixture.visitor(PLAIN, 0.0), wait, periscope]
	defs.append_array(door)
	return ContentFixture.db(defs)


# The mother of docs/visitantes.md in small: she opens up to whoever welcomes
# her and does not raise the lantern. Every line leads forward, as a .tres
# holds it: the options already said never come back.
func _talker(id: StringName, impostor_chance: float) -> VisitorDef:
	var def := ContentFixture.visitor(id, impostor_chance)
	def.patience = 20
	var short := String(id).trim_prefix("visitor.")
	var name := ContentFixture.choice(_id(id, NAME), ContentFixture.line(["%s.name.answer" % short]))
	name.opening = true
	var posture := AllOfDef.new()
	posture.conditions = [
		ContentFixture.fact_count(FactTypes.QUESTION_ASKED, FactCountDef.Comparison.AT_LEAST, 1, {"tone": "welcome"}),
		ContentFixture.fact_count(FactTypes.INVESTIGATED, FactCountDef.Comparison.EXACTLY, 0, {"action": String(LANTERN)}),
	]
	name.condition = posture
	var bye := ContentFixture.choice(_id(id, BYE), null, ChoiceDef.NEUTRAL, ChoiceDef.END, 0)
	var alone := ContentFixture.choice(_id(id, ALONE), ContentFixture.line(["%s.alone.answer" % short], [bye]), ChoiceDef.CONFRONT)
	var is_ok := ContentFixture.choice(
		_id(id, IS_OK), ContentFixture.line(["%s.is_ok.answer.1" % short, "%s.is_ok.answer.2" % short], [alone, name, bye]),
		ChoiceDef.WELCOME
	)
	var who := ContentFixture.choice(_id(id, WHO), ContentFixture.line(["%s.who.answer" % short], [is_ok, alone, name, bye]))
	var hello := ContentFixture.choice(
		_id(id, HELLO), ContentFixture.line(["%s.hello.answer" % short], [who, name, bye]), ChoiceDef.WELCOME, ChoiceDef.SAY, 0
	)
	var silence := ContentFixture.choice(_id(id, SILENCE), null, ChoiceDef.NEUTRAL, ChoiceDef.WAIT)
	var oil := ContentFixture.choice(_id(id, OIL), ContentFixture.line(["%s.oil.thanks" % short]), ChoiceDef.NEUTRAL, ChoiceDef.GIVE_OIL, 0)
	oil.oil = GIVEN
	def.greeting = ContentFixture.line(["%s.greeting" % short], [who, is_ok, alone, hello, silence, bye, oil])
	return def


static func _id(visitor_id: StringName, short: StringName) -> StringName:
	return StringName("choice.%s.%s" % [String(visitor_id).trim_prefix("visitor."), short])


static func _ids(visitor_id: StringName, shorts: Array[StringName]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for short: StringName in shorts:
		ids.append(_id(visitor_id, short))
	return ids
