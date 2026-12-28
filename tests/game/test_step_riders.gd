# Who holds the step, outside the cabin (card #96): one figure for each one the
# core says travels on the step, beside the door, where the right window and
# the periscope see them. Whoever a road loses is gone from it, and a run loaded
# or started anew is shown as its state says, without a fact to tell it.
# Driven through the Game autoload; its catalog and run are put back after.
extends GutTest

const SEED := 20261218
const A := &"visitor.a"
const B := &"visitor.b"

var _saved_content: ContentDB
var _saved_rules: RunRules
var _riders: StepRiders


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
	var defs := ContentFixture.region()
	for id: StringName in [A, B]:
		var visitor := ContentFixture.visitor(id, 0.0)
		visitor.portrait = ContentFixture.portrait(StringName("portrait.%s" % id))
		defs.append_array([visitor, visitor.portrait])
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	_riders = StepRiders.new()
	add_child_autofree(_riders)


func test_nobody_holds_the_step_at_first() -> void:
	assert_eq(_riders.shown(), [])


func test_whoever_climbs_holds_the_step() -> void:
	assert_true(Game.submit(LetClimb.new(A)))
	assert_eq(_riders.shown(), [A])


func test_whoever_goes_inside_is_not_on_the_step() -> void:
	assert_true(Game.submit(OpenDoor.new(A)))
	assert_eq(_riders.shown(), [])


func test_whoever_the_road_loses_is_gone_from_the_step() -> void:
	assert_true(Game.submit(LetClimb.new(A)))
	assert_true(Game.submit(EnterRegion.new(ContentFixture.REGION)))
	Game.content.balance().step_loss_chance = 1.0
	Game.content.balance().step_loss_most = 1.0
	assert_true(Ride.take(Game, ContentFixture.GATE_NEAR))
	assert_eq(Game.rules.state.visitors[A].place, VisitorInstance.LOST)
	assert_eq(_riders.shown(), [])


# REGRESSÃO — review of #156: the road loses them as the carriage halts, when the
# player may be at the window, and they vanished from one frame to the next. The
# impostor lets go once nobody looks; the human falls out of sight.
func test_nobody_vanishes_from_the_step_in_sight() -> void:
	for nature: StringName in [VisitorInstance.IMPOSTOR, VisitorInstance.HUMAN]:
		_riders.free()
		ContentFixture.start_game_at_the_door(SEED)
		_riders = StepRiders.new()
		add_child_autofree(_riders)
		var camera := Camera3D.new()
		_riders.add_child(camera)
		camera.position = Vector3(1.0, 1.2, 0.42)
		camera.look_at(StepRiders.SPOTS[0] + Vector3.UP * 0.7)
		camera.make_current()
		_lose_a(nature)
		assert_eq(_riders.shown(), [], "the core lost them")
		var figure := _riders.find_child("visitor_a", true, false) as Node3D
		assert_not_null(figure, "%s vanished in sight" % nature)
		if figure == null:
			continue
		assert_false(figure.is_queued_for_deletion(), "%s vanished in sight" % nature)
		var height := figure.position.y
		_riders._process(0.2)
		if nature == VisitorInstance.HUMAN:
			assert_lt(figure.position.y, height, "they do not fall")
			_riders._process(StepRiders.FALL_SECONDS)
		else:
			assert_eq(figure.position.y, height, "they fall in silence")
			camera.rotate_y(PI)
			_riders._process(0.1)
		assert_true(figure.is_queued_for_deletion(), "%s stays for good" % nature)


func test_who_stays_keeps_their_place_when_another_is_lost() -> void:
	assert_true(Game.submit(LetClimb.new(A)))
	Game.rules.state.visitors[B].knock_again()
	assert_true(Game.submit(LetClimb.new(B)))
	assert_true(Game.submit(EnterRegion.new(ContentFixture.REGION)))
	var figure := _riders.figure_of(B)
	var place := figure.position
	Game.rules.state.visitors[A].place = VisitorInstance.LOST
	Game.state_changed.emit()
	assert_eq(_riders.shown(), [B])
	assert_eq(_riders.figure_of(B), figure)
	assert_eq(figure.position, place)


func test_the_lost_do_not_follow_to_another_run() -> void:
	var camera := Camera3D.new()
	_riders.add_child(camera)
	camera.position = Vector3(1.0, 1.2, 0.42)
	camera.look_at(StepRiders.SPOTS[0] + Vector3.UP * 0.7)
	camera.make_current()
	_lose_a(VisitorInstance.IMPOSTOR)
	var figure := _riders.find_child("visitor_a", true, false)
	assert_false(figure.is_queued_for_deletion(), "nobody to follow")
	Game.start_run(SEED)
	assert_true(figure.is_queued_for_deletion())


func _lose_a(nature: StringName) -> void:
	assert_true(Game.submit(LetClimb.new(A)))
	# The door's portrait goes, and they are on the step.
	_riders._process(60.0)
	Game.rules.state.visitors[A].nature = nature
	assert_true(Game.submit(EnterRegion.new(ContentFixture.REGION)))
	Game.content.balance().step_loss_chance = 1.0
	Game.content.balance().step_loss_most = 1.0
	assert_true(Ride.take(Game, ContentFixture.GATE_NEAR))


# Back at the refuge, nobody travels until the fogueira (#97) chooses.
func test_nobody_holds_the_step_at_the_refuge() -> void:
	assert_true(Game.submit(LetClimb.new(A)))
	assert_true(Game.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_true(Game.submit(ReturnToRefuge.new()))
	assert_eq(_riders.shown(), [])


# The state changed with no fact for the screen: a run loaded, or a new one.
func test_a_run_loaded_with_someone_on_the_step_shows_them() -> void:
	assert_true(Game.submit(LetClimb.new(A)))
	var loaded := RunSave.from_text(RunSave.to_text(Game.rules.state))
	ContentFixture.start_game_at_the_door(SEED)
	assert_eq(_riders.shown(), [])
	Game.rules.state = loaded
	Game.state_changed.emit()
	assert_eq(_riders.shown(), [A])


func test_two_on_the_step_stand_apart() -> void:
	assert_true(Game.submit(LetClimb.new(A)))
	Game.rules.state.visitors[B].knock_again()
	assert_true(Game.submit(LetClimb.new(B)))
	assert_eq(_riders.shown(), [A, B])
	var first := _riders.figure_of(A)
	var second := _riders.figure_of(B)
	assert_not_null(first)
	assert_not_null(second)
	if first != null and second != null:
		assert_gt(first.position.distance_to(second.position), 0.2)
