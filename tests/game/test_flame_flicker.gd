# How the lantern's flame lives (card #206, game/carriage/flame_flicker.gd): irregular,
# but never so much that it would be read as less oil, nor flashing.
# Left out on purpose: whether it looks alive, which only the eye tells.
extends GutTest

const STEP := 1.0 / 60.0

var _flicker: FlameFlicker


func before_each() -> void:
	_flicker = FlameFlicker.new(7)


func test_it_is_never_the_same_for_long_nor_in_a_beat() -> void:
	var lows: Array[float] = []
	var before := 1.0
	var falling := false
	for step: int in 60 * 40:
		_flicker.advance(STEP)
		if _flicker.light > before and falling:
			lows.append(step * STEP)
		falling = _flicker.light < before
		before = _flicker.light
	assert_gt(lows.size(), 20)
	var gaps: Array[float] = []
	for i: int in range(1, lows.size()):
		gaps.append(lows[i] - lows[i - 1])
	assert_gt(gaps.max(), gaps.min() * 3.0, "no two beats alike")


func test_the_light_moves_so_the_shadows_do() -> void:
	var box := AABB(_flicker.sway, Vector3.ZERO)
	for step: int in 60 * 20:
		_flicker.advance(STEP)
		box = box.expand(_flicker.sway)
	assert_between(box.get_longest_axis_size(), 0.03, 0.12)


func test_a_full_flame_is_never_taken_for_a_low_one() -> void:
	var full: Vector3 = _look(RunRules.FLAME_FULL)
	var low: Vector3 = _look(RunRules.FLAME_LOW)
	var least := INF
	var spent := 0
	for step: int in 60 * 120:
		_flicker.advance(STEP, full.z, 1.0)
		least = minf(least, full.x * _flicker.size)
		spent += int(full.y * _flicker.light < low.y * 1.1)
	assert_gt(least, low.x * 1.2, "its size is where the oil is read")
	assert_lt(spent / (60.0 * 120.0), 0.02, "and a gust is over at once")


# REGRESSÃO — review of #206: a gust over little oil left the cabin darker than with the
# flame out, whose ambient light is measured against this one (card #116).
func test_little_oil_never_dips_below_the_dark() -> void:
	for own_seed: int in range(1, 21):
		var flicker := FlameFlicker.new(own_seed)
		var least := INF
		var most := 0.0
		for step: int in 60 * 60:
			flicker.advance(STEP, _look(RunRules.FLAME_DYING).z, 1.0)
			least = minf(least, flicker.light)
			most = maxf(most, flicker.light)
		assert_gte(least, FlameFlicker.LEAST_DYING, "seed %d" % own_seed)
		assert_gt(most, least + 0.2, "and it still flickers")


# REGRESSÃO — review of #206: held against a wall (card #122) the lantern's middle is
# 7.5 cm from it, and the light swayed into the wood. And out of the glass, 6 cm from the
# middle, the lantern's own body flashed.
func test_the_light_never_leaves_the_glass() -> void:
	for own_seed: int in range(1, 21):
		var flicker := FlameFlicker.new(own_seed)
		var far := 0.0
		for step: int in 60 * 60:
			if step % 60 == 0:
				flicker.blow(1.0)
			flicker.carried = Vector3(2.5, 0.0, 0.0)
			flicker.advance(STEP, 1.0, 1.0)
			far = maxf(far, flicker.sway.length())
		assert_lt(far, 0.05, "seed %d" % own_seed)


# Three flashes a second is where it harms (WCAG 2.3.1): a flash is a fall of a tenth
# and back.
func test_it_does_not_flash() -> void:
	for waver: float in [1.0, 3.0]:
		var falls: Array[float] = []
		var top := 1.0
		var bottom := 1.0
		var down := false
		for step: int in 60 * 60:
			if step % 6 == 0:
				_flicker.blow(1.0)
			_flicker.advance(STEP, waver, 1.0)
			if down:
				bottom = minf(bottom, _flicker.light)
				if _flicker.light > bottom + 0.1:
					down = false
					top = _flicker.light
			else:
				top = maxf(top, _flicker.light)
				if _flicker.light < top - 0.1:
					down = true
					bottom = _flicker.light
					falls.append(step * STEP)
		for i: int in range(3, falls.size()):
			assert_gt(falls[i] - falls[i - 3], 1.0, "waver %.0f" % waver)
			if is_failing():
				return


func test_carried_it_is_drawn_back_and_stopped_it_stands_again() -> void:
	var still := FlameFlicker.new(7)
	_flicker.carried = Vector3(0.0, 0.0, -1.5)
	var drawn := 0.0
	for step: int in 60:
		_flicker.advance(STEP)
		still.advance(STEP)
		drawn += (_flicker.sway.z - still.sway.z) / 60.0
	assert_gt(drawn, 0.015)
	_flicker.carried = Vector3.ZERO
	for step: int in 60:
		_flicker.advance(STEP)
		still.advance(STEP)
	assert_almost_eq(_flicker.sway.z, still.sway.z, 0.005)


func test_the_road_shakes_it_more() -> void:
	var on_road := FlameFlicker.new(7)
	var far := 0.0
	var far_on_road := 0.0
	for step: int in 60 * 60:
		_flicker.advance(STEP, 1.0, 0.0)
		on_road.advance(STEP, 1.0, 1.0)
		far += _flicker.sway.length()
		far_on_road += on_road.sway.length()
	assert_gt(far_on_road, far * 1.1)


func test_a_blow_bends_it_and_passes() -> void:
	for step: int in 30:
		_flicker.advance(STEP)
	var still := _flicker.light
	_flicker.blow(1.0)
	var least := 1.0
	for step: int in 20:
		_flicker.advance(STEP)
		least = minf(least, _flicker.light)
	assert_lt(least, still - 0.12)
	for step: int in 90:
		_flicker.advance(STEP)
	assert_gt(_flicker.light, 0.88)


func _look(flame: StringName) -> Vector3:
	return (preload("res://game/carriage/carriage.gd")).FLAME_LOOKS[flame]
