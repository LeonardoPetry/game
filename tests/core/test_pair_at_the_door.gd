# Two who knock together (card #196; docs/run.md, section 8): one at the gap and the other
# beside, one patience for the two, each against the other, and only one let in.
extends GutTest

const SEED := 20261227
const A := &"visitor.a"
const B := &"visitor.b"
const C := &"visitor.c"
const LANTERN := RunRules.LANTERN


func test_from_the_second_expedition_a_knock_may_bring_two() -> void:
	var rules := _start({A: 0.0, B: 0.0, C: 0.0})
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	rules._knock()
	assert_eq(rules.visitor_beside(), &"", "in the first the player still learns the door")
	assert_true(rules.submit(HoldDoor.new(rules.visitor_at_door())))
	_next_expedition(rules)
	rules._knock()
	assert_ne(rules.visitor_at_door(), &"")
	assert_ne(rules.visitor_beside(), &"")
	assert_ne(rules.visitor_at_door(), rules.visitor_beside())
	assert_eq(rules.state.facts.count(FactTypes.PAIR_KNOCKED, {"visitor": rules.visitor_at_door(), "beside": rules.visitor_beside()}), 1)
	assert_true(rules.submit(HoldDoor.new(rules.visitor_at_door())))
	_next_expedition(rules)
	rules._knock()
	assert_eq(rules.visitor_beside(), &"", "once in a run")


func test_by_chance_and_not_with_the_bench_full() -> void:
	var never := _start({A: 0.0, B: 0.0}, 0.0)
	_second_expedition(never)
	never._knock()
	assert_eq(never.visitor_beside(), &"")
	var full := _start({A: 0.0, B: 0.0})
	full._content.balance().inside_room = 0
	_second_expedition(full)
	full._knock()
	assert_eq(full.visitor_beside(), &"")


# Two impostors never come together; a human and an impostor may, and so may two humans.
func test_never_two_impostors() -> void:
	var impostors := _start({A: 1.0, B: 1.0})
	_second_expedition(impostors)
	impostors._knock()
	assert_ne(impostors.visitor_at_door(), &"")
	assert_eq(impostors.visitor_beside(), &"")
	var natures := {}
	for run_seed: int in range(SEED, SEED + 20):
		var rules := _start({A: 1.0, B: 0.0, C: 0.0}, 1.0, run_seed)
		_second_expedition(rules)
		rules._knock()
		natures[[_nature(rules, rules.visitor_at_door()), _nature(rules, rules.visitor_beside())]] = true
	assert_eq(natures.size(), 3, "either may be the impostor, or neither: %s" % [natures.keys()])


func test_the_player_turns_from_one_to_the_other() -> void:
	var rules := _pair()
	assert_false(rules.submit(TurnTo.new(A)), "at the gap already")
	assert_false(rules.submit(TurnTo.new(C)))
	assert_false(rules.submit(Investigate.new(B, LANTERN)), "not answered from the side")
	assert_false(rules.submit(OpenDoor.new(B)))
	assert_true(rules.submit(TurnTo.new(B)))
	assert_eq([rules.visitor_at_door(), rules.visitor_beside()], [B, A])
	assert_eq(rules.encounter_end(A), &"", "nobody is gone")
	assert_true(rules.submit(Investigate.new(B, LANTERN)))


# Turned away another day and beside now, the end of that day is not theirs again: the door
# would play them leaving.
func test_the_one_beside_is_not_seen_leaving_as_another_day() -> void:
	var rules := _start({A: 0.0, B: 0.0}, 0.0)
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	rules.state.visitors[A].knock_again()
	assert_true(rules.submit(HoldDoor.new(A)))
	_next_expedition(rules)
	rules.state.visitors[A].knock_again()
	rules.state.visitors[B].place = VisitorInstance.BESIDE
	assert_true(rules.submit(TurnTo.new(B)))
	assert_eq(rules.encounter_end(A), &"")


# What was asked of one is still theirs when the player turns back.
func test_turning_back_the_encounter_goes_on() -> void:
	var rules := _pair()
	assert_true(rules.submit(Investigate.new(A, LANTERN)))
	assert_true(rules.submit(TurnTo.new(B)))
	assert_false(rules.investigated_this_encounter(B, LANTERN))
	assert_true(rules.submit(TurnTo.new(A)))
	assert_true(rules.investigated_this_encounter(A, LANTERN))


func test_whoever_is_not_answered_is_left_out() -> void:
	for answer: GDScript in [OpenDoor, LetClimb, HoldDoor]:
		var rules := _pair()
		assert_true(rules.submit(answer.new(A) as Command))
		assert_eq(rules.visitor_at_door(), &"")
		assert_eq(rules.visitor_beside(), &"")
		assert_eq(rules.state.visitors[B].place, VisitorInstance.AWAY)
		assert_eq(rules.state.facts.count(FactTypes.LEFT_OUT, {"visitor": B}), 1)
		assert_false(rules._can_knock().has(B), "not again in this expedition")


func test_out_of_patience_or_left_behind_both_go() -> void:
	for nature: StringName in VisitorInstance.NATURES:
		var rules := _pair()
		rules.state.visitors[A].nature = nature
		rules._send_away(rules.state.visitors[A])
		assert_eq(rules.state.facts.count(FactTypes.LEFT_OUT, {"visitor": B}), 1, nature)
	var behind := _pair()
	Ride.take(behind, ContentFixture.GATE_NEAR)
	assert_eq(behind.state.facts.count(FactTypes.VISITOR_IGNORED, {"visitor": A}), 1)
	assert_eq(behind.state.facts.count(FactTypes.VISITOR_IGNORED, {"visitor": B}), 1)


# They saw it, and say so another day (memory_of).
func test_whoever_was_left_out_remembers() -> void:
	var rules := _pair()
	rules._content.visitor(B).again_refused_key = "b.refused"
	assert_true(rules.submit(OpenDoor.new(A)))
	_next_expedition(rules)
	rules.state.visitors[B].knock_again()
	assert_eq(rules.memory_of(B), "b.refused")


# REGRESSÃO — review of #196: with nobody answering, the one beside told of a refusal.
func test_with_neither_answered_both_remember_the_silence() -> void:
	var rules := _pair()
	rules._content.visitor(B).again_refused_key = "b.refused"
	rules._content.visitor(B).again_ignored_key = "b.ignored"
	assert_true(rules.submit(IgnoreVisitor.new(A)))
	assert_eq(rules.visitor_beside(), &"")
	assert_false(rules._can_knock().has(B), "not again in this expedition")
	_next_expedition(rules)
	rules.state.visitors[B].knock_again()
	assert_eq(rules.memory_of(B), "b.ignored")


func test_the_patience_is_one_for_the_two() -> void:
	for pace: float in [0.0, 10.0]:
		var rules := _pair(pace)
		assert_true(rules.submit(Investigate.new(A, LANTERN)))
		assert_gt(_spent(rules, A), 0.0)
		assert_almost_eq(_spent(rules, B), _spent(rules, A), 0.001)
	var points := _pair()
	points._content.visitor(B).patience = 2
	points._take_action(A, LANTERN, 3)
	assert_eq(points.state.visitors[B].patience_spent, 1, "with no time to count, the last point stays")


# REGRESSÃO — review of #196: worn to the last tenth of a second beside, an impostor forced
# the door as the player turned to them. What N needs stays, as it does away from the door.
func test_the_one_beside_keeps_the_time_to_be_judged() -> void:
	var rules := _pair(30.0)
	var def := rules._content.visitor(B)
	var kept := rules._reserve_steps(def, 0) + 1
	assert_true(rules.submit(EnterPost.new(RunState.POST_DOOR)))
	rules._take_action(A, LANTERN, 8)
	assert_true(rules.submit(TurnTo.new(B)))
	assert_eq(def.patience * 300 - rules.state.visitors[B].worn_steps, kept)
	rules.submit(PassTime.new(kept - 1))
	assert_eq(rules.visitor_at_door(), B)


func test_the_time_wears_the_two() -> void:
	var rules := _pair(10.0)
	assert_true(rules.submit(EnterPost.new(RunState.POST_DOOR)))
	rules.submit(PassTime.new(50))
	assert_eq(rules.state.visitors[A].worn_steps, 50)
	assert_eq(rules.state.visitors[B].worn_steps, 50)
	assert_true(rules.submit(LeavePost.new()))
	rules.submit(PassTime.new(100000))
	var def := rules._content.visitor(B)
	assert_lte(rules.state.visitors[B].worn_steps, def.patience * 100 - rules._reserve_steps(def, 0) - 1, "what N needs stays")


# A human tells the true mania and an impostor who means it another one: as the rumors do.
func test_each_speaks_against_the_other() -> void:
	var rules := _pair()
	assert_eq(rules.line_pages(A), ["a.greeting", RunRules.ACCUSES_KEY, "beside.b"] as Array[String])
	rules.state.visitors[A].nature = VisitorInstance.IMPOSTOR
	assert_eq(rules.line_pages(A)[1], RunRules.ACCUSES_KEY)
	assert_ne(rules.line_pages(A)[2], "beside.b")
	assert_true(rules.submit(TurnTo.new(B)))
	assert_eq(rules.line_pages(B), ["b.greeting", RunRules.ACCUSES_KEY, "beside.a"] as Array[String])
	assert_true(rules.submit(HoldDoor.new(B)))
	_next_expedition(rules)
	rules.state.visitors[A].knock_again()
	assert_eq(rules.line_pages(A), ["a.greeting"] as Array[String], "alone, of nobody")


func test_a_run_saved_with_the_two_comes_back_with_them() -> void:
	var rules := _pair()
	var back := RunSave.from_text(RunSave.to_text(rules.state))
	assert_not_null(back)
	var loaded := RunRules.new(rules._content, back)
	assert_eq([loaded.visitor_at_door(), loaded.visitor_beside()], [A, B])
	# The one at the gap gone from the catalog, the other comes to it.
	back = RunSave.from_text(RunSave.to_text(rules.state))
	back.visitors.erase(A)
	loaded = RunRules.new(rules._content, back)
	assert_eq([loaded.visitor_at_door(), loaded.visitor_beside()], [B, &""])
	# And the one beside gone, the other knocks alone.
	back = RunSave.from_text(RunSave.to_text(rules.state))
	back.visitors[&"visitor.gone"] = back.visitors[B]
	back.visitors.erase(B)
	loaded = RunRules.new(rules._content, back)
	assert_eq([loaded.visitor_at_door(), loaded.visitor_beside()], [A, &""])
	assert_eq(loaded.line_pages(A), ["a.greeting"] as Array[String])


func _start(chances: Dictionary, pair_chance := 1.0, run_seed := SEED, pace := 0.0) -> RunRules:
	var defs := ContentFixture.region()
	for id: StringName in chances:
		var letter := String(id).get_extension()
		var visitor := ContentFixture.visitor(id, chances[id])
		visitor.patience = 9
		visitor.seconds_per_patience = pace
		visitor.greeting = ContentFixture.line(["%s.greeting" % letter] as Array[String])
		var quirk := ContentFixture.tell(StringName("tell.of_%s" % letter), [])
		quirk.told_key = "told.%s" % letter
		quirk.beside_key = "beside.%s" % letter
		visitor.quirks = [quirk] as Array[TellDef]
		defs.append(visitor)
	defs.append_array(ContentFixture.door())
	var content := ContentFixture.db(defs)
	content.balance().pair_chance = pair_chance
	return RunRules.start(content, run_seed)


# A at the gap and B beside, with nothing drawn.
func _pair(pace := 0.0) -> RunRules:
	var rules := _start({A: 0.0, B: 0.0}, 0.0, SEED, pace)
	_second_expedition(rules)
	rules.state.visitors[A].knock_again()
	rules.state.visitors[B].knock_again()
	rules.state.visitors[B].place = VisitorInstance.BESIDE
	return rules


func _second_expedition(rules: RunRules) -> void:
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	_next_expedition(rules)


func _next_expedition(rules: RunRules) -> void:
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))


func _nature(rules: RunRules, id: StringName) -> StringName:
	return rules.state.visitors[id].nature if id != &"" else &""


# In points of patience, whatever it is counted in.
func _spent(rules: RunRules, id: StringName) -> float:
	var visitor := rules.state.visitors[id]
	var per_point := RunRules._steps_per_point(rules._content.visitor(id))
	return visitor.patience_spent + (float(visitor.worn_steps) / per_point if per_point > 0 else 0.0)
