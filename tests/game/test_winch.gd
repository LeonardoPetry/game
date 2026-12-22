# The rule of the winch on the trial stretch (card #153, game/trial/winch.gd). Left
# out on purpose: whether it is good to play, which only people can say.
extends GutTest

const STEP := 1.0 / 60.0

var _tuning: PursuitTuning
var _winch: Winch


func before_each() -> void:
	_tuning = PursuitTuning.new()
	_winch = Winch.new(_tuning)
	_winch.begin()


func test_held_without_a_pause_the_rope_is_pulled_back() -> void:
	watch_signals(_winch)
	var most := 0.0
	for step: int in 600:
		_winch.step(STEP, true)
		if get_signal_emit_count(_winch, "yanked") > 0:
			break
		most = _winch.progress
	assert_signal_emitted(_winch, "yanked")
	assert_almost_eq(_winch.progress, maxf(most - _tuning.yank_loss, 0.0), 0.01)
	assert_eq(_winch.speed, 0.0)


func test_wound_slowly_it_is_never_heard_and_comes_in_whole() -> void:
	watch_signals(_winch)
	var seconds := _wind(func() -> bool: return _winch.speed < _tuning.quiet_speed - 0.03)
	assert_true(_winch.over())
	assert_signal_not_emitted(_winch, "yanked")
	assert_between(seconds, 12.0, 20.0)


func test_wound_in_bursts_it_comes_in_faster_than_slowly() -> void:
	watch_signals(_winch)
	var calming := [false]
	var seconds := _wind(func() -> bool:
		calming[0] = _winch.strain > 0.75 or (calming[0] and _winch.strain > 0.15)
		return not calming[0]
	)
	assert_true(_winch.over())
	assert_signal_not_emitted(_winch, "yanked")
	assert_between(seconds, 7.0, 12.0)


func test_let_go_the_ratchet_keeps_what_was_wound() -> void:
	for step: int in 90:
		_winch.step(STEP, true)
	for step: int in 60:
		_winch.step(STEP, false)
	var kept := _winch.progress
	assert_gt(kept, 0.0)
	for step: int in 120:
		_winch.step(STEP, false)
	assert_eq(_winch.progress, kept)
	assert_eq(_winch.speed, 0.0)


# How many seconds it takes, held whenever the hand says so.
func _wind(hand: Callable) -> float:
	for step: int in 3600:
		if _winch.over():
			return step * STEP
		_winch.step(STEP, hand.call())
	return INF
