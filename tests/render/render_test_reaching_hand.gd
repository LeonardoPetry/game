# The 3D right hand at the door (card #121), drawn for real through the final
# shader: a leather glove darker than the cabin, that must be seen with the
# lantern out and must not go pale beside it raised. These measure pixels, so
# they need a real renderer: named render_test_*.gd, the headless GUT run skips
# them and tools/test.sh runs them in a windowed pass.
#
# The cabin's clock is stopped and moved by hand, so the flame's flicker is the
# same in every picture. The Game autoload is shared by every test file, so its
# run is put back after each test.
extends GutTest

const RenderFixture := preload("res://tests/helpers/render_fixture.gd")
const OnScreen := preload("res://tests/helpers/on_screen.gd")
const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const SEED := 20261214
const SETTLE_FRAMES := 90
const FRAME := 1.0 / 30.0
## Most of the hand that may be lost on the darkest tone, in the dark.
const LOST := 0.4
## The most the hand may shine beside the raised lantern, in mean luma: with the
## fist's material it measured 0.23, almost skin, and with its own 0.17.
const LIT_LUMA := 0.2

var _fixture: RenderFixture
var _carriage: Node3D
var _saved_rules: RunRules


func before_each() -> void:
	_saved_rules = Game.rules
	ContentFixture.start_game_at_the_door(SEED)
	_fixture = RenderFixture.new()
	_fixture.build(self)
	_fixture.view.grain_interval = 0.0
	_carriage = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	_fixture.world.add_child(_carriage)
	_carriage.set_process(false)


func after_each() -> void:
	_fixture.free_all()
	Game.rules = _saved_rules
	await wait_process_frames(1)


# REGRESSÃO — review of #121: the painted hand needed no light; the 3D one fell
# whole on the darkest tone with the lantern out. Its faint glow keeps its shape
# in sight, as card #116 decided for the cabin.
func test_it_keeps_its_shape_with_the_lantern_out() -> void:
	Game.rules.state.oil = 0
	Game.state_changed.emit()
	var darkest: Color = RenderFixture.tones(RenderFixture.PALETTE).reduce(
		func(a: Color, b: Color) -> Color: return a if a.get_luminance() < b.get_luminance() else b)
	var pixels := await _hand_pixels()
	var lost := pixels.filter(func(pixel: Color) -> bool: return pixel.is_equal_approx(darkest)).size()
	assert_lt(float(lost) / pixels.size(), LOST, "share of the hand on the darkest tone")


func test_beside_the_raised_lantern_it_stays_dark_leather() -> void:
	_carriage.set(&"lantern_in_hand", true)
	_carriage.set(&"_lantern_raised", true)
	var total := 0.0
	var pixels := await _hand_pixels()
	for pixel: Color in pixels:
		total += pixel.get_luminance()
	assert_lt(total / pixels.size(), LIT_LUMA, "mean luma of the hand")


# The screen's pixels inside the hand's hull, raised at the door.
func _hand_pixels() -> Array[Color]:
	Game.rules.state.post = RunState.POST_DOOR
	var walker := _carriage.get_node("Walker") as CabinWalker
	walker.lock_to(_carriage.get_node("%DoorSpot") as Node3D)
	_carriage.call(&"approach_door", true)
	await wait_process_frames(SETTLE_FRAMES)
	simulate(_carriage, SETTLE_FRAMES, FRAME)
	var image := await _fixture.render(get_tree())
	var hull := OnScreen.hull(_carriage.get_node("%ReachingHand") as Node3D, walker.eyes)
	var pixels: Array[Color] = []
	for y: int in image.get_height():
		for x: int in image.get_width():
			if Geometry2D.is_point_in_polygon(Vector2(x, y), hull):
				pixels.append(image.get_pixel(x, y))
	assert_gt(pixels.size(), 1000, "the hand is not at the door")
	return pixels
