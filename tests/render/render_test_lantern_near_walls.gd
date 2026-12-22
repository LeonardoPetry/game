# The lantern in hand with the body against a wall (card #122), drawn for real:
# its light went out of the cabin with it, and the picture fell to the darkness
# of a lantern out. This measures pixels, so it needs a real renderer: named
# render_test_*.gd, the headless GUT run skips it and tools/test.sh runs it in a
# windowed pass. The cabin's clock is stopped, so the flame does not waver.
extends GutTest

const RenderFixture := preload("res://tests/helpers/render_fixture.gd")
const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const SEED := 20261221
## Where the body stops: the inner face of the door's wall and of the side ones,
## less its radius.
const TOUCHING := 0.82
const TOUCHING_SIDE := 1.02
## Least light on the cabin's side of the player, against the same view with the
## lantern in the middle of the cabin.
const LEFT_LIT := 0.5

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
	_carriage.set(&"lantern_in_hand", true)


func after_each() -> void:
	_fixture.free_all()
	Game.rules = _saved_rules
	await wait_process_frames(1)


# A camera at the back of the cabin sees how lit it is, wherever the player is.
func test_against_a_wall_the_lantern_still_lights_the_cabin() -> void:
	var watch := Camera3D.new()
	_carriage.add_child(watch)
	watch.look_at_from_position(Vector3(0.0, 1.5, 0.9), Vector3(0.0, 0.8, -0.6))
	watch.current = true
	var walker := _carriage.get_node("Walker") as CabinWalker
	var lit := await _luma(walker, Vector3(0.0, 0.0, 0.25), 0.0)
	for spot: Vector3 in [Vector3(0.0, 0.0, -TOUCHING), Vector3(-TOUCHING_SIDE, 0.0, 0.0), Vector3(TOUCHING_SIDE, 0.0, 0.0)]:
		var luma := await _luma(walker, spot, atan2(-spot.x, -spot.z))
		gut.p("%s: %.4f de %.4f" % [spot, luma, lit])
		assert_gt(luma, lit * LEFT_LIT, "the cabin goes dark at %s" % spot)


func _luma(walker: CabinWalker, at: Vector3, yaw: float) -> float:
	walker.global_position = at
	walker.angles = Vector2(0.0, yaw)
	walker.place_eyes(0.0)
	_carriage.call(&"_settle", 1.0)
	var image := await _fixture.render(get_tree())
	var total := 0.0
	for y: int in image.get_height():
		for x: int in image.get_width():
			total += image.get_pixel(x, y).get_luminance()
	return total / (image.get_width() * image.get_height())
