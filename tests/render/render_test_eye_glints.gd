# The visitor's eyes catching the lantern between the planks of the shut door
# (card #73), drawn for real through the final shader: two small lights that the
# palette must keep apart from the lit wood, and that neither the hand nor the
# lantern raised beside the door may cover. These measure pixels, so they need a
# real renderer: named render_test_*.gd, the headless GUT run skips them and
# tools/test.sh runs them in a windowed pass.
#
# The cabin's clock is stopped and moved by hand, so the flame's flicker is the
# same in both pictures. The Game autoload is shared by every test file, so its
# run is put back after each test.
extends GutTest

const RenderFixture := preload("res://tests/helpers/render_fixture.gd")
const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const SEED := 20261214
const SETTLE_FRAMES := 90
const FRAME := 1.0 / 30.0
## The least pixels a glint must light to be noticed on a 480×270 picture.
const LEAST_PIXELS := 4
## How much lighter than the wood it covers a glint must come out, in luma.
const STANDS_OUT := 0.25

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


func test_both_glints_stand_out_from_the_door_beside_the_raised_lantern() -> void:
	Game.rules.state.post = RunState.POST_DOOR
	var walker := _carriage.get_node("Walker") as CabinWalker
	walker.lock_to(_carriage.get_node("%DoorSpot") as Node3D)
	_carriage.set(&"lantern_in_hand", true)
	_carriage.set(&"_lantern_raised", true)
	_carriage.call(&"approach_door", true)
	await wait_process_frames(SETTLE_FRAMES)
	simulate(_carriage, SETTLE_FRAMES, FRAME)
	var glints := _carriage.get_node("%EyeGlints") as Node3D
	glints.visible = false
	var dark := await _fixture.render(get_tree())
	glints.visible = true
	var lit := await _fixture.render(get_tree())
	if OS.has_environment("GLINTS_SHOT"):
		lit.save_png(OS.get_environment("GLINTS_SHOT"))
	for glint: Node3D in glints.get_children():
		var at := Vector2i(walker.eyes.unproject_position(glint.global_position))
		var pixels := 0
		for y: int in range(at.y - 6, at.y + 7):
			for x: int in range(at.x - 6, at.x + 7):
				if lit.get_pixel(x, y).get_luminance() - dark.get_pixel(x, y).get_luminance() > STANDS_OUT:
					pixels += 1
		assert_gte(pixels, LEAST_PIXELS, "%s at %s" % [glint.name, at])
