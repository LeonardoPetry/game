# The Apresentador at the carriage (card #160; docs/run.md, section 4): what waits
# while he does, whom he may be given, the defeat, and the save of all of it.
# When he gets there is in tests/core/test_pursuit_rules.gd, and how the screen
# asks in tests/game/test_point_out.gd.
extends GutTest

const SEED := 20261227
const A := &"visitor.a"
const B := &"visitor.b"
const C := &"visitor.c"
const GATE_NEAR := ContentFixture.GATE_NEAR
const WAIT := 80
const IN := VisitorInstance.INSIDE
const STEP := VisitorInstance.ON_STEP


func test_reaching_the_carriage_stops_the_run_and_waits() -> void:
	var rules := _reached({A: IN})
	assert_true(rules.ringmaster_waits())
	assert_eq(rules.ringmaster_patience(), 1.0)
	assert_eq(_count(rules, FactTypes.RINGMASTER_REACHED), 1)
	assert_eq(_count(rules, FactTypes.RINGMASTER_TOOK), 0)
	rules.submit(PassTime.new(WAIT / 2))
	assert_almost_eq(rules.ringmaster_patience(), 0.5, 0.001)
	assert_eq(_count(rules, FactTypes.RINGMASTER_REACHED), 1, "he reaches once")


# Whoever rides inside or on the step, and nobody else.
func test_only_who_rides_is_within_his_reach() -> void:
	var rules := _reached({A: STEP, B: IN, C: ChooseTraveller.STAYS})
	assert_eq(rules.within_his_reach(), [B, A] as Array[StringName])
	rules = _out({A: IN, B: IN})
	rules.state.visitors[C].knock_again()
	rules.state.visitors[B].place = VisitorInstance.LOST
	assert_eq(rules.within_his_reach(), [A] as Array[StringName])


func test_he_takes_who_is_pointed_and_rests() -> void:
	for place: StringName in [IN, STEP]:
		var rules := _reached({A: place, B: IN})
		watch_signals(rules)
		assert_true(rules.submit(PointOut.new(A)))
		assert_signal_emit_count(rules, "state_changed", 1)
		assert_eq(rules.state.visitors[A].place, VisitorInstance.LOST)
		assert_eq(rules.state.facts.count(FactTypes.RINGMASTER_TOOK, {"visitor": A, "place": place}), 1)
		assert_false(rules.ringmaster_waits())
		assert_eq(rules.ringmaster_patience(), 0.0)
		assert_eq(rules.state.pursuit.phase, Pursuit.RESTING)
		assert_between(rules.state.pursuit.left, 300, 450)
		assert_eq(rules.within_his_reach(), [B] as Array[StringName])
		assert_false(rules.submit(PointOut.new(B)), "the same press gave two")
		assert_false(rules.run_ended())
		assert_true(rules.submit(ReturnToRefuge.new()))
		assert_eq(rules.at_fire(), [B] as Array[StringName])
		assert_false(rules.can_choose_traveller(A, IN))


func test_who_cannot_go_is_refused_and_changes_nothing() -> void:
	var rules := _reached({A: IN, C: ChooseTraveller.STAYS})
	rules.state.visitors[B].knock_again()
	var before := var_to_str(rules.state.to_dict())
	for id: StringName in [B, C, &"visitor.nobody", &""]:
		assert_false(rules.submit(PointOut.new(id)), id)
	assert_eq(var_to_str(rules.state.to_dict()), before)
	assert_false(_out({A: IN}).submit(PointOut.new(A)), "he is not here")


func test_with_nobody_to_give_he_takes_the_player_at_once() -> void:
	for riders: Dictionary in [{}, {A: ChooseTraveller.STAYS}]:
		var rules := _out(riders)
		rules.state.visitors[C].knock_again()
		rules.state.pursuit.come(5)
		watch_signals(rules)
		rules.submit(PassTime.new(200))
		assert_signal_emit_count(rules, "state_changed", 1)
		_assert_player_taken(rules)
		assert_eq(rules.state.time_of_day, 5, "the time went on past the end")


# The last step is still the player's; the next one is not. Whichever command
# comes first in that step settles it.
func test_the_player_may_point_until_the_very_last_step() -> void:
	var rules := _reached({A: IN})
	rules.submit(PassTime.new(WAIT - 1))
	assert_true(rules.submit(PointOut.new(A)))
	assert_false(rules.run_ended())
	rules = _reached({A: IN})
	rules.submit(PassTime.new(WAIT - 1))
	assert_false(rules.run_ended())
	rules.submit(PassTime.new(1))
	_assert_player_taken(rules)
	assert_false(rules.submit(PointOut.new(A)))
	assert_eq(rules.state.visitors[A].place, IN, "taking the player took someone else too")


func test_a_defeat_shows_no_morning_and_takes_no_command() -> void:
	var rules := _reached({A: IN})
	assert_eq(rules.ending(), &"")
	rules.submit(PassTime.new(WAIT))
	assert_eq(rules.morning(), [], "that page tells natures")
	var before := var_to_str(rules.state.to_dict())
	for command: Command in [PassTime.new(1), LeavePost.new(), ReturnToRefuge.new(), TravelRoad.new(GATE_NEAR)]:
		assert_false(rules.submit(command))
	assert_eq(var_to_str(rules.state.to_dict()), before)


# Everything else holds: the clock, the oil, who knocks, the lightning, the road.
func test_the_rest_of_the_run_stands_still_while_he_waits() -> void:
	var rules := _reached({A: IN})
	rules.state.visitors[B].knock_again()
	rules.state.next_lightning = rules.state.time_of_day + 3
	var before := rules.state.to_dict()
	rules.submit(PassTime.new(WAIT - 1))
	before["pursuit"]["left"] = 1
	assert_eq_deep(rules.state.to_dict(), before)
	for command: Command in [
		TravelRoad.new(GATE_NEAR), ReturnToRefuge.new(), StartNextDay.new(), OpenDoor.new(B), LetClimb.new(B),
		IgnoreVisitor.new(B), HoldDoor.new(B, 99), PutOutLantern.new(), CoverWindow.new(), EnterPost.new(RunState.POST_WINDOW),
	]:
		assert_false(rules.submit(command), command.get_script().get_global_name())
	assert_eq_deep(rules.state.to_dict(), before)


func test_the_player_may_put_away_what_they_were_at() -> void:
	var rules := _out({A: IN})
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(WatchRoad.new())
	rules.state.pursuit.come(1)
	rules.submit(PassTime.new(1))
	assert_true(rules.submit(StopWatchingRoad.new()))
	assert_true(rules.submit(LeavePost.new()))
	assert_eq(rules.state.post, RunState.WALKING)


# Who knocks waits as they were, and is answered once he is gone.
func test_who_is_at_the_door_is_still_there_afterwards() -> void:
	var rules := _out({A: IN, C: IN})
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.state.visitors[B].knock_again()
	assert_false(rules.has_room(IN))
	rules.state.pursuit.come(1)
	rules.submit(PassTime.new(1))
	assert_eq(rules.visitor_at_door(), B)
	rules.submit(PointOut.new(A))
	assert_eq(rules.visitor_at_door(), B)
	assert_true(rules.has_room(IN), "the empty place is not offered")
	assert_true(rules.submit(OpenDoor.new(B)))


func test_the_held_rope_is_still_held_afterwards() -> void:
	var rules := _out({A: IN})
	Ride.take(rules, GATE_NEAR)
	rules.state.facts.record(FactTypes.HOOK_HELD, 1, {"stop": rules.current_stop(), "find": ContentFixture.FIND_DARK, "by": RunRules.SNAG})
	rules.state.pursuit.come(1)
	rules.submit(PassTime.new(1))
	assert_false(rules.submit(InsistHook.new(1.0)))
	assert_false(rules.submit(ReleaseHook.new()))
	assert_eq(rules.held_by(), RunRules.SNAG)
	rules.submit(PointOut.new(A))
	assert_eq(rules.held_by(), RunRules.SNAG)
	assert_true(rules.submit(ReleaseHook.new()))


func test_he_comes_again_for_the_next_one_and_then_for_the_player() -> void:
	var rules := _reached({A: IN, B: STEP})
	for id: StringName in [A, B]:
		assert_true(rules.submit(PointOut.new(id)))
		rules.submit(PassTime.new(rules.state.pursuit.left))
		assert_eq(rules.state.pursuit.phase, Pursuit.COMING)
		rules.submit(PassTime.new(rules.state.pursuit.distance))
	_assert_player_taken(rules)
	assert_eq(_count(rules, FactTypes.RINGMASTER_TOOK), 2)


# One long step stops where many short ones do, with a road ending in the instant
# he gets there, and the player taken in the middle of it.
func test_one_long_step_ends_as_many_short_ones() -> void:
	for riders: Dictionary in [{A: IN}, {}]:
		var long := _out(riders)
		var short := _out(riders)
		for rules: RunRules in [long, short]:
			rules.submit(TravelRoad.new(GATE_NEAR))
			rules.state.pursuit.come(rules.state.road_left)
		long.submit(PassTime.new(1000))
		for step: int in 1000:
			short.submit(PassTime.new(1))
		assert_eq_deep(long.state.to_dict(), short.state.to_dict())
		_assert_player_taken(long)
		assert_true(long.on_road())
		assert_not_null(RunSave.from_text(RunSave.to_text(long.state)), "the end was lost with the save")


# Closed in the middle of the choice, the run opens on it: the same one is taken,
# once, and nobody is back by opening again.
func test_a_run_saved_while_he_waits_goes_on_the_same() -> void:
	var played := _out({A: IN, B: STEP})
	played.submit(TravelRoad.new(GATE_NEAR))
	played.state.pursuit.come(played.state.road_left)
	Ride.arrive(played)
	played.submit(PassTime.new(30))
	var back := RunSave.from_text(RunSave.to_text(played.state))
	assert_not_null(back)
	if back == null:
		return
	var loaded := RunRules.new(played._content, back)
	assert_true(loaded.ringmaster_waits())
	assert_eq(loaded.ringmaster_patience(), played.ringmaster_patience())
	for rules: RunRules in [played, loaded]:
		assert_true(rules.submit(PointOut.new(B)))
		assert_eq(rules.carriage_node(), ContentFixture.NEAR)
	assert_eq_deep(loaded.state.to_dict(), played.state.to_dict())
	var again := RunRules.new(played._content, RunSave.from_text(RunSave.to_text(loaded.state)))
	assert_eq(again.state.visitors[B].place, VisitorInstance.LOST)
	assert_false(again.submit(PointOut.new(B)))


func test_the_morning_counts_who_he_took_among_the_lost() -> void:
	var rules := _reached({A: IN, B: IN})
	rules.submit(PointOut.new(A))
	rules.submit(ReturnToRefuge.new())
	assert_true(rules.submit(SpendLastNight.new()))
	assert_eq(rules.ending(), FactTypes.LAST_NIGHT)
	assert_eq(rules.morning(), [[B, &""], [A, FactTypes.RINGMASTER_TOOK]])


func _assert_player_taken(rules: RunRules) -> void:
	assert_true(rules.run_ended())
	assert_false(rules.ringmaster_waits())
	assert_eq(rules.ending(), FactTypes.PLAYER_TAKEN)
	assert_eq(_count(rules, FactTypes.RUN_ENDED), 1)


func _count(rules: RunRules, type: StringName) -> int:
	return rules.state.facts.count(type)


# In the second expedition, the last one, with these riding where told.
func _out(riders: Dictionary) -> RunRules:
	var defs := ContentFixture.region_with_stop()
	for id: StringName in [A, B, C]:
		defs.append(ContentFixture.visitor(id, 0.0))
	var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
	balance.pursuit_start_seconds = 92.0
	balance.pursuit_taking_seconds = WAIT / 10.0
	balance.expeditions = 2
	balance.inside_room = 2
	var rules := RunRules.start(ContentFixture.db(defs), SEED)
	rules.state.facts.record(FactTypes.VISITOR_KNOCKED, 1, {"visitor": A})
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.submit(ReturnToRefuge.new())
	for id: StringName in riders:
		rules.state.visitors[id].place = IN
		# At the fire they stay unless chosen.
		if riders[id] != ChooseTraveller.STAYS:
			assert_true(rules.submit(ChooseTraveller.new(id, riders[id])))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	rules.state.next_lightning = RunState.NO_LIGHTNING
	rules.state.time_of_day = 0
	return rules


func _reached(riders: Dictionary) -> RunRules:
	var rules := _out(riders)
	rules.state.pursuit.come(1)
	rules.submit(PassTime.new(1))
	return rules
