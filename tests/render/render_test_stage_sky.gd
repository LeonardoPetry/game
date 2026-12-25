# The sky outside (cards #131 and #141), drawn for real, all the way round: it
# was a flat panel on each side of the road, so it ended in a cut seen from the
# windows, the open door looked at the fog's flat colour, and each side hung a
# moon of its own. What carries the painting round is the shader, so these
# measure pixels, with no final shader, whose dither would hide the steps.
# The refuge's camp hangs the same sky (card #188), so it is measured here too.
# Left out on purpose: how the clouds look, checked by eye in captures.
extends GutTest

const Stage := preload("res://game/stage/stage.gd")
const STAGE_SCENE := "res://game/stage/stage.tscn"
const CAMP_SCENE := "res://game/refuge/camp.tscn"
const FEIRA := &"region.feira"
const SEED := 20261222
const FRAME := 1.0 / 30.0
## The pictures of a whole turn, each this many degrees wide.
const SLICE := 45
const SIZE := Vector2i(240, 240)
## Where in the picture, looking 35° up, the sky stands clear of the fog.
const CLEAR := Rect2i(0, 0, 240, 110)
## The side of the squares the picture is cut into to look for a flat patch.
const PATCH := 40
## Where the player may stand at the camp: by the fire, at the door, by the fence.
const CAMP_SPOTS: Array[Vector3] = [Vector3(2.5, 1.2, -3.5), Vector3(0.0, 2.1, 0.5), Vector3(-6.5, 0.7, -9.0)]

var _window: SubViewport
var _camera: Camera3D
var _stage: Node3D
var _saved_rules: RunRules


# These measure the painted panels: in 3D (#184) the road's own things cross the
# horizon, and what goes round is hidden by their fog.
func before_each() -> void:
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
	var painted := Game.content.region(FEIRA).stage.duplicate() as StageDef
	painted.in_3d = false
	_stage._show(painted)
	_camera = Camera3D.new()
	_camera.fov = SLICE
	_camera.far = 400.0
	_camera.position.y = 1.2
	_window.add_child(_camera)
	_camera.current = true


func after_each() -> void:
	_window.free()
	Game.rules = _saved_rules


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


# REGRESSÃO — card #188: the ring had no top, and a flat disc of fog stood over
# the road, seen from the windows by whoever crouches and looks up.
func test_the_road_has_sky_overhead() -> void:
	_only_the_sky()
	await _assert_sky_everywhere("the road")


# REGRESSÃO — card #188 (Matheus, 22/12): the camp's painting stood over the
# Feira alone, and the rest of the night was one flat tone.
func test_the_camp_has_sky_everywhere() -> void:
	_go_to_the_camp()
	for spot: Vector3 in CAMP_SPOTS:
		_camera.position = spot
		await _assert_sky_everywhere("the camp from %s" % spot)


# Over the Feira on its hill, and nowhere else.
func test_the_camp_has_one_moon() -> void:
	_go_to_the_camp()
	_camera.position = CAMP_SPOTS[0]
	var feira := Vector2(RefugeCamp.FEIRA.x - _camera.position.x, RefugeCamp.FEIRA.z - _camera.position.z)
	var toward := roundi(rad_to_deg(atan2(-feira.x, -feira.y)))
	var seen: Array[int] = []
	for turn: int in range(0, 360, SLICE):
		if _red_in(await _look(toward + turn, 12.0)) > 20:
			seen.append(turn)
		assert_eq(_red_in(await _look(toward + turn, 75.0)), 0, "a moon overhead, %d from the Feira" % turn)
	assert_eq(seen, [0] as Array[int], "the moon is not only over the Feira")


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
		if _red_in(await _look(yaw, 12.0)) > 20:
			seen.append(yaw)
		assert_eq(_red_in(await _look(yaw, 75.0)), 0, "a moon overhead, yaw %d" % yaw)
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
	for frame: int in int(Stage.SET_OUT_SECONDS / FRAME):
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
		(node as Node3D).visible = String(node.name).begins_with("Sky")


# The camp in the stage's place, with nothing in it but its sky.
func _go_to_the_camp() -> void:
	_stage.free()
	ContentFixture.start_game_at_the_door(SEED)
	_stage = (load(CAMP_SCENE) as PackedScene).instantiate()
	_window.add_child(_stage)
	for node: Node in _stage.get_children():
		if node is Node3D:
			(node as Node3D).visible = String(node.name).begins_with("Sky")


# Clouds in every square of the picture, all the way round and up to the zenith.
func _assert_sky_everywhere(place: String) -> void:
	for pitch: float in [40.0, 80.0]:
		for yaw: int in range(0, 360, SLICE):
			var image := await _look(yaw, pitch)
			var flat := 0
			for top: int in range(0, SIZE.y, PATCH):
				for left: int in range(0, SIZE.x, PATCH):
					var tones := {}
					for y: int in range(top, top + PATCH, 2):
						for x: int in range(left, left + PATCH, 2):
							tones[image.get_pixel(x, y).to_rgba32()] = true
					if tones.size() < 10:
						flat += 1
			assert_eq(flat, 0, "flat sky over %s, yaw %d, pitch %d" % [place, yaw, pitch])


func _red_in(image: Image) -> int:
	var red := 0
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			var tone := image.get_pixel(x, y)
			if tone.r > 0.35 and tone.r > 2.5 * tone.g:
				red += 1
	return red


# Looking this way (0 is the door, 270 the right window), this far up.
func _look(yaw: int, pitch := 35.0) -> Image:
	_camera.rotation = Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0.0)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := _window.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image
