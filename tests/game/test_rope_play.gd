# How the screen measures the hook's rope (card #56): a steady hand against
# debris and one that reads the pulls of something alive pass the bar of the
# core, and whoever only holds the button, or does nothing, does not. The bar is
# the one in content/, so tuning either side runs against this.
# Left out on purpose: how the rope looks, checked by eye in captures.
extends GutTest

const FRAME := 1.0 / 60.0
## How long the player below takes to answer what the rope does, in seconds.
const REACTION := 0.2


func test_playing_the_rope_well_wins_from_debris_and_from_something_alive() -> void:
	for alive: bool in [false, true]:
		assert_gte(_reading(alive).quality(), _bar(), "alive: %s" % alive)


func test_only_holding_the_button_snaps_the_rope() -> void:
	for alive: bool in [false, true]:
		var play := RopePlay.new(alive)
		while not play.over():
			play.step(FRAME, true)
		assert_true(play.broke())
		assert_eq(play.quality(), 0.0)
		assert_lt(play.played, RopePlay.SECONDS)


func test_pulling_once_and_giving_up_loses() -> void:
	for alive: bool in [false, true]:
		var play := RopePlay.new(alive)
		play.step(FRAME, true)
		while not play.over():
			play.step(FRAME, false)
		assert_lt(play.quality(), _bar(), "alive: %s" % alive)


# The rhythm that beats debris, deaf to the pulls: reading the rope is what wins.
func test_the_rhythm_for_debris_loses_to_something_alive() -> void:
	var debris := _tapping(false)
	assert_gte(debris.quality(), _bar())
	assert_lt(_tapping(true).quality(), _bar())


# The player may watch the rope for as long as they want before insisting.
func test_nothing_counts_until_the_first_pull() -> void:
	var play := RopePlay.new(true)
	for frame: int in 600:
		play.step(FRAME, false)
	assert_false(play.over())
	assert_eq(play.played, 0.0)
	assert_eq(play.quality(), 0.0)


func test_only_something_alive_pulls() -> void:
	var pulled := {false: 0, true: 0}
	for alive: bool in pulled:
		var play := RopePlay.new(alive)
		for frame: int in 300:
			play.step(FRAME, false)
			pulled[alive] += 1 if play.surging() else 0
	assert_eq(pulled[false], 0)
	assert_gt(pulled[true], 0)


func test_a_long_frame_does_not_snap_the_rope_by_itself() -> void:
	var play := RopePlay.new(false)
	play.step(5.0, true)
	assert_false(play.over())


# Pulls while the rope has room and eases when it is tight or pulled at, each
# seen a reaction late.
func _reading(alive: bool) -> RopePlay:
	var play := RopePlay.new(alive)
	var wanted: Array[bool] = []
	var late := roundi(REACTION / FRAME)
	while not play.over():
		wanted.append(play.tension < 0.5 and not play.surging())
		play.step(FRAME, wanted[maxi(wanted.size() - 1 - late, 0)])
	return play


func _tapping(alive: bool) -> RopePlay:
	var play := RopePlay.new(alive)
	var at := 0.0
	while not play.over():
		play.step(FRAME, fmod(at, 0.5) < 0.29)
		at += FRAME
	return play


func _bar() -> float:
	return ContentDB.load_dir().balance().hook_grip_from
