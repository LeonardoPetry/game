# The sky outside (cards #131 and #141), drawn for real, all the way round: it
# was a flat panel on each side of the road, so it ended in a cut seen from the
# windows, the open door looked at the fog's flat colour, and each side hung a
# moon of its own. What carries the painting round is the shader, so these
# measure pixels, with no final shader, whose dither would hide the steps.
# Left out on purpose: how the clouds look, checked by eye in captures.
extends GutTest

const Stage := preload("res://game/stage/stage.gd")
const STAGE_SCENE := "res://game/stage/stage.tscn"
const FEIRA := &"region.feira"
const SEED := 20261222
const FRAME := 1.0 / 30.0
## The pictures of a whole turn, each this many degrees wide.
const SLICE := 45
const SIZE := Vector2i(240, 240)
## Where in the picture, looking 25° up, the sky stands clear of the fog.
const CLEAR := Rect2i(0, 0, 240, 110)

var _window: SubViewport
var _camera: Camera3D
var _stage: Node3D
var _saved_rules: RunRules
var _saved_look: Stage.Look


# These measure the painted panels: in 3D (#184) the road's own things cross the
# horizon, and what goes round is hidden by their fog.
func before_each() -> void:
	_saved_look = Stage.look
	Stage.look = Stage.Look.PAINTED
	_saved_rules = Game.rules
	ContentFixture.start_game_at_the_door(SEED)
	Game.submit(EnterRegion.new(FEIRA))
	_window = SubViewport.new()
	_window.size = SIZE
	_window.own_world_3d = true
	_window.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_window)
	_stage = (load(STAGE_SCENE) as PackedScene).instantiate()
	_window.add_child(_stage)
	_stage.set_process(false)
	_camera = Camera3D.new()
	_camera.fov = SLICE
	_camera.far = 400.0
	_camera.position.y = 1.2
	_window.add_child(_camera)
	_camera.current = true


func after_each() -> void:
	_window.free()
	Game.rules = _saved_rules
	Stage.look = _saved_look


# REGRESSÃO — cards #131 and #141: past the panel's end there was one flat
# colour. Clouds everywhere: no column of the sky is a single tone.
func test_the_sky_goes_all_the_way_round() -> void:
	_only_the_sky()
	for yaw: int in range(0, 360, SLICE):
		var image := await _look(yaw)
		for x: int in range(0, SIZE.x, 4):
			var tones := {}
			for y: int in range(CLEAR.position.y, CLEAR.end.y, 2):
				tones[image.get_pixel(x, y).to_rgba32()] = true
			assert_gt(tones.size(), 5, "flat sky at yaw %d, column %d" % [yaw, x])


# REGRESSÃO — review of #141: two panels that met at a corner showed unrelated
# clouds on each side of a straight line. No step between two columns stands out
# from the painting's own steps.
func test_the_sky_has_no_seam() -> void:
	_only_the_sky()
	var steps: Array[float] = []
	for yaw: int in range(0, 360, SLICE):
		var image := await _look(yaw)
		for x: int in range(1, SIZE.x):
			var step := 0.0
			for y: int in range(CLEAR.position.y, CLEAR.end.y):
				step += absf(image.get_pixel(x, y).get_luminance() - image.get_pixel(x - 1, y).get_luminance())
			steps.append(step / CLEAR.size.y)
	var worst: float = steps.max()
	steps.sort()
	var usual := steps[int(steps.size() * 0.95)]
	assert_lt(worst, usual * 2.0, "a seam: a step of %.4f, where the painting's are %.4f" % [worst, usual])


# The Feira has one moon, over what the right window looks at.
func test_there_is_one_moon() -> void:
	_only_the_sky()
	_camera.rotation.x = 0.0
	var seen: Array[int] = []
	for yaw: int in range(0, 360, SLICE):
		var image := await _look(yaw, 12.0)
		var red := 0
		for y: int in SIZE.y:
			for x: int in SIZE.x:
				var tone := image.get_pixel(x, y)
				if tone.r > 0.35 and tone.r > 2.5 * tone.g:
					red += 1
		if red > 20:
			seen.append(yaw)
	assert_eq(seen, [270] as Array[int], "the moon is not only at the right window")


# REGRESSÃO — review of #141: a panel wraps round to the other end of its row
# past the fog, and against a painted sky it vanished from one frame to the next.
# During a ride, seen from the door, no frame changes the horizon in a block.
func test_no_panel_vanishes_against_the_sky() -> void:
	_camera.fov = 60.0
	# The stage was made after the region was entered, so it stands: set it off.
	_stage.set(&"_ride_elapsed", 0.0)
	assert_true(_stage.riding)
	var before := await _look(0, 0.0)
	var worst := 0
	for frame: int in int(Stage.RIDE_SECONDS / FRAME):
		_stage._process(FRAME)
		var now := await _look(0, 0.0)
		var changed := 0
		# Over the ground, between the rows' near ends: where they reach the fog.
		for y: int in range(90, 119):
			for x: int in range(80, 160):
				if absf(now.get_pixel(x, y).get_luminance() - before.get_pixel(x, y).get_luminance()) > 0.03:
					changed += 1
		worst = maxi(worst, changed)
		before = now
	assert_gt(_stage.traveled, 14.0, "the ride was too short for a panel to wrap")
	# 4 with the sky's foot in the fog, 25 without it.
	assert_lt(worst, 12, "a panel vanished at the end of the road")


func _only_the_sky() -> void:
	for node: Node in _stage.get_children():
		(node as Node3D).visible = String(node.name).begins_with("Sky") or node.name == &"FogDome"


# Looking this way (0 is the door, 270 the right window), this far up.
func _look(yaw: int, pitch := 35.0) -> Image:
	_camera.rotation = Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0.0)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := _window.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image
