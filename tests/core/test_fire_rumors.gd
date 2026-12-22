# What a recruit tells of the others at the refuge's fire (card #130;
# docs/brainstorm.md, "Rumores do refúgio"): only of somebody who may still
# knock, the truth from a human, and a lie about the mania from an impostor.
# Nothing else may tell the two apart: the subject and the matter do not hang on
# the nature of the one who talks.
extends GutTest

const SEED := 20261224
const A := &"visitor.a"
const B := &"visitor.b"
const C := &"visitor.c"
const D := &"visitor.d"

var _content: ContentDB


func test_a_human_tells_the_truth_and_an_impostor_lies_about_the_mania() -> void:
	var rules := _run_with([A])
	_nature(rules, A, VisitorInstance.HUMAN)
	assert_eq(rules.fire_rumor(A), "visitor.b.quirk")
	_nature(rules, A, VisitorInstance.IMPOSTOR)
	assert_eq(rules.fire_rumor(A), "visitor.b.lie")


# If only a human spoke of the sore point, hearing of one would prove them human.
func test_the_matter_never_gives_the_nature_away() -> void:
	var rules := _run_with([A])
	var lies := 0
	for expeditions: int in [1, 2, 3, 4]:
		_nature(rules, A, VisitorInstance.HUMAN)
		var by_human := rules.fire_rumor(A)
		_nature(rules, A, VisitorInstance.IMPOSTOR)
		var by_impostor := rules.fire_rumor(A)
		assert_eq(by_human.get_basename(), by_impostor.get_basename(), "they speak of different people")
		if by_human.ends_with(".sore"):
			assert_eq(by_impostor, by_human, "the sore point tells them apart")
		else:
			assert_eq(by_impostor.get_extension(), "lie")
			lies += 1
		_another_expedition(rules)
	assert_eq(lies, 2, "the matter does not take turns")


# The review of #130: the matter went by the run's expeditions, so an impostor let
# in on the second one had only the sore point to tell, and never lied in a run
# of three.
func test_everyone_starts_with_the_mania_whenever_they_came_in() -> void:
	for expeditions_before: int in [0, 1, 2]:
		var rules := _run_with([])
		for expedition: int in expeditions_before:
			_another_expedition(rules)
		_another_expedition(rules, [A])
		_nature(rules, A, VisitorInstance.IMPOSTOR)
		assert_eq(rules.fire_rumor(A).get_extension(), "lie", "let in after %d more" % expeditions_before)


# It is the talker's nature that bends the rumor, never the subject's.
func test_the_nature_of_whom_it_is_about_changes_nothing() -> void:
	var rules := _run_with([A])
	_nature(rules, A, VisitorInstance.HUMAN)
	var told: Array[String] = []
	for nature: StringName in VisitorInstance.NATURES:
		for id: StringName in [B, C, D]:
			_nature(rules, id, nature)
		told.append(rules.fire_rumor(A))
	assert_eq(told[0], told[1])


func test_only_who_may_still_knock_is_spoken_of() -> void:
	var rules := _run_with([A])
	_nature(rules, A, VisitorInstance.HUMAN)
	rules.state.visitors[B].place = VisitorInstance.LOST
	rules.state.visitors[D].place = VisitorInstance.LOST
	for expeditions: int in 4:
		assert_string_starts_with(rules.fire_rumor(A), "visitor.c.")
		_another_expedition(rules)
	rules.state.visitors[C].place = VisitorInstance.INSIDE
	assert_eq(rules.fire_rumor(A), "", "nobody is left to come")


func test_two_at_the_same_fire_speak_of_different_people() -> void:
	var rules := _run_with([A, B])
	assert_ne(rules.fire_rumor(A).get_basename(), rules.fire_rumor(B).get_basename())


func test_only_who_sits_there_tells_and_only_while_the_carriage_still_leaves() -> void:
	var rules := _run_with([A])
	assert_eq(rules.fire_rumor(C), "", "one who never came in tells a rumor")
	rules.state.region = ContentFixture.REGION
	assert_eq(rules.fire_rumor(A), "", "told on the road")
	rules.state.region = &""
	_content.balance().expeditions = 1
	assert_eq(rules.fire_rumor(A), "", "a tip about a knock that will not come")


func test_whoever_has_no_rumors_written_is_not_spoken_of() -> void:
	var rules := _run_with([A])
	_content.visitor(B).lie_rumor_key = ""
	_nature(rules, A, VisitorInstance.HUMAN)
	assert_string_starts_with(rules.fire_rumor(A), "visitor.c.")


# Asking twice, or loading in between, gives the same rumor: nothing is drawn.
func test_the_rumor_stays_the_same_until_the_next_return() -> void:
	var rules := _run_with([A])
	var told := rules.fire_rumor(A)
	assert_eq(rules.fire_rumor(A), told)
	var loaded := RunRules.new(_content, RunSave.from_text(RunSave.to_text(rules.state)))
	assert_eq(loaded.fire_rumor(A), told)


# Back from the first expedition with these inside, and nobody at the door.
func _run_with(inside: Array[StringName]) -> RunRules:
	var defs := ContentFixture.region()
	for id: StringName in [A, B, C, D]:
		defs.append(ContentFixture.with_rumors(ContentFixture.visitor(id)))
	defs.append_array(ContentFixture.door())
	_content = ContentFixture.db(defs)
	_content.balance().expeditions = 99
	var rules := RunRules.start(_content, SEED)
	for id: StringName in [A, B, C, D]:
		rules.state.visitors[id].place = VisitorInstance.AWAY
	_another_expedition(rules, inside)
	return rules


# Out and back, letting these in on the way.
func _another_expedition(rules: RunRules, let_in: Array[StringName] = []) -> void:
	rules.state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": ContentFixture.REGION})
	for id: StringName in let_in:
		rules.state.facts.record(FactTypes.DOOR_OPENED, 1, {"visitor": id})
		rules.state.visitors[id].place = VisitorInstance.INSIDE
	rules.state.facts.record(FactTypes.REFUGE_RETURNED, 1)


func _nature(rules: RunRules, id: StringName, nature: StringName) -> void:
	rules.state.visitors[id].nature = nature
