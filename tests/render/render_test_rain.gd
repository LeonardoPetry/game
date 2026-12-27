# Rain against black in the world viewport (#228). Count the lit pixels
# and listen to the player together. Palette and mix are judged in the game.
extends GutTest

var _saved: RunRules
var _screen: SubViewport
var _camera: Camera3D
var _sound: AudioStreamPlayer


func before_each() -> void:
	_saved = Game.rules
	Game.rules = RunRules.start(Game.content, 228)
	Game.rules.state.weather = RunState.WEATHER_DRY
	_screen = SubViewport.new()
	_screen.size = WorldView.WORLD_SIZE
	_screen.own_world_3d = true
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child_autofree(_screen)
	_camera = Camera3D.new()
	_screen.add_child(_camera)
	_camera.environment = Environment.new()
	_camera.environment.background_mode = Environment.BG_COLOR
	_camera.environment.background_color = Color.BLACK
	var ambience: Node = load("res://game/carriage/ambience.tscn").instantiate()
	_screen.add_child(ambience)
	_sound = ambience.get_node("Rain")


func after_each() -> void:
	Game.rules = _saved


func _pixels(weather: StringName) -> int:
	Game.rules.state.weather = weather
	Game.state_changed.emit()
	var count := 0
	for frame: int in 4:
		await RenderingServer.frame_post_draw
		var image := _screen.get_texture().get_image()
		for y: int in image.get_height():
			for x: int in image.get_width():
				if image.get_pixel(x, y).r > 0.02:
					count += 1
	return count


func test_the_day_is_seen_and_heard() -> void:
	_camera.position = Vector3(0, 1, -3)
	assert_eq(await _pixels(RunState.WEATHER_DRY), 0)
	assert_false(_sound.playing)
	var rain := await _pixels(RunState.WEATHER_RAIN)
	assert_gt(rain, 100)
	assert_true(_sound.playing)
	assert_gt(await _pixels(RunState.WEATHER_STORM), int(rain * 1.5))
	_camera.cull_mask = 1 << 4
	_camera.position = Vector3(0.45, 2.3, -0.75)
	_camera.fov = 40.0
	_camera.look_at(Vector3(0.45, 1.2, -1.4))
	assert_gt(await _pixels(RunState.WEATHER_STORM), 100, "the visitor periscope sees no rain")
	assert_true(_sound.playing)


func test_the_roof_keeps_the_cabin_dry() -> void:
	# Only see a slice under the roof, without walls to hide a leak.
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 1.65
	_camera.position = Vector3(0, 1, 3.8)
	_camera.far = 4.8
	assert_eq(await _pixels(RunState.WEATHER_STORM), 0)
	_camera.position.x += 4.0
	assert_gt(await _pixels(RunState.WEATHER_STORM), 0)
