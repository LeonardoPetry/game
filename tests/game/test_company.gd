# What fills the quiet of the trial stretch: the passenger who changes unseen (card #202)
# and talks (#205), the carriage that creaks before what comes (#203) and the voice of
# whoever was left out (#204).
# Left out on purpose: whether any of it frightens, which only playing tells.
extends GutTest

const TRIAL := "res://game/trial/trial.tscn"
const TrialScene := preload("res://game/trial/trial.gd")
const Part := TrialScene.Part
const STEP := 0.1
const PASSENGER := TrialScene.PASSENGER

var _saved_content: ContentDB
var _saved_rules: RunRules
var _trial: TrialScene
var _restless: Restless


func before_each() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules
	Game.content = ContentDB.load_dir()
	_trial = (load(TRIAL) as PackedScene).instantiate() as TrialScene
	add_child(_trial)
	_trial._posts.drives_mouse = false
	_trial.set_process(false)
	_trial._scares.on = true
	_restless = _trial._restless
	_restless.allowed = true
	_restless.advance(STEP)


func after_each() -> void:
	_trial.free()
	Game.content = _saved_content
	Game.rules = _saved_rules


func test_the_passenger_never_changes_in_sight() -> void:
	for way: Restless.Way in Restless.Way.values():
		_look_at_bench(true)
		_restless.way = way
		_restless.hurry()
		var seat := _trial._riders.seat_of(PASSENGER)
		_live(5.0)
		assert_false(_restless.on, "way %d" % way)
		assert_eq(_trial._riders.seat_of(PASSENGER), seat)


func test_they_stand_until_seen_and_are_seated_again_once_unseen() -> void:
	_change(Restless.Way.STAND)
	assert_not_null(_restless._figure)
	assert_false(_rider().visible)
	_live(20.0)
	assert_true(_restless.on, "unseen, they wait")
	_look_at_bench(true)
	_live(3.0)
	assert_true(_restless.on, "and do not vanish in sight")
	_look_at_bench(false)
	_live(Restless.UNSEEN_FOR + STEP * 2.0)
	assert_null(_restless._figure)
	assert_true(_rider().visible)


func test_they_do_not_stand_on_top_of_the_player() -> void:
	_trial._walker.global_position = _restless._spot() + Vector3(0.0, 0.0, -0.6)
	_change(Restless.Way.STAND)
	assert_false(_restless.on)


func test_they_stare_and_let_go() -> void:
	_change(Restless.Way.STARE)
	_restless.advance(STEP)
	assert_eq(_rider().watched, _trial._walker.eyes.global_position)
	_restless.undo()
	assert_false(_rider().watched.is_finite())


func test_they_move_to_the_other_end_and_the_seat_left_is_free() -> void:
	var seat := _trial._riders.seat_of(PASSENGER)
	_change(Restless.Way.SEAT)
	var now := _trial._riders.seat_of(PASSENGER)
	assert_ne(now, seat)
	assert_eq(seat.collision_layer, CabinWalker.USABLE)
	assert_eq(now.collision_layer, 0)
	assert_almost_eq(_rider().global_position.x, now.global_position.x, 0.01)


# The scene in which he takes them turns their head itself.
func test_it_leaves_the_rider_alone_while_they_are_taken() -> void:
	_rider().watched = Vector3.ONE
	_trial._taking = true
	_trial._be_with_the_passenger(STEP)
	assert_eq(_rider().watched, Vector3.ONE)
	_trial._taking = false


func test_the_carriage_creaks_and_only_then_it_comes() -> void:
	var came := [false]
	_trial._warn(func() -> void: came[0] = true)
	_trial._be_warned(STEP)
	assert_eq(_trial._omen._creaked, 1)
	assert_true(_trial._carriage.call(&"knock_shaking"), "seen too, for who plays without sound")
	_trial._be_warned(Omen.WARNS - STEP * 2.0)
	assert_false(came[0])
	_trial._be_warned(STEP * 2.0)
	assert_true(came[0])


# In a run played by a script (24/12) it creaked for a spy who came half a minute later,
# for someone was still on the roof.
func test_it_does_not_creak_for_who_cannot_come_yet() -> void:
	_trial.part = Part.ROAD_OUT
	_trial._roof.come(TrialScene.SPY)
	_trial._be_spied_on(100.0)
	assert_false(_trial._omen.busy())
	_trial._roof.call_off()
	_trial._be_spied_on(STEP)
	assert_true(_trial._omen.busy())


# F5 pressed twice (Matheus, 24/12): the second came with no warning at all.
func test_two_at_once_are_each_warned_of() -> void:
	var came := [0]
	for index: int in 2:
		_trial._warn(func() -> void: came[0] += 1)
	assert_eq(came[0], 0)
	_trial._be_warned(Omen.WARNS)
	assert_eq(came[0], 1)
	_trial._be_warned(Omen.WARNS - STEP)
	assert_eq(came[0], 1)
	_trial._be_warned(STEP * 2.0)
	assert_eq(came[0], 2)


func test_without_the_scares_nothing_warns() -> void:
	_trial._scares.on = false
	var came := [false]
	_trial._warn(func() -> void: came[0] = true)
	assert_true(came[0])
	assert_false(_trial._omen.busy())


func test_the_warning_does_not_delay_the_knock() -> void:
	_trial.part = Part.STOP
	_trial._be_at_the_stop(_trial.tuning.knock_after - Omen.WARNS)
	assert_true(_trial._omen.busy())
	assert_false(_trial._knocked)
	_trial._be_at_the_stop(Omen.WARNS)
	assert_true(_trial._knocked)


func test_whoever_was_left_out_calls_on_the_next_road_only() -> void:
	_trial.part = Part.ROAD_OUT
	_call_for(60.0)
	assert_eq(_trial._calls.calls, 0, "nobody was left")
	_trial._on_fact(Fact.new(FactTypes.VISITOR_IGNORED, 0, {"visitor": TrialScene.KNOCKER}))
	_trial.part = Part.STOP
	_call_for(60.0)
	assert_eq(_trial._calls.calls, 0)
	_trial.part = Part.ROAD_OUT
	_call_for(LeftOut.FIRST_AFTER + STEP)
	assert_eq(_trial._calls.calls, 1)
	assert_true((_trial._interface.get_node("JourneyCaption") as Control).visible)
	_call_for(120.0)
	assert_eq(_trial._calls.calls, LeftOut.CALLS)


func test_whoever_he_took_does_not_call() -> void:
	_trial._on_fact(Fact.new(FactTypes.VISITOR_IGNORED, 0, {"visitor": TrialScene.KNOCKER}))
	Game.rules.state.visitors[TrialScene.KNOCKER].place = VisitorInstance.LOST
	_trial.part = Part.ROAD_OUT
	_call_for(60.0)
	assert_eq(_trial._calls.calls, 0)


func test_the_passenger_talks_only_when_all_is_calm() -> void:
	_trial.part = Part.ROAD_OUT
	_trial.pursuer.distance = TrialScene.CALM_FROM - 1.0
	_company_for(30.0)
	assert_false(_trial._said.has("ui.trial.talks_out"), "he is near")
	_trial.pursuer.distance = 80.0
	_trial._scares.startled = 1.0
	_company_for(5.0)
	assert_false(_trial._said.has("ui.trial.talks_out"), "a fright just now")
	_trial._scares.startled = 0.0
	_company_for(TrialScene.CALM_AFTER - 1.0)
	assert_false(_trial._said.has("ui.trial.talks_out"))
	_company_for(2.0)
	assert_true(_trial._said.has("ui.trial.talks_out"))


func _company_for(seconds: float) -> void:
	for step: int in roundi(seconds / STEP):
		_trial._be_with_the_passenger(STEP)


func _call_for(seconds: float) -> void:
	for step: int in roundi(seconds / STEP):
		_trial._be_called(STEP)


func _change(way: Restless.Way) -> void:
	_look_at_bench(false)
	_restless.way = way
	_restless.hurry()
	for step: int in 30:
		if _restless.on or _restless.way != way:
			return
		_restless.advance(STEP)


func _live(seconds: float) -> void:
	for step: int in roundi(seconds / STEP):
		_restless.advance(STEP)


func _rider() -> SeatedRider:
	return _trial._riders.rider_of(PASSENGER)


func _look_at_bench(at_it: bool) -> void:
	_trial._walker.angles = Vector2(-0.1, PI if at_it else 0.0)
	_trial._walker.place_eyes(0.0)
