# Whoever goes in crosses the cabin in a moment of dark (card #215), drawn for
# real: with the dark whole nothing of the cabin is in sight, for the change
# hides behind it, and the picture is back after it. It needs a real renderer: named
# render_test_*.gd, the headless GUT run skips it and tools/test.sh runs it in a
# windowed pass.
#
# The carriage is drawn in a world viewport of its own, with no final shader. Its
# clock is stopped and moved by hand. The Game autoload is shared by every test
# file, so its run is put back.
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const SEED := 20261214

var _screen: SubViewport
var _saved_rules: RunRules


func before_each() -> void:
	_saved_rules = Game.rules


func after_each() -> void:
	_screen.queue_free()
	Game.rules = _saved_rules
	await wait_process_frames(1)


func test_nothing_is_in_sight_while_they_cross() -> void:
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	_screen = SubViewport.new()
	_screen.size = WorldView.WORLD_SIZE
	_screen.own_world_3d = true
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var carriage := (load(CARRIAGE_SCENE) as PackedScene).instantiate() as Node3D
	_screen.add_child(carriage)
	add_child(_screen)
	var dark := carriage.get_node("WayInDark") as WayInDark
	dark.set_process(false)
	assert_gt(await _brightest(), 0.05, "nothing to darken")
	assert_true(Game.submit(OpenDoor.new(Game.rules.visitor_at_door())))
	dark._process(WayInDark.CLOSES)
	assert_eq(await _brightest(), 0.0, "something shows through the dark")
	dark._process(WayInDark.STAYS + WayInDark.LIFTS)
	assert_gt(await _brightest(), 0.05, "the light never came back")


func _brightest() -> float:
	for i: int in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := _screen.get_texture().get_image()
	var most := 0.0
	for y: int in range(0, image.get_height(), 3):
		for x: int in range(0, image.get_width(), 3):
			most = maxf(most, image.get_pixel(x, y).get_luminance())
	return most
