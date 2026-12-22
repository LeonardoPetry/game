# The last night (card #50; docs/brainstorm.md, "A última noite"): with every
# expedition spent, each impostor who was let in is gone by the morning and takes
# one human along, and the run takes no other command.
extends GutTest

const SEED := 20261222
const A := &"visitor.a"
const B := &"visitor.b"
const C := &"visitor.c"
const D := &"visitor.d"


func test_the_night_waits_for_the_last_expedition() -> void:
	var rules := _back_with({A: 1.0, B: 0.0})
	rules._content.balance().expeditions = 2
	assert_false(rules.can_spend_last_night(), "an expedition is left")
	assert_false(rules.submit(SpendLastNight.new()))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_false(rules.submit(SpendLastNight.new()), "out in the region")
	assert_false(rules.run_ended())
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_true(rules.can_spend_last_night())
	assert_true(rules.submit(SpendLastNight.new()))
	assert_true(rules.run_ended())
	assert_eq(rules.state.facts.count(FactTypes.RUN_ENDED), 1)


func test_an_impostor_is_revealed_and_takes_a_human() -> void:
	var rules := _back_with({A: 1.0, B: 0.0})
	assert_true(rules.submit(SpendLastNight.new()))
	assert_eq(rules.state.facts.count(FactTypes.IMPOSTOR_REVEALED, {"visitor": A}), 1)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_TAKEN, {"visitor": B, "by": A}), 1)
	assert_eq(rules.at_fire(), [], "both are gone")


func test_with_no_impostor_everybody_stays() -> void:
	var rules := _back_with({A: 0.0, B: 0.0})
	assert_true(rules.submit(SpendLastNight.new()))
	assert_eq(rules.at_fire(), [A, B])
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_TAKEN), 0)


func test_an_impostor_with_no_human_to_take_just_goes() -> void:
	var rules := _back_with({A: 1.0, B: 1.0})
	assert_true(rules.submit(SpendLastNight.new()))
	assert_eq(rules.state.facts.count(FactTypes.IMPOSTOR_REVEALED), 2)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_TAKEN), 0)
	assert_eq(rules.at_fire(), [])


func test_two_impostors_never_take_the_same_human() -> void:
	for run_seed: int in range(SEED, SEED + 20):
		var rules := _back_with({A: 1.0, B: 0.0, C: 1.0, D: 0.0}, run_seed)
		assert_true(rules.submit(SpendLastNight.new()))
		for id: StringName in [B, D]:
			assert_eq(rules.state.facts.count(FactTypes.VISITOR_TAKEN, {"visitor": id}), 1, "%s, seed %d" % [id, run_seed])


func test_who_is_taken_is_drawn_and_replays_with_the_seed() -> void:
	var taken := {}
	for run_seed: int in range(SEED, SEED + 30):
		var left: Array[Array] = []
		for time: int in 2:
			var rules := _back_with({A: 1.0, B: 0.0, C: 0.0}, run_seed)
			assert_true(rules.submit(SpendLastNight.new()))
			left.append(rules.at_fire())
		assert_eq(left[0], left[1], "seed %d" % run_seed)
		taken[left[0]] = true
	assert_eq(taken.size(), 2, "either human may be the one")


# One lost on the road went before the night, and one never let in was never
# there: neither is revealed, and neither can be taken.
func test_only_who_sits_at_the_fire_is_in_the_night() -> void:
	var rules := _back_with({A: 1.0, B: 0.0, C: 1.0, D: 0.0})
	rules.state.visitors[C].place = VisitorInstance.AWAY
	rules.state.visitors[B].place = VisitorInstance.LOST
	assert_true(rules.submit(SpendLastNight.new()))
	assert_eq(rules.state.facts.count(FactTypes.IMPOSTOR_REVEALED, {"visitor": C}), 0)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_TAKEN, {"visitor": D, "by": A}), 1)


func test_the_run_takes_nothing_after_it_ends() -> void:
	var rules := _back_with({A: 0.0})
	assert_true(rules.submit(SpendLastNight.new()))
	var before := var_to_str(rules.state.to_dict())
	for command: Command in [
		SpendLastNight.new(), PassTime.new(10), StartNextDay.new(), ReturnToRefuge.new(),
		ChooseTraveller.new(A, VisitorInstance.INSIDE), PutOutLantern.new(), EnterPost.new(RunState.POST_DOOR),
	]:
		assert_false(rules.submit(command), command.get_script().get_global_name())
	assert_false(rules.can_set_out())
	assert_eq(var_to_str(rules.state.to_dict()), before)


func test_the_morning_tells_each_one_s_fate_with_the_taken_after_who_took_them() -> void:
	var rules := _back_with({A: 0.0, B: 1.0, C: 0.0, D: 0.0})
	rules.state.visitors[D].place = VisitorInstance.LOST
	rules.state.facts.record(FactTypes.VISITOR_FELL, 1, {"visitor": D})
	assert_eq(rules.morning(), [], "the night has not come")
	assert_true(rules.submit(SpendLastNight.new()))
	var taken := A if rules.at_fire() == [C] else C
	var stayed := C if taken == A else A
	assert_eq(rules.morning(), [
		[B, FactTypes.IMPOSTOR_REVEALED], [taken, FactTypes.VISITOR_TAKEN], [stayed, &""], [D, FactTypes.VISITOR_FELL],
	])


func test_an_ended_run_comes_back_from_the_save_ended() -> void:
	var rules := _back_with({A: 1.0, B: 0.0})
	assert_true(rules.submit(SpendLastNight.new()))
	var back := RunSave.from_text(RunSave.to_text(rules.state))
	assert_not_null(back)
	var again := RunRules.new(rules._content, back)
	assert_true(again.run_ended())
	assert_eq(again.morning(), rules.morning())


# Back from the only expedition with these visitors let in, by their chance of
# being an impostor.
func _back_with(chances: Dictionary, run_seed: int = SEED) -> RunRules:
	var defs := ContentFixture.region()
	for id: StringName in chances:
		defs.append(ContentFixture.visitor(id, chances[id]))
	defs.append_array(ContentFixture.door())
	var rules := RunRules.start(ContentFixture.db(defs), run_seed)
	rules._content.balance().expeditions = 1
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_true(rules.submit(ReturnToRefuge.new()))
	for id: StringName in chances:
		rules.state.visitors[id].place = VisitorInstance.INSIDE
	return rules
