# The rules of the trial of going down at the broken cart (card #216): how the
# Apresentador comes and is held, and how whoever minds the door treats the player.
# They go with the trial when it does.
extends GutTest

const STEP := 0.1
const HERE := Vector2(0.0, 0.0)


func test_he_walks_while_nobody_looks() -> void:
	var him := TrialPursuer.new(Vector2(0.0, -20.0))
	_let(him, 10.0, false)
	assert_almost_eq(him.at.y, -20.0 + 10.0 * TrialPursuer.SPEED, 0.05)


func test_a_look_holds_him() -> void:
	var him := TrialPursuer.new(Vector2(0.0, -20.0))
	_let(him, TrialPursuer.BOWS[0] * 0.8, true)
	assert_true(him.bowing())
	assert_almost_eq(him.at.y, -20.0, 0.001)


func test_staring_does_not_hold_him_for_ever() -> void:
	var him := TrialPursuer.new(Vector2(0.0, -20.0))
	_let(him, TrialPursuer.BOWS[0] + 5.0, true)
	assert_false(him.bowing())
	assert_gt(him.at.y, -20.0)


func test_each_look_holds_him_for_less() -> void:
	var him := TrialPursuer.new(Vector2(0.0, -200.0))
	var held: Array[float] = []
	for look: int in TrialPursuer.BOWS.size() + 2:
		_let(him, TrialPursuer.LOOK_AGAIN + 0.5, false)
		var from := him.at
		var seconds := 0.0
		while him.at == from and seconds < 60.0:
			him.advance(STEP, HERE, true)
			seconds += STEP
		held.append(seconds)
	for index: int in range(1, TrialPursuer.BOWS.size()):
		assert_lt(held[index], held[index - 1])
	assert_gt(held[-1], 1.0, "a look must always hold him for a while")


# Without this, blinking at him held him for ever.
func test_a_quick_second_look_is_the_same_look() -> void:
	var him := TrialPursuer.new(Vector2(0.0, -20.0))
	_let(him, 1.0, true)
	_let(him, TrialPursuer.LOOK_AGAIN * 0.5, false)
	_let(him, 0.5, true)
	assert_eq(him.bows, 1)


func test_he_reaches_only_who_is_near_and_never_while_he_bows() -> void:
	var him := TrialPursuer.new(Vector2(0.0, -TrialPursuer.REACH * 0.9))
	him.advance(STEP, HERE, true)
	assert_false(him.has_reached(HERE), "caught by one who bows")
	_let(him, TrialPursuer.LOOK_AGAIN, false)
	assert_true(him.has_reached(HERE))
	assert_false(him.has_reached(Vector2(0.0, 9.0)))


func test_noise_hurries_him() -> void:
	var quiet := TrialPursuer.new(Vector2(0.0, -20.0))
	var loud := TrialPursuer.new(Vector2(0.0, -20.0))
	for step: int in 50:
		quiet.advance(STEP, HERE, false)
		loud.advance(STEP, HERE, false, true)
	assert_gt(loud.at.y, quiet.at.y)


func test_he_goes_round_what_stands_in_the_way() -> void:
	var him := TrialPursuer.new(Vector2(0.3, -6.0))
	him.solids = [Vector3(0.0, -3.0, 1.0)]
	for step: int in 400:
		him.advance(STEP, HERE, false)
		assert_true(him.at.distance_to(Vector2(0.0, -3.0)) >= 0.99, "inside the crate")
		if him.has_reached(HERE):
			break
	assert_true(him.has_reached(HERE), "stuck behind it")


func test_one_was_let_in_at_once_and_the_other_was_put_through_it() -> void:
	for draw_seed: int in 40:
		var both := _draw(draw_seed)
		assert_eq(both.size(), 2)
		assert_ne(both[0].harsh, both[1].harsh)
		assert_false(both[0].impostor and both[1].impostor)


func test_who_was_let_in_at_once_opens_at_once() -> void:
	var keeper := _keeper(false, false)
	keeper.knock(false)
	assert_eq(_steps_of(keeper), [DoorKeeper.Step.ANSWER, DoorKeeper.Step.OPEN] as Array[DoorKeeper.Step])


func test_who_was_put_through_it_puts_the_player_through_it() -> void:
	var keeper := _keeper(true, false)
	keeper.knock(false)
	assert_eq(_steps_of(keeper), [DoorKeeper.Step.QUESTION, DoorKeeper.Step.LIGHT, DoorKeeper.Step.WAIT, DoorKeeper.Step.OPEN] as Array[DoorKeeper.Step])


func test_a_wrong_answer_costs_a_wait() -> void:
	var keeper := _keeper(true, false)
	keeper.knock(false)
	keeper.answer(1 - mini(keeper.right_answer(), 1))
	assert_eq(keeper.step, DoorKeeper.Step.WAIT)
	keeper.advance(DoorKeeper.WRONG_SECONDS + 0.1, false)
	assert_eq(keeper.step, DoorKeeper.Step.LIGHT, "the light is still asked for")


func test_the_light_has_to_stay_on_the_face() -> void:
	var keeper := _keeper(true, false)
	keeper.knock(false)
	keeper.answer(keeper.right_answer())
	keeper.advance(DoorKeeper.LIGHT_SECONDS * 0.7, true)
	keeper.advance(1.0, false)
	keeper.advance(DoorKeeper.LIGHT_SECONDS * 0.7, true)
	assert_eq(keeper.step, DoorKeeper.Step.LIGHT)
	keeper.advance(DoorKeeper.LIGHT_SECONDS * 0.4, true)
	assert_eq(keeper.step, DoorKeeper.Step.WAIT)


func test_the_impostor_gives_the_sign_before_betraying() -> void:
	var keeper := _keeper(false, true)
	keeper.knock(true)
	assert_does_not_have(_steps_of(keeper), DoorKeeper.Step.PASS, "betrayed with no sign")
	keeper.mind(keeper.sign_after + 0.1)
	assert_true(keeper.light_out)
	keeper.knock(true)
	assert_has(_steps_of(keeper), DoorKeeper.Step.PASS)


func test_a_human_never_puts_the_light_out() -> void:
	var keeper := _keeper(true, false)
	keeper.mind(600.0)
	assert_false(keeper.light_out)


func test_the_betrayal_takes_a_find_or_time() -> void:
	for passes: bool in [true, false]:
		var keeper := _betrayer(true)
		keeper.answer(DoorKeeper.PASS_IT if passes else DoorKeeper.KEEP_IT)
		assert_eq(keeper.takes_find, passes)
		assert_eq(keeper.step, DoorKeeper.Step.OPEN if passes else DoorKeeper.Step.WAIT)
		keeper.advance(DoorKeeper.KEPT_SECONDS + 0.1, false)
		assert_eq(keeper.step, DoorKeeper.Step.OPEN, "the door must always open in the end")


func test_with_nothing_to_take_the_betrayal_takes_time() -> void:
	var keeper := _betrayer(false)
	assert_eq(keeper.step, DoorKeeper.Step.WAIT)
	assert_false(keeper.takes_find)


func _let(him: TrialPursuer, seconds: float, seen: bool) -> void:
	for step: int in roundi(seconds / STEP):
		him.advance(STEP, HERE, seen)


func _draw(draw_seed: int) -> Array[DoorKeeper]:
	var rng := RandomNumberGenerator.new()
	rng.seed = draw_seed
	return DoorKeeper.draw([&"visitor.a", &"visitor.b"], rng)


func _keeper(harsh: bool, impostor: bool) -> DoorKeeper:
	for draw_seed: int in 200:
		for keeper: DoorKeeper in _draw(draw_seed):
			if keeper.harsh == harsh and keeper.impostor == impostor:
				return keeper
	fail_test("no such keeper in 200 draws")
	return null


# At the point of asking for what was found, the light already out.
func _betrayer(with_finds: bool) -> DoorKeeper:
	var keeper := _keeper(false, true)
	keeper.mind(keeper.sign_after + 0.1)
	keeper.knock(with_finds)
	keeper.advance(DoorKeeper.ANSWER_SECONDS + 0.01, false)
	return keeper


# Every step until the door opens, answering right and with the light up.
func _steps_of(keeper: DoorKeeper) -> Array[DoorKeeper.Step]:
	var steps: Array[DoorKeeper.Step] = [keeper.step]
	for turn: int in 2000:
		if keeper.step == DoorKeeper.Step.OPEN:
			break
		if keeper.step == DoorKeeper.Step.QUESTION:
			keeper.answer(keeper.right_answer())
		elif keeper.step == DoorKeeper.Step.PASS:
			keeper.answer(DoorKeeper.PASS_IT)
		else:
			keeper.advance(STEP, true)
		if steps[-1] != keeper.step:
			steps.append(keeper.step)
	return steps
