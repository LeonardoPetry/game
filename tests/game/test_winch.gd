# The winch that brings the hook's rope in (card #214): what bursts and a held button
# do to it, with no scene and with the game's own numbers.
# Left out on purpose: what the noise and the pull cost (tests/core/test_hook_rules.gd)
# and how it shows (test_hook_scene.gd).
extends GutTest

const FRAME := 1.0 / 60.0

var _numbers: BalanceDef
var _winch: Winch


func before_all() -> void:
	_numbers = ContentDB.load_dir().balance()


func before_each() -> void:
	_winch = Winch.new()
	watch_signals(_winch)


func test_only_holding_the_button_ends_with_the_rope_pulled_back() -> void:
	var before := 0.0
	while get_signal_emit_count(_winch, "yanked") == 0 and not _winch.over():
		before = _winch.progress
		_winch.step(FRAME, true, _numbers)
	assert_signal_emitted(_winch, "yanked")
	assert_almost_eq(_winch.progress, before - _numbers.winch_yank_loss, 0.01)
	assert_eq(_winch.speed, 0.0, "the crank goes on by itself")
	assert_eq(_winch.strain, 0.0)


func test_letting_go_keeps_what_was_won() -> void:
	_hold(1.0, true)
	_hold(1.0, false)
	var won := _winch.progress
	assert_gt(won, 0.0)
	_hold(10.0, false)
	assert_almost_eq(_winch.progress, won, 0.0001)
	assert_eq(_winch.strain, 0.0, "the rope did not calm")


# Three ways to wind it all in: silent, in longer bursts, and greedy. The faster ones
# are heard, and the greedy one is pulled back: the choice the card is about.
func test_haste_is_heard_and_care_is_slow() -> void:
	var silent := _all_in(0.5, 0.2)
	var bold := _all_in(1.6, 0.4)
	assert_eq(silent["noise"], 0.0)
	assert_eq(silent["yanks"], 0)
	assert_gt(bold["noise"], 1.0)
	assert_eq(bold["yanks"], 0)
	assert_lt(bold["seconds"], silent["seconds"] * 0.75, "haste wins nothing: %s against %s" % [bold, silent])
	var greedy := _all_in(5.0, 0.4)
	assert_gt(greedy["yanks"], 0)
	assert_gt(greedy["seconds"], bold["seconds"])


func test_a_long_frame_does_not_pull_the_rope_back_by_itself() -> void:
	_hold(1.0, true)
	_winch.step(30.0, true, _numbers)
	assert_signal_not_emitted(_winch, "yanked")
	assert_false(_winch.over())


# The crank goes back with the rope.
func test_the_crank_turns_with_the_rope() -> void:
	assert_eq(_winch.angle(), 0.0)
	_winch.progress = 1.0
	assert_almost_eq(_winch.angle(), Winch.TURNS * TAU, 0.0001)
	_winch.begin()
	assert_eq(_winch.angle(), 0.0)


func _hold(seconds: float, held: bool) -> void:
	for frame: int in roundi(seconds / FRAME):
		_winch.step(FRAME, held, _numbers)


func _all_in(held_for: float, eased_for: float) -> Dictionary:
	_winch = Winch.new()
	watch_signals(_winch)
	var seconds := 0.0
	var noise := 0.0
	while not _winch.over() and seconds < 120.0:
		_winch.step(FRAME, fmod(seconds, held_for + eased_for) < held_for, _numbers)
		noise += _winch.noise(_numbers) * FRAME
		seconds += FRAME
	return {"seconds": seconds, "noise": noise, "yanks": get_signal_emit_count(_winch, "yanked")}
