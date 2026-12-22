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
		assert_almost_eq(low, _figure._joint(&"foot.L").y, 0.001)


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
	return _at(bone).origin.y + _figure._model.position.y


# How much of the head's own up still points up.
func _upright() -> float:
	return (_at(&"head").basis * _figure._skeleton.get_bone_global_rest(_figure._bone(&"head")).basis.inverse()).y.y


func _between_hands() -> float:
	return _at(&"hand.L").origin.distance_to(_at(&"hand.R").origin)
