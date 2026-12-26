# Whoever was turned away and knocks again in a later expedition (card #196; docs/run.md,
# section 8): they say what the player did, and one human in a run may come back copied,
# who does not know of it.
extends GutTest

const SEED := 20261226
const A := &"visitor.a"
const B := &"visitor.b"
const LANTERN := RunRules.LANTERN


func test_a_human_turned_away_may_come_back_an_impostor() -> void:
	var rules := _start(1.0)
	_turn_away(rules, A)
	assert_eq(_nature(rules, A), VisitorInstance.HUMAN)
	_next_expedition(rules)
	_knock(rules)
	assert_eq(rules.visitor_at_door(), A)
	assert_eq(_nature(rules, A), VisitorInstance.IMPOSTOR)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_COPIED, {"visitor": A}), 1)
	assert_gte(rules.state.visitors[A].tells.size(), 1, "with the tells of any impostor")


func test_by_chance_only() -> void:
	var copied := 0
	for offset: int in 60:
		var rules := _start(0.5, [A], SEED + offset)
		_turn_away(rules, A)
		_next_expedition(rules)
		_knock(rules)
		copied += int(_nature(rules, A) == VisitorInstance.IMPOSTOR)
	assert_between(copied, 15, 45)
	var never := _start(0.0)
	_turn_away(never, A)
	_next_expedition(never)
	_knock(never)
	assert_eq(_nature(never, A), VisitorInstance.HUMAN)


func test_at_most_one_in_a_run() -> void:
	var rules := _start(1.0, [A, B])
	_turn_away(rules, A)
	_turn_away(rules, B)
	_next_expedition(rules)
	_knock(rules)
	assert_true(rules.submit(HoldDoor.new(rules.visitor_at_door())))
	_knock(rules)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_COPIED), 1)
	assert_ne(_nature(rules, A), _nature(rules, B))


# Whoever was an impostor all along is one still, with the same tells.
func test_an_impostor_is_not_copied() -> void:
	var rules := _start(1.0)
	rules.state.visitors[A].nature = VisitorInstance.IMPOSTOR
	var tells: Array[StringName] = [&"tell.eye_shine"]
	rules.state.visitors[A].tells = tells
	_turn_away(rules, A)
	_next_expedition(rules)
	_knock(rules)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_COPIED), 0)
	assert_eq(rules.state.visitors[A].tells, tells)
	assert_eq(rules.memory_of(A), "a.refused", "and remembers, as a human does")


func test_whoever_was_never_turned_away_is_not_copied() -> void:
	var rules := _start(1.0)
	_next_expedition(rules)
	_knock(rules)
	assert_eq(_nature(rules, A), VisitorInstance.HUMAN)
	assert_eq(rules.memory_of(A), "")


# The grudge a human bears is the patience already spent, which does not come back.
func test_the_copy_is_as_patient_as_the_first_time() -> void:
	for chance: float in [0.0, 1.0]:
		var rules := _start(chance)
		_stand(rules, A)
		assert_true(rules.submit(Investigate.new(A, LANTERN)))
		rules.state.visitors[A].worn_steps = 7
		assert_true(rules.submit(HoldDoor.new(A)))
		_next_expedition(rules)
		_knock(rules)
		assert_eq(rules.state.visitors[A].patience_spent > 0, chance == 0.0)
		assert_eq(rules.state.visitors[A].worn_steps, 7 if chance == 0.0 else 0)


func test_they_say_what_the_player_did() -> void:
	var held := _start(0.0)
	_turn_away(held, A)
	_next_expedition(held)
	_knock(held)
	assert_eq(held.line_pages(A), ["a.refused", "a.greeting"] as Array[String])
	var ignored := _start(0.0)
	_stand(ignored, A)
	assert_true(ignored.submit(IgnoreVisitor.new(A)))
	_next_expedition(ignored)
	_knock(ignored)
	assert_eq(ignored.memory_of(A), "a.ignored")
	var lit := _start(0.0)
	_stand(lit, A)
	assert_true(lit.submit(Investigate.new(A, LANTERN)))
	assert_true(lit.submit(IgnoreVisitor.new(A)))
	_next_expedition(lit)
	_knock(lit)
	assert_eq(lit.memory_of(A), "a.lantern")
	# Raised now, it is not what they came back with.
	assert_true(held.submit(Investigate.new(A, LANTERN)))
	assert_eq(held.memory_of(A), "a.refused")


# Only the last time counts, not the lantern of the one before.
func test_the_memory_is_of_the_last_time() -> void:
	var rules := _start(0.0)
	_stand(rules, A)
	assert_true(rules.submit(Investigate.new(A, LANTERN)))
	assert_true(rules.submit(HoldDoor.new(A)))
	_next_expedition(rules)
	_turn_away(rules, A)
	_next_expedition(rules)
	_knock(rules)
	assert_eq(rules.memory_of(A), "a.refused")


func test_the_copy_says_nothing_of_it() -> void:
	var rules := _start(1.0)
	_turn_away(rules, A)
	_next_expedition(rules)
	_knock(rules)
	assert_eq(rules.line_pages(A), ["a.greeting"] as Array[String])
	# What is done to the copy, it knows.
	assert_true(rules.submit(HoldDoor.new(A)))
	_next_expedition(rules)
	_knock(rules)
	assert_eq(rules.memory_of(A), "a.refused")


# One who waited and knocks again on the same road saw it all minutes ago.
func test_in_the_same_expedition_there_is_nothing_to_remember() -> void:
	var rules := _start(1.0)
	_turn_away(rules, A)
	_stand(rules, A)
	assert_eq(rules.memory_of(A), "")


# Whoever was let in is not left outside in what they say.
func test_let_in_there_is_nothing_to_hold() -> void:
	var rules := _start(1.0)
	_stand(rules, A)
	assert_true(rules.submit(OpenDoor.new(A)))
	_next_expedition(rules)
	_stand(rules, A)
	assert_eq(rules.memory_of(A), "")


func test_it_is_said_once_and_not_after_each_answer() -> void:
	var rules := _start(0.0)
	_turn_away(rules, A)
	_next_expedition(rules)
	_knock(rules)
	assert_true(rules.submit(Choose.new(A, &"choice.a")))
	assert_eq(rules.line_pages(A), ["a.answer"] as Array[String])


func test_by_the_rope_they_may_be_copied_too() -> void:
	var rules := _start(1.0)
	_turn_away(rules, A)
	_next_expedition(rules)
	assert_true(rules._follow_rope(ContentFixture.STOP))
	assert_eq(_nature(rules, A), VisitorInstance.IMPOSTOR)


# From the crowd of a siege too (card #49), which is not a knock.
func test_called_from_the_crowd_they_may_be_copied_too() -> void:
	var rules := _start(1.0, [A], SEED, true)
	_turn_away(rules, A)
	_next_expedition(rules)
	Ride.take(rules, ContentFixture.GATE_NEAR)
	assert_true(rules.submit(EnterPost.new(RunState.POST_PERISCOPE)))
	assert_true(rules.submit(CallFromCrowd.new(A)))
	assert_eq(_nature(rules, A), VisitorInstance.IMPOSTOR)


# The mania seen on the human is not the copy's, and its missing is a clue.
func test_what_was_seen_on_the_human_is_not_on_the_copy() -> void:
	var rules := _start(1.0)
	_stand(rules, A)
	for tell: StringName in [ContentFixture.NO_BREATH, ContentFixture.EYE_SHINE]:
		rules._see_tell(A, tell)
	assert_eq(rules.seen_tells(A).size(), 2)
	assert_true(rules.submit(HoldDoor.new(A)))
	_next_expedition(rules)
	_knock(rules)
	assert_eq(rules.seen_tells(A), [] as Array[StringName])
	rules._see_tell(A, ContentFixture.EYE_SHINE)
	assert_eq(rules.seen_tells(A), [ContentFixture.EYE_SHINE] as Array[StringName], "its own is seen anew")


# Left behind in the middle of a talk is ignored in the facts, but somebody answered.
func test_whoever_was_talked_with_does_not_say_nobody_answered() -> void:
	var rules := _start(0.0)
	_stand(rules, A)
	assert_true(rules.submit(Choose.new(A, &"choice.a")))
	assert_true(rules.submit(IgnoreVisitor.new(A)))
	_next_expedition(rules)
	_knock(rules)
	assert_eq(rules.memory_of(A), "a.refused")


# Silent, they would sound like a copy, which one not refused never is.
func test_whoever_was_given_something_says_so_and_is_not_copied() -> void:
	var rules := _start(1.0)
	_stand(rules, A)
	assert_true(rules.submit(Investigate.new(A, LANTERN)))
	rules._record(FactTypes.OIL_GIVEN, {"visitor": A, "choice": &"choice.a"})
	rules.state.visitors[A].place = VisitorInstance.AWAY
	_next_expedition(rules)
	_knock(rules)
	assert_eq(_nature(rules, A), VisitorInstance.HUMAN)
	assert_eq(rules.memory_of(A), "a.given")


# One who waits knocks twice in an expedition: they still remember the one before, and
# are not swapped after the player has met them in this one.
func test_a_second_knock_in_the_expedition_changes_nothing() -> void:
	var rules := _start(0.0)
	_turn_away(rules, A)
	_next_expedition(rules)
	_knock(rules)
	assert_true(rules.submit(IgnoreVisitor.new(A)))
	rules._content.balance().copied_chance = 1.0
	rules._come_back(A)
	assert_eq(_nature(rules, A), VisitorInstance.HUMAN)
	assert_eq(rules.memory_of(A), "a.refused")


func test_the_lantern_of_the_first_of_two_knocks_is_remembered() -> void:
	var rules := _start(0.0)
	_stand(rules, A)
	assert_true(rules.submit(Investigate.new(A, LANTERN)))
	assert_true(rules.submit(IgnoreVisitor.new(A)))
	_stand(rules, A)
	assert_true(rules.submit(IgnoreVisitor.new(A)))
	_next_expedition(rules)
	_knock(rules)
	assert_eq(rules.memory_of(A), "a.lantern")


func test_every_visitor_of_the_game_remembers() -> void:
	for visitor: VisitorDef in ContentDB.load_dir().visitors():
		assert_false(visitor.again_keys().has(""), visitor.id)


func test_the_catalog_takes_all_the_memories_or_none() -> void:
	var visitor := ContentFixture.visitor(A)
	visitor.again_lantern_key = "a.lantern"
	var problems := ContentFixture.db([visitor]).errors
	assert_true("\n".join(problems).contains("remembers all four"), "\n".join(problems))


func _start(chance: float, ids: Array[StringName] = [A], run_seed := SEED, besieged := false) -> RunRules:
	var defs := ContentFixture.region_with_stop()
	if besieged:
		(ContentFixture.find(defs, ContentFixture.REGION) as RegionDef).mechanic = SiegeDef.new()
	for id: StringName in ids:
		var visitor := ContentFixture.visitor(id, 0.0)
		visitor.patience = 9
		visitor.again_lantern_key = "a.lantern"
		visitor.again_refused_key = "a.refused"
		visitor.again_ignored_key = "a.ignored"
		visitor.again_given_key = "a.given"
		var free := ContentFixture.choice(&"choice.a", ContentFixture.line(["a.answer"] as Array[String]), ChoiceDef.NEUTRAL, ChoiceDef.SAY, 0)
		visitor.greeting = ContentFixture.line(["a.greeting"] as Array[String], [free] as Array[ChoiceDef])
		defs.append(visitor)
	var content := ContentFixture.db(defs)
	content.balance().copied_chance = chance
	var rules := RunRules.start(content, run_seed)
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	return rules


# At the door by hand, with no knock drawn: how they came is not what is tested.
func _stand(rules: RunRules, id: StringName) -> void:
	rules.state.visitors[id].knock_again()


func _turn_away(rules: RunRules, id: StringName) -> void:
	_stand(rules, id)
	assert_true(rules.submit(HoldDoor.new(id)))


func _next_expedition(rules: RunRules) -> void:
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))


func _knock(rules: RunRules) -> void:
	rules.state.next_knock = rules.state.time_of_day + 1
	assert_true(rules.submit(PassTime.new(1)))


func _nature(rules: RunRules, id: StringName) -> StringName:
	return rules.state.visitors[id].nature
