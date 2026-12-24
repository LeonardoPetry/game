# Whoever spies on the player in the trial stretch (card #199, game/trial/scares.gd):
# when they come, what counts as seeing them, and that nothing stays behind.
# Left out on purpose: whether it frightens, which only playing tells.
extends GutTest

const TRIAL := "res://game/trial/trial.tscn"
const TrialScene := preload("res://game/trial/trial.gd")
const Part := TrialScene.Part
const STEP := 0.05
const FACE := Vector3(1.42, 1.17, -0.02)

var _saved_content: ContentDB
var _saved_rules: RunRules
var _trial: TrialScene
var _scares: Scares


func before_each() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules
	Game.content = ContentDB.load_dir()
	_trial = (load(TRIAL) as PackedScene).instantiate() as TrialScene
	_trial.tuning = _trial.tuning.duplicate() as PursuitTuning
	_trial.tuning.knock_after = 1000.0
	add_child(_trial)
	_trial._posts.drives_mouse = false
	_scares = _trial._scares
	# Time by hand: the trial neither calls anyone nor moves them.
	_trial.set_process(false)
	_scares.on = true
	_scares.allowed = true


func after_each() -> void:
	_trial.free()
	Game.content = _saved_content
	Game.rules = _saved_rules


func test_they_come_while_the_player_looks_away_and_slip_away_when_seen() -> void:
	_face(Scares.OPENING)
	_scares.send(TrialScene.SPY)
	_scares.advance(STEP)
	assert_eq(_scares.window, Scares.AtWindow.SPYING)
	assert_true(_scares._left, "at the window the player does not look at")
	for step: int in 20:
		_scares.advance(STEP)
	assert_eq(_scares.window, Scares.AtWindow.SPYING, "unseen, they stay")
	assert_eq(_scares.hush, 0.0, "and nothing warns")
	_face(_scares.face_at())
	_scares.advance(0.05)
	assert_false(_scares._breath.playing, "a glimpse is not a look")
	_scares.advance(0.1)
	assert_eq(_scares.window, Scares.AtWindow.LEAVING)
	assert_true(_scares._breath.playing, "the sound comes with the sight")
	var angles := _trial._walker.angles
	var fov := _trial._walker.eyes.fov
	_the_body_is_outside()
	_scares.advance(Scares.STAYS * 0.5)
	_the_body_is_outside()
	assert_eq(_scares.window, Scares.AtWindow.LEAVING, "long enough to be a face")
	_scares.advance(Scares.STAYS * 0.5 + Scares.SLIPS_IN + STEP)
	assert_eq(_scares.window, Scares.AtWindow.NOBODY)
	assert_null(_scares._body)
	assert_false(_scares._glow.visible)
	assert_false(_scares._night.visible, "the road is back in the window")
	assert_eq(_trial._walker.angles, angles, "the sight stays the player's")
	assert_eq(_trial._walker.eyes.fov, fov)


func test_someone_at_the_door_sends_them_off_until_later() -> void:
	_scares.send(TrialScene.SPY)
	_scares.advance(STEP)
	_scares.allowed = false
	_scares.advance(STEP)
	assert_eq(_scares.window, Scares.AtWindow.WAITING)
	assert_null(_scares._body)
	_scares.advance(STEP)
	assert_eq(_scares.window, Scares.AtWindow.WAITING, "not while it lasts")


func test_a_covered_window_has_nobody() -> void:
	_face(Scares.OPENING)
	assert_true(Game.submit(CoverWindow.new(true)))
	_scares.send(TrialScene.SPY)
	_scares.advance(STEP)
	assert_eq(_scares.window, Scares.AtWindow.WAITING)


func test_only_through_the_opening_are_they_seen() -> void:
	var inside := Vector3(0.0, 1.2, 0.3)
	assert_true(Scares.through_the_opening(inside, FACE, false))
	assert_true(Scares.through_the_opening(inside, Scares._mirrored(FACE, true), true))
	assert_false(Scares.through_the_opening(Vector3(1.0, 1.2, 3.5), FACE, false), "the wall is in the way")


func test_the_lens_has_a_face_once() -> void:
	_trial._stage._ride_elapsed = TrialScene.Stage.ride_seconds
	_trial.part = Part.STOP
	assert_true(await _until(func() -> bool: return _trial._view.halted()))
	_trial._view.raise_periscope()
	assert_eq(_scares.lens, Scares.Lens.CLEAR)
	_scares.advance(Scares.LENS_CLEAR * 0.9)
	assert_eq(_scares.hush, 0.0, "nothing warns")
	_scares.advance(Scares.LENS_CLEAR * 0.2)
	assert_eq(_scares.lens, Scares.Lens.FACE)
	assert_true(_scares._breath.playing)
	_scares.advance(Scares.LENS_FACE + Scares.LENS_DOWN_IN)
	assert_eq(_scares.lens, Scares.Lens.SPENT)
	assert_null(_scares._lens_body)
	_trial._view.lower_periscope()
	_trial._view.raise_periscope()
	assert_eq(_scares.lens, Scares.Lens.SPENT, "never again")


func test_leaving_the_lens_before_the_face_ends_it_in_silence() -> void:
	_trial._stage._ride_elapsed = TrialScene.Stage.ride_seconds
	_trial.part = Part.STOP
	assert_true(await _until(func() -> bool: return _trial._view.halted()))
	_trial._view.raise_periscope()
	_scares.advance(Scares.LENS_CLEAR * 0.5)
	_trial._view.lower_periscope()
	_scares.advance(STEP)
	assert_eq(_scares.lens, Scares.Lens.SPENT)
	assert_eq(_scares.hush, 0.0)


func test_whoever_is_left_at_the_door_is_the_next_to_spy() -> void:
	assert_eq(_trial._spy, TrialScene.SPY)
	_trial._on_fact(Fact.new(FactTypes.VISITOR_IGNORED, 0, {"visitor": TrialScene.KNOCKER}))
	assert_eq(_trial._spy, TrialScene.KNOCKER)


func test_one_comes_on_each_road_and_on_the_first_only_after_a_look_back() -> void:
	_trial._be_spied_on(100.0)
	assert_eq(_scares.window, Scares.AtWindow.NOBODY, "the player has not looked back yet")
	_trial.pursuer.bows_given = 1
	_trial._be_spied_on(100.0)
	assert_eq(_scares.window, Scares.AtWindow.NOBODY, "the carriage warns first (card #203)")
	_trial._be_warned(Omen.WARNS)
	assert_ne(_scares.window, Scares.AtWindow.NOBODY)
	_scares.quiet()
	_trial._be_spied_on(100.0)
	assert_eq(_scares.window, Scares.AtWindow.NOBODY, "one on this road")
	_trial.part = Part.ROAD_OUT
	_trial._be_spied_on(100.0)
	_trial._be_warned(Omen.WARNS)
	assert_ne(_scares.window, Scares.AtWindow.NOBODY, "and one on the next")


# Matheus played 1:40 with none, for he had not looked back (24/12).
func test_whoever_never_looks_back_has_one_on_the_first_road_too() -> void:
	_trial._time = TrialScene.SPY_WITHOUT_LOOK - 1.0
	_trial._be_spied_on(100.0)
	assert_eq(_scares.window, Scares.AtWindow.NOBODY)
	_trial._time = TrialScene.SPY_WITHOUT_LOOK
	_trial._be_spied_on(TrialScene.SPY_AFTER_LOOK.y)
	_trial._be_warned(Omen.WARNS)
	assert_ne(_scares.window, Scares.AtWindow.NOBODY)
	assert_lt(TrialScene.SPY_WITHOUT_LOOK + TrialScene.SPY_AFTER_LOOK.y + Omen.WARNS, TrialScene.Stage.ride_seconds, "before the stop")


# And then two in 6 seconds: one spends the other.
func test_after_a_fright_the_next_waits() -> void:
	_face(Scares.OPENING)
	_scares.frighten()
	_scares.send(TrialScene.SPY)
	_scares.advance(Scares.REST - 1.0)
	assert_eq(_scares.window, Scares.AtWindow.WAITING)
	_scares.advance(1.1)
	assert_eq(_scares.window, Scares.AtWindow.SPYING)


func test_after_a_fright_the_lens_waits_and_is_not_spent() -> void:
	_trial._stage._ride_elapsed = TrialScene.Stage.ride_seconds
	_trial.part = Part.STOP
	assert_true(await _until(func() -> bool: return _trial._view.halted()))
	_scares.frighten()
	_trial._view.raise_periscope()
	_scares.advance(Scares.REST - 1.0)
	assert_eq(_scares.lens, Scares.Lens.CLEAR, "nothing yet")
	_trial._view.lower_periscope()
	_scares.advance(STEP)
	assert_eq(_scares.lens, Scares.Lens.UNUSED, "the face is still to come")
	_trial._view.raise_periscope()
	_scares.advance(1.0)
	_scares.advance(Scares.LENS_CLEAR)
	assert_eq(_scares.lens, Scares.Lens.FACE, "to a lens that is up already")


func test_the_gasp_begins_with_the_sight_and_does_not_clip() -> void:
	assert_gt(_peak(Scares.GASP, 0.15), _peak(Scares.GASP, INF) * 0.3)
	assert_lt(_peak(Scares.GASP, INF) * db_to_linear(Scares.GASP_DB), 1.0)


func test_the_fright_stays_in_the_body_for_some_seconds_and_passes() -> void:
	_trial._be_nervous(STEP)
	assert_lt(_trial._nerves.level, 0.5)
	_scares.frighten()
	for second: int in 5:
		_scares.advance(1.0)
		_trial._be_nervous(1.0)
		assert_almost_eq(_trial._nerves.level, TrialScene.STARTLED, 0.01)
	_scares.advance(Scares.STARTLED_FOR)
	_trial._be_nervous(3.0)
	assert_lt(_trial._nerves.level, TrialScene.STARTLED - 0.1, "it passes")


# Matheus, 24/12: a face held still was a paper figure. The snaps begin with the look,
# not when the quiet one's wait is over.
func test_whoever_is_seen_thrashes_at_once() -> void:
	_face(Scares.OPENING)
	_scares.send(TrialScene.SPY)
	_scares.advance(STEP)
	_face(_scares.face_at())
	_scares.advance(Scares.SEEN_AFTER + 0.01)
	_scares.advance(Scares.FROZEN + STEP)
	var rolls := {}
	for step: int in 10:
		_scares.advance(STEP)
		rolls[_scares._body._roll] = true
	# The longest wait between two snaps still leaves two in this time.
	assert_gt(rolls.size(), 1, "the head goes from one wrong angle to another")


# Matheus's picture of 24/12: bent as one piece, the legs came in through the wall.
func _the_body_is_outside() -> void:
	var bones := _scares._body._skeleton
	for name_: String in ["hips", "foot.L", "foot.R", "chest"]:
		var at := _scares.to_local(bones.global_transform * bones.get_bone_global_pose(bones.find_bone(name_)).origin)
		assert_gt(absf(at.x), Scares.PANE, "%s is outside" % name_)
	for side: int in 2:
		var hand := _scares._pane.to_local(_scares._body.hand_at(side))
		assert_between(hand.z, 0.0, 0.1, "a hand at the outer edge of the wood")
		# There is no glass (Matheus, 24/12): the sill or a post, or just lifted off it.
		var off := minf(absf(hand.y + SpyFigure.WOOD.y), absf(absf(hand.x) - SpyFigure.WOOD.x))
		assert_lt(off, SpyFigure.PALM + 0.01 + 0.12 * _scares._body._lifted[side], "which holds the frame")


func test_ignored_they_reach_in_for_the_lantern_and_put_it_out() -> void:
	_ignored_until_the_arm()
	assert_true(Game.rules.lantern_burns())
	var way := _hand_to_lantern()
	for step: int in 20:
		_scares.advance(STEP)
	assert_lt(_hand_to_lantern(), way - 0.1, "the hand goes to it")
	for step: int in 400:
		if _scares.window != Scares.AtWindow.SPYING:
			break
		_scares.advance(STEP)
	assert_false(Game.rules.lantern_burns())
	assert_gt(_scares.startled, 0.0)
	_scares.advance(Scares.PULLED_IN + STEP)
	assert_false(_scares._body.gropes.is_finite(), "the arm is out before they go")


func test_the_look_drives_the_arm_out_too() -> void:
	_ignored_until_the_arm()
	# Deep in the cabin, away from the face: the hand alone is in sight.
	_scares._hand = _scares.to_local(_trial._walker.eyes.global_position) + Vector3(0.6, -0.1, 0.6)
	_scares._lantern.global_position = _scares.to_global(_scares._hand + Vector3(0.0, 0.0, 0.8))
	_face(_scares._hand)
	_scares.advance(Scares.SEEN_AFTER + 0.01)
	assert_eq(_scares.window, Scares.AtWindow.LEAVING)
	assert_true(Game.rules.lantern_burns())


func test_the_cloth_drives_the_arm_out() -> void:
	_ignored_until_the_arm()
	Game.submit(CoverWindow.new(_scares._left))
	_scares.advance(STEP)
	assert_eq(_scares.window, Scares.AtWindow.LEAVING)
	assert_true(Game.rules.lantern_burns())
	assert_eq(_scares.startled, 0.0)


func test_in_the_dark_nobody_reaches_in() -> void:
	Game.submit(PutOutLantern.new())
	_face(Scares.OPENING)
	_scares.send(TrialScene.SPY)
	for step: int in int((Scares.REACHES_AFTER + 3.0) / STEP):
		_scares.advance(STEP)
	assert_eq(_scares.window, Scares.AtWindow.SPYING)
	assert_false(_scares._hand.is_finite())


# The player looks at the other window, with the lantern behind them: carried, it would
# bring the hand into their sight.
func _ignored_until_the_arm() -> void:
	_scares._lantern.global_position = _scares.to_global(Vector3(-0.7, 1.4, 0.3))
	_face(Scares.OPENING)
	_scares.send(TrialScene.SPY)
	for step: int in int((Scares.REACHES_AFTER + 1.0) / STEP):
		_scares.advance(STEP)
		if _scares._hand.is_finite():
			break
	assert_true(_scares._hand.is_finite(), "an arm is in")


func _hand_to_lantern() -> float:
	return _scares._hand.distance_to(_scares.to_local(_scares._lantern.global_position))


# From the file: the import packs the samples.
func _peak(stream: AudioStreamWAV, seconds: float) -> float:
	var data := FileAccess.get_file_as_bytes(stream.resource_path).slice(44)
	var most := 0.0
	for at: int in range(0, mini(data.size(), int(minf(seconds, 60.0) * stream.mix_rate) * 2) - 1, 2):
		most = maxf(most, absf(data.decode_s16(at) / 32768.0))
	return most


func _face(spot: Vector3) -> void:
	var eyes := _trial._walker.eyes
	var way := _scares.to_global(spot) - eyes.global_position
	_trial._walker.angles = Vector2(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z))
	_trial._walker.place_eyes(0.0)


func _until(done: Callable) -> bool:
	for frame: int in 120:
		if done.call():
			return true
		await get_tree().process_frame
	return false
