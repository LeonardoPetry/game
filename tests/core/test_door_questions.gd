# The questions at the door and the opening (card #79; docs/brainstorm.md, "O
# lado individual de cada visitante"): asking offers the visitor's script, each
# question with a hidden tone; the posture of the encounter (tones asked,
# actions taken or avoided) unlocks one more question, with no sign, which costs
# less and records that the visitor opened up.
extends GutTest

const SEED := 20261217
const HUMAN := &"visitor.human"
const IMPOSTOR := &"visitor.impostor"
const PLAIN := &"visitor.plain"
const ASK := ContentFixture.ASK
const LANTERN := ContentFixture.LANTERN
const NO_BREATH := ContentFixture.NO_BREATH
const WHO := &"who"
const IS_OK := &"is_ok"
const ALONE := &"alone"
const NAME := &"name"


func test_asking_offers_the_script_in_order_without_the_opening() -> void:
	var rules := _rules()
	assert_eq(rules.questions_offered(HUMAN), _ids(HUMAN, [WHO, IS_OK, ALONE]))


func test_a_question_asked_is_recorded_with_its_tone_and_leaves_the_list() -> void:
	var rules := _rules()
	assert_true(rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, ALONE))))
	assert_eq(rules.state.facts.count(FactTypes.QUESTION_ASKED, {
		"visitor": HUMAN, "question": _id(HUMAN, ALONE), "tone": QuestionDef.CONFRONT,
	}), 1)
	assert_eq(rules.questions_offered(HUMAN), _ids(HUMAN, [WHO, IS_OK]))
	assert_false(rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, ALONE))), "asked twice")


func test_a_visitor_with_a_script_is_asked_one_of_its_questions() -> void:
	var rules := _rules()
	assert_false(rules.submit(Investigate.new(HUMAN, ASK)), "no question named")
	assert_false(rules.submit(Investigate.new(HUMAN, ASK, _id(IMPOSTOR, WHO))), "another visitor's question")
	assert_false(rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, NAME))), "the opening, still locked")
	assert_false(rules.submit(Investigate.new(HUMAN, LANTERN, _id(HUMAN, WHO))), "an action that asks nothing")
	assert_eq(rules.state.facts.size(), 0)


func test_a_visitor_without_a_script_is_asked_as_before() -> void:
	var rules := _rules()
	assert_eq(rules.questions_offered(PLAIN), [] as Array[StringName])
	assert_false(rules.submit(Investigate.new(PLAIN, ASK, _id(HUMAN, WHO))), "a question they do not have")
	assert_true(rules.submit(Investigate.new(PLAIN, ASK)))
	assert_eq(rules.state.facts.count(FactTypes.QUESTION_ASKED), 0)


func test_the_posture_unlocks_the_opening_at_the_end_of_the_list() -> void:
	var rules := _rules()
	rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, IS_OK)))
	assert_eq(rules.questions_offered(HUMAN), _ids(HUMAN, [WHO, ALONE, NAME]))


func test_the_opening_closes_when_the_posture_breaks() -> void:
	var rules := _rules()
	rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, IS_OK)))
	rules.submit(Investigate.new(HUMAN, LANTERN))
	assert_eq(rules.questions_offered(HUMAN), _ids(HUMAN, [WHO, ALONE]))


func test_another_tone_does_not_unlock_the_opening() -> void:
	var rules := _rules()
	rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, WHO)))
	rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, ALONE)))
	assert_eq(rules.questions_offered(HUMAN), _ids(HUMAN, [IS_OK]))


# The nature never shows in what is offered: the impostor imitates the script.
func test_an_impostor_opens_up_to_the_same_posture() -> void:
	var rules := _rules()
	rules.submit(Investigate.new(IMPOSTOR, ASK, _id(IMPOSTOR, IS_OK)))
	assert_eq(rules.questions_offered(IMPOSTOR), _ids(IMPOSTOR, [WHO, ALONE, NAME]))


func test_asking_the_opening_records_that_the_visitor_opened_up() -> void:
	var rules := _rules()
	rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, IS_OK)))
	assert_eq(rules.state.facts.count(FactTypes.OPENED_UP), 0)
	assert_true(rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, NAME))))
	assert_eq(rules.state.facts.count(FactTypes.OPENED_UP, {"visitor": HUMAN}), 1)
	assert_eq(rules.questions_offered(HUMAN), _ids(HUMAN, [WHO, ALONE]), "not offered again")


func test_the_opening_costs_less_by_the_balance_discount() -> void:
	for discount: int in [0, 1, 2]:
		var rules := _rules(discount)
		rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, IS_OK)))
		assert_eq(rules.action_cost(HUMAN, ASK, _id(HUMAN, WHO)), 1, "discount %d" % discount)
		assert_eq(rules.action_cost(HUMAN, ASK, _id(HUMAN, NAME)), maxi(0, 1 - discount), "discount %d" % discount)


func test_the_opening_discount_comes_off_the_insistence_too() -> void:
	for discount: int in [1, 2]:
		var rules := _rules(discount)
		rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, IS_OK)))
		rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, WHO)))
		rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, ALONE)))
		# Fourth action: price 1, insistence 2 (two past the free actions).
		assert_eq(rules.action_cost(HUMAN, ASK, _id(HUMAN, NAME)), 3 - discount, "discount %d" % discount)
		var spent := rules.state.visitors[HUMAN].patience_spent
		rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, NAME)))
		assert_eq(rules.state.visitors[HUMAN].patience_spent - spent, 3 - discount, "discount %d" % discount)


func test_a_question_is_an_ask_and_reveals_what_asking_reveals() -> void:
	var rules := _rules()
	rules.submit(Investigate.new(IMPOSTOR, ASK, _id(IMPOSTOR, WHO)))
	assert_has(rules.seen_tells(IMPOSTOR), NO_BREATH)


# Each encounter starts over: the questions come back, and the opening needs the
# posture again.
func test_a_new_encounter_offers_the_script_again() -> void:
	var rules := _rules()
	rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, IS_OK)))
	rules.submit(HoldDoor.new(HUMAN))
	Knocks.again(rules)
	assert_eq(rules.questions_offered(HUMAN), _ids(HUMAN, [WHO, IS_OK, ALONE]))


func test_nobody_away_from_the_door_is_offered_questions() -> void:
	var rules := _rules()
	rules.submit(HoldDoor.new(HUMAN))
	assert_eq(rules.questions_offered(HUMAN), [] as Array[StringName])
	assert_eq(rules.questions_offered(&"visitor.nobody"), [] as Array[StringName])


func test_the_last_question_of_the_encounter_is_what_the_visitor_answers() -> void:
	var rules := _rules()
	assert_eq(rules.last_question(HUMAN), &"")
	rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, WHO)))
	rules.submit(Investigate.new(HUMAN, LANTERN))
	assert_eq(rules.last_question(HUMAN), _id(HUMAN, WHO), "the answer stays after another action")
	rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, ALONE)))
	assert_eq(rules.last_question(HUMAN), _id(HUMAN, ALONE))
	rules.submit(HoldDoor.new(HUMAN))
	Knocks.again(rules)
	assert_eq(rules.last_question(HUMAN), &"", "a new encounter")


# REGRESSÃO — review of #79: the walk back from the visitor leaving stopped at
# the question_asked fact recorded after the investigation, so the screen
# forgot which action sent the visitor away (card #74).
func test_a_question_that_spends_the_last_patience_is_what_sent_the_visitor_away() -> void:
	var content := _content()
	content.visitor(HUMAN).patience = 2
	var rules := Knocks.everyone(RunRules.start(content, SEED))
	rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, IS_OK)))
	rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, NAME)))
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.OUTSIDE, "the opening costs nothing here")
	rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, WHO)))
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.AWAY)
	assert_eq(rules.action_that_sent_away(HUMAN), ASK)


# REGRESSÃO — card #86: the question that spent the last patience was answered
# as the visitor went, but last_question looks only at a visitor still knocking,
# so the screen swapped to the next one without the answer ever showing.
func test_the_question_that_sent_the_visitor_away_is_the_one_they_answered_as_they_went() -> void:
	var content := _content()
	content.visitor(HUMAN).patience = 2
	var rules := Knocks.everyone(RunRules.start(content, SEED))
	rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, IS_OK)))
	rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, NAME)))
	assert_eq(rules.question_that_sent_away(HUMAN), &"", "still knocking")
	rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, WHO)))
	assert_eq(rules.question_that_sent_away(HUMAN), _id(HUMAN, WHO))


# The answer of an earlier question of the same encounter is not what they said
# as they went.
func test_an_action_that_asks_nothing_sends_the_visitor_away_with_no_answer() -> void:
	var content := _content()
	content.visitor(HUMAN).patience = 2
	var rules := Knocks.everyone(RunRules.start(content, SEED))
	rules.submit(Investigate.new(HUMAN, ASK, _id(HUMAN, WHO)))
	assert_eq(rules.state.visitors[HUMAN].place, VisitorInstance.OUTSIDE)
	rules.submit(Investigate.new(HUMAN, LANTERN))
	assert_eq(rules.action_that_sent_away(HUMAN), LANTERN)
	assert_eq(rules.question_that_sent_away(HUMAN), &"", "the answer to an earlier question")


func test_the_catalog_finds_a_question_by_id() -> void:
	var content := _content()
	var question := content.question(_id(HUMAN, IS_OK))
	assert_not_null(question)
	assert_eq(question.tone, String(QuestionDef.WELCOME))


func _rules(discount: int = 1) -> RunRules:
	return Knocks.everyone(RunRules.start(_content(discount), SEED))


func _content(discount: int = 1) -> ContentDB:
	var door := ContentFixture.door()
	var balance: BalanceDef = door[4]
	balance.opening_discount = discount
	var defs: Array[Resource] = [_scripted(HUMAN, 0.0), _scripted(IMPOSTOR, 1.0), ContentFixture.visitor(PLAIN, 0.0)]
	defs.append_array(door)
	return ContentFixture.db(defs)


# The mother of docs/visitantes.md in small: she opens up to whoever asks a
# welcome question and does not raise the lantern.
func _scripted(id: StringName, impostor_chance: float) -> VisitorDef:
	var def := ContentFixture.visitor(id, impostor_chance)
	def.patience = 20
	def.questions = [
		ContentFixture.question(_id(id, WHO)),
		ContentFixture.question(_id(id, IS_OK), QuestionDef.WELCOME),
		ContentFixture.question(_id(id, ALONE), QuestionDef.CONFRONT),
	]
	def.opening_question = ContentFixture.question(_id(id, NAME))
	var all_of := AllOfDef.new()
	all_of.conditions = [
		ContentFixture.fact_count(FactTypes.QUESTION_ASKED, FactCountDef.Comparison.AT_LEAST, 1, {"tone": "welcome"}),
		ContentFixture.fact_count(FactTypes.INVESTIGATED, FactCountDef.Comparison.EXACTLY, 0, {"action": String(LANTERN)}),
	]
	def.opening_condition = all_of
	return def


static func _id(visitor_id: StringName, short: StringName) -> StringName:
	return StringName("question.%s.%s" % [String(visitor_id).trim_prefix("visitor."), short])


static func _ids(visitor_id: StringName, shorts: Array[StringName]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for short: StringName in shorts:
		ids.append(_id(visitor_id, short))
	return ids
