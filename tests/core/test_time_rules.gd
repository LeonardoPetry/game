# Time and posts in the core (card #87; docs/arquitetura.md, sections 2 and 3):
# the screen hands the core game time in whole steps, and the post the player
# stands at is run state. What each system does with the time (patience,
# weather, oil) comes with its own card, so these only check the clock and the
# posts themselves.
extends GutTest

const SEED := 20261218
const KNOCKER := &"visitor.knocker"


func test_a_new_run_starts_at_the_beginning_of_the_day_walking() -> void:
	var rules := _rules()
	assert_eq(rules.state.time_of_day, 0)
	assert_eq(rules.state.post, RunState.WALKING)


func test_time_passes_in_whole_steps_and_adds_up() -> void:
	var rules := _rules()
	assert_true(rules.submit(PassTime.new(3)))
	assert_true(rules.submit(PassTime.new(12)))
	assert_eq(rules.state.time_of_day, 15)


func test_no_time_or_time_going_back_is_refused() -> void:
	var rules := _rules()
	rules.submit(PassTime.new(4))
	assert_false(rules.submit(PassTime.new(0)))
	assert_false(rules.submit(PassTime.new(-2)))
	assert_eq(rules.state.time_of_day, 4)


# Time passes every tenth of a second: a fact for each would grow the log, and
# the save with it, by ten entries a second, and a draw would make the result of
# every other system depend on the frame rate.
func test_passing_time_records_no_fact_and_draws_nothing() -> void:
	var rules := _rules()
	var generators := rules.state.rngs.to_dict()
	rules.submit(PassTime.new(50))
	assert_eq(rules.state.facts.size(), 0)
	assert_eq(rules.state.rngs.to_dict(), generators)


# Every screen repaints on state_changed (the door rebuilds its plaques), and
# time passes ten times a second. The cards that make time perceivable say
# when what the player perceives changes.
func test_passing_time_does_not_ask_the_screens_to_repaint() -> void:
	var rules := _rules()
	watch_signals(rules)
	rules.submit(PassTime.new(1))
	assert_signal_not_emitted(rules, "state_changed")
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	assert_signal_emitted(rules, "state_changed")


func test_a_new_day_starts_at_its_beginning() -> void:
	var rules := _rules()
	rules.submit(PassTime.new(70))
	rules.submit(StartNextDay.new())
	assert_eq(rules.state.day, 2)
	assert_eq(rules.state.time_of_day, 0)


# A new day begins at the refuge, away from every post of the cabin (card #88):
# a window or a hatch kept from the day before would point at a stop that is
# no longer there.
func test_a_new_day_finds_the_player_walking() -> void:
	var rules := _rules()
	rules.submit(EnterPost.new(RunState.POST_HATCH))
	rules.submit(StartNextDay.new())
	assert_eq(rules.state.post, RunState.WALKING)
	assert_true(rules.submit(EnterPost.new(RunState.POST_DOOR)), "the first post of the day is free")


func test_the_player_stands_at_each_post_and_walks_again() -> void:
	for post: StringName in RunState.POSTS:
		var rules := _rules()
		assert_true(rules.submit(EnterPost.new(post)), "%s" % post)
		assert_eq(rules.state.post, post)
		assert_true(rules.submit(LeavePost.new()), "%s" % post)
		assert_eq(rules.state.post, RunState.WALKING)
		assert_true(rules.submit(EnterPost.new(post)), "%s, back again" % post)


func test_a_post_that_is_not_in_the_cabin_is_refused() -> void:
	var rules := _rules()
	assert_false(rules.submit(EnterPost.new(&"garden")))
	assert_false(rules.submit(EnterPost.new(RunState.WALKING)), "walking is not a post")
	assert_eq(rules.state.post, RunState.WALKING)


# A post locks the camera and frees the cursor; the player gets up and walks to
# the next one (docs/brainstorm.md, "Andar pela cabine e os postos").
func test_another_post_waits_until_the_player_leaves_this_one() -> void:
	var rules := _rules()
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	assert_false(rules.submit(EnterPost.new(RunState.POST_HATCH)))
	assert_eq(rules.state.post, RunState.POST_DOOR)


func test_leaving_while_walking_is_refused() -> void:
	var rules := _rules()
	watch_signals(rules)
	assert_false(rules.submit(LeavePost.new()))
	assert_signal_not_emitted(rules, "state_changed")


func test_time_runs_the_same_at_a_post() -> void:
	var rules := _rules()
	rules.submit(EnterPost.new(RunState.POST_PERISCOPE))
	rules.submit(PassTime.new(8))
	assert_eq(rules.state.time_of_day, 8)
	assert_eq(rules.state.post, RunState.POST_PERISCOPE)


func _rules() -> RunRules:
	return RunRules.start(ContentFixture.db([ContentFixture.visitor(KNOCKER, 0.0)]), SEED)
