# How the Apresentador moves (card #153): the model takes the poses of
# game/trial/pursuer_figure.gd, with a foot on the ground and his hands meeting in
# the clap. Left out on purpose: whether it frightens, which only people can say.
extends GutTest

var _figure: PursuerFigure


func before_each() -> void:
	_figure = PursuerFigure.new()
	add_child_autofree(_figure)


func test_he_walks_with_a_foot_always_on_the_ground() -> void:
	for step: int in 30:
		_show(60.0, false)
		var low := minf(_height(&"foot.L"), _height(&"foot.R"))
		assert_almost_eq(low, _figure._joint(&"foot.L").y * PursuerFigure.SIZE, 0.001)


func test_the_longer_he_is_watched_the_further_his_head_turns() -> void:
	_watch(1.0)
	var soon := _upright()
	_watch(11.0)
	assert_lt(_upright(), soon)
	assert_lt(_upright(), 0.3, "on its side")


func test_his_hands_meet_in_the_clap() -> void:
	_show(60.0, false)
	var apart := _between_hands()
	_figure.clap = 1.1
	_show(60.0, false)
	assert_lt(_between_hands(), 0.2)
	assert_gt(apart, 0.4)


func test_bowing_on_the_road_he_goes_with_the_ground_then_crawls_back_without_a_leap() -> void:
	_figure.watched = true
	_figure.ground_speed = 3.0
	_show(20.0, true)
	var before := _figure.position.z
	# Turning over he also draws back, at most this fast (the middle of a smoothstep).
	var turning := 1.5 * PursuerFigure.CRAWL_BACK / PursuerFigure.TURN_SECONDS
	var runs := 0
	var ran := false
	for frame: int in 900:
		_figure.show_at(20.0, true, 1.0 / 60.0)
		var moved := _figure.position.z - before
		before = _figure.position.z
		assert_true(_figure._model.visible)
		assert_between(moved, -(3.0 + turning) / 60.0 - 0.0001, PursuerFigure.CATCH_UP / 60.0 + 0.0001)
		if _figure._running and not ran:
			runs += 1
		if not _figure._running and _figure._run == 0.0:
			assert_almost_eq(moved, -3.0 / 60.0, 0.0001, "on the ground")
		ran = _figure._running
	assert_eq(runs, 1, "down once, for as long as he is watched")
	assert_almost_eq(_figure._left, 0.0, 0.001)
	assert_eq(_figure._run, 1.0)
	_figure.watched = false
	for frame: int in 90:
		_figure.show_at(20.0, false, 1.0 / 60.0)
	assert_eq(_figure._run, 0.0, "on his feet again unseen")


func test_bowing_with_the_carriage_standing_he_stays_and_is_never_gone() -> void:
	_show(20.0, true)
	var there := _figure.position
	for frame: int in 300:
		_figure.show_at(20.0, true, 1.0 / 60.0)
		assert_true(_figure._model.visible)
	assert_eq(_figure.position, there)


func test_he_drops_at_once_and_stares_before_he_comes() -> void:
	watch_signals(_figure)
	_figure.ground_speed = 3.0
	_figure.watched = true
	var falling := 0
	var still := 0
	for frame: int in 600:
		var stride := _figure._stride
		_figure.show_at(20.0, true, 1.0 / 60.0)
		if _figure._run > 0.0 and _figure._run < 1.0:
			falling += 1
		elif _figure._run == 1.0 and _figure._stride == stride:
			still += 1
	assert_signal_emit_count(_figure, "dropped", 1)
	assert_between(falling, 4, 10)
	assert_between(still / 60.0, 0.4, 0.6)


func test_running_he_is_on_his_hands_and_feet_upside_down() -> void:
	_figure.watched = true
	_figure.ground_speed = 3.0
	var least_up := 1.0
	var seen := 0
	for frame: int in 900:
		_figure._next_twitch = 9.0
		_figure._since_pose = 1.0
		_figure.show_at(25.0, true, 1.0 / 60.0)
		if _figure._run < 1.0 or _figure._down_for < 1.2:
			continue
		seen += 1
		least_up = minf(least_up, _upright())
		assert_almost_eq(_height(&"hips"), PursuerFigure.CRAWL_HEIGHT * PursuerFigure.CRAWL_SIZE, 0.11)
		var down := 0
		for bone: StringName in [&"foot.L", &"foot.R", &"hand.L", &"hand.R"]:
			var over := _height(bone) - (_figure._joint(bone).y if bone.begins_with("foot") else 0.07) * PursuerFigure.CRAWL_SIZE
			assert_gt(over, -0.08, "%s under the ground" % bone)
			down += 1 if over < 0.12 else 0
		assert_gt(down, 1, "a pair on the ground")
	assert_gt(seen, 20)
	assert_lt(least_up, -0.3, "his head hangs")


func test_his_bow_over_he_makes_up_the_road_he_lost() -> void:
	_figure.ground_speed = 3.0
	for frame: int in 60:
		_figure.show_at(20.0, true, 1.0 / 60.0)
	for frame: int in 240:
		_figure.show_at(20.0, false, 1.0 / 60.0)
	assert_almost_eq(_figure.position.z, -PursuerFigure.AT_DOOR - 20.0 * PursuerFigure.METRES_PER_SECOND, 0.01)


func test_one_leg_stamps_and_the_other_drags_in_turn_and_neither_in_the_bow() -> void:
	watch_signals(_figure)
	_figure.ground_speed = 3.0
	for frame: int in 600:
		_figure.show_at(20.0, false, 1.0 / 60.0)
	var stamps: int = get_signal_emit_count(_figure, "stamped")
	assert_between(stamps, 8, 11)
	assert_almost_eq(get_signal_emit_count(_figure, "dragged"), stamps, 1)
	_figure.ground_speed = 0.0
	_figure.watched = true
	for frame: int in 300:
		_figure.show_at(20.0, true, 1.0 / 60.0)
	assert_eq(get_signal_emit_count(_figure, "stamped"), stamps)
	assert_gt(get_signal_emit_count(_figure, "cracked"), 1)


func test_he_is_louder_the_nearer_he_is_and_unheard_too_far() -> void:
	assert_eq(PursuerSounds.level(50.0, 40.0, 2.0), PursuerSounds.SILENT)
	assert_gt(PursuerSounds.level(5.0, 40.0, 2.0), PursuerSounds.level(30.0, 40.0, 2.0))
	assert_almost_eq(PursuerSounds.level(0.0, 40.0, 2.0), 2.0, 0.001)


func _show(seconds: float, bowing: bool) -> void:
	# No twitch, which is drawn at random.
	_figure._next_twitch = 9.0
	_figure.show_at(seconds, bowing, 0.12)


func _watch(seconds: float) -> void:
	for step: int in roundi(seconds / 0.12):
		_show(60.0, true)


func _at(bone: StringName) -> Transform3D:
	return _figure._skeleton.get_bone_global_pose(_figure._bone(bone))


func _height(bone: StringName) -> float:
	return _at(bone).origin.y * _figure._model.scale.y + _figure._model.position.y


# How much of the head's own up still points up.
func _upright() -> float:
	return (_at(&"head").basis * _figure._skeleton.get_bone_global_rest(_figure._bone(&"head")).basis.inverse()).y.y


func _between_hands() -> float:
	return _at(&"hand.L").origin.distance_to(_at(&"hand.R").origin)
