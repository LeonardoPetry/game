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
# 7.5 cm from it, and the light swayed into the wood. And out of the glass, 4.1 cm from
# the middle, the lantern's own body flashed.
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
		assert_lt(far, 0.038, "seed %d" % own_seed)


# Three flashes a second is where it harms (WCAG 2.3.1): a flash is a fall of a tenth
# and back. REGRESSÃO — review of #206: with one seed only, it missed those that flashed.
func test_it_does_not_flash() -> void:
	for own_seed: int in range(1, 61):
		for waver: float in [1.0, 3.0]:
			# The siege bangs this often; and blown at all the time.
			for every: int in [66, 6]:
				assert_lt(_most_flashes(own_seed, waver, every), 4, "seed %d, waver %.0f, blown each %d" % [own_seed, waver, every])
				if is_failing():
					return


# The most falls within a second, in half a minute.
func _most_flashes(own_seed: int, waver: float, every: int) -> int:
	var flicker := FlameFlicker.new(own_seed)
	var falls: Array[float] = []
	var most := 0
	var top := 1.0
	var bottom := 1.0
	var down := false
	for step: int in 60 * 30:
		if step % every == 0:
			flicker.blow(1.0)
		flicker.advance(STEP, waver, 1.0)
		if down:
			bottom = minf(bottom, flicker.light)
			if flicker.light > bottom + 0.1:
				down = false
				top = flicker.light
		else:
			top = maxf(top, flicker.light)
			if flicker.light < top - 0.1:
				down = true
				bottom = flicker.light
				falls.append(step * STEP)
				falls = falls.filter(func(at: float) -> bool: return at > step * STEP - 1.0)
				most = maxi(most, falls.size())
	return most


# REGRESSÃO — review of #206: the walker moves 60 times a second and the screen may
# draw 144, so the speed came as spikes, and the flame shook.
func test_carried_it_is_drawn_the_same_on_a_faster_screen() -> void:
	var slow := FlameFlicker.new(7)
	var fast := FlameFlicker.new(7)
	var still := FlameFlicker.new(7)
	var due := 0.0
	var shakes := 0.0
	var last := 0.0
	for frame: int in 144 * 3:
		due += 60.0 / 144.0
		fast.carried = Vector3.ZERO
		if due >= 1.0:
			due -= 1.0
			fast.carried = Vector3(1.3 * 144.0 / 60.0, 0.0, 0.0)
		fast.advance(1.0 / 144.0)
		if frame > 144:
			shakes = maxf(shakes, absf(fast._drawn.x - last))
		last = fast._drawn.x
	for step: int in 60 * 3:
		slow.carried = Vector3(1.3, 0.0, 0.0)
		slow.advance(STEP)
		still.advance(STEP)
	assert_almost_eq(fast._drawn.x, slow._drawn.x, 0.002)
	assert_lt(shakes, 0.0015)


# REGRESSÃO — review of #206: the air alone took it to the glass, and walking, nothing
# else moved it.
func test_walking_it_still_lives() -> void:
	var still := 0.0
	var walking := 0.0
	for own_seed: int in range(1, 11):
		still += _travel(own_seed, 0.0)
		walking += _travel(own_seed, 2.2)
	assert_gt(walking, still * 0.8)


func _travel(own_seed: int, speed: float) -> float:
	var flicker := FlameFlicker.new(own_seed)
	flicker.carried = Vector3(0.0, 0.0, speed)
	for step: int in 60:
		flicker.advance(STEP, 1.0, 1.0)
	var way := 0.0
	var last := flicker.sway
	for step: int in 60 * 20:
		flicker.advance(STEP, 1.0, 1.0)
		way += flicker.sway.distance_to(last)
		last = flicker.sway
	return way


func test_carried_it_is_drawn_back_and_stopped_it_stands_again() -> void:
	var still := FlameFlicker.new(7)
	_flicker.carried = Vector3(0.0, 0.0, -1.5)
	var drawn := 0.0
	for step: int in 60:
		_flicker.advance(STEP)
		still.advance(STEP)
		drawn += (_flicker.sway.z - still.sway.z) / 60.0
	assert_gt(drawn, 0.008)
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
