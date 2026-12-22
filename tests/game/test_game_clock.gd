# The screen's clock (card #87): it adds up the frames and hands the core game
# time in whole steps, keeping the rest for the next frame, and only the pause
# stops it (docs/brainstorm.md, "O relógio, a lanterna e a luz"). The Game
# autoload is shared by every test file, so its catalog and run are put back
# after this one.
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261218

var _saved_content: ContentDB
var _saved_rules: RunRules
var _clock: GameClock


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


func before_each() -> void:
	Game.content = ContentFixture.db(ContentFixture.region())
	ContentFixture.start_game_at_the_door(SEED)
	_clock = GameClock.new()
	# Driven by hand: frames of the test runner would add time of their own.
	_clock.process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(_clock)


func test_whole_steps_go_to_the_core_and_the_rest_waits() -> void:
	_clock.advance(0.25)
	assert_eq(Game.rules.state.time_of_day, 2)
	_clock.advance(0.05)
	assert_eq(Game.rules.state.time_of_day, 3, "the half step left over was lost")


func test_a_frame_shorter_than_a_step_sends_nothing_yet() -> void:
	_clock.advance(0.04)
	assert_eq(Game.rules.state.time_of_day, 0)
	_clock.advance(0.04)
	assert_eq(Game.rules.state.time_of_day, 0)
	_clock.advance(0.04)
	assert_eq(Game.rules.state.time_of_day, 1)


# A thousand frames at 60 FPS are 16.6 s whatever the frame rate: the rest of
# each frame is kept, so nothing drifts.
func test_the_time_sent_does_not_depend_on_the_frame_rate() -> void:
	for frame: int in 1000:
		_clock.advance(1.0 / 60.0)
	assert_eq(Game.rules.state.time_of_day, 166)
	ContentFixture.start_game_at_the_door(SEED)
	var fresh := GameClock.new()
	fresh.process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(fresh)
	for frame: int in 500:
		fresh.advance(1.0 / 30.0)
	assert_eq(Game.rules.state.time_of_day, 166)


func test_without_a_run_the_clock_waits() -> void:
	Game.rules = null
	_clock.advance(1.0)
	ContentFixture.start_game_at_the_door(SEED)
	assert_eq(Game.rules.state.time_of_day, 0)


func test_the_pause_stops_the_clock() -> void:
	var clock := GameClock.new()
	add_child_autofree(clock)
	get_tree().paused = true
	var stopped := not clock.can_process()
	get_tree().paused = false
	assert_true(stopped, "the clock ran during the pause")


# The map is a key, not a post, and it does not stop the clock: only the pause
# does (docs/brainstorm.md, "Andar pela cabine e os postos").
func test_time_runs_in_the_game_also_with_the_map_open() -> void:
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	(main.get_node("Interface/Map") as Control).show()
	var before: int = Game.rules.state.time_of_day
	await wait_seconds(0.3)
	assert_gt(Game.rules.state.time_of_day, before)
