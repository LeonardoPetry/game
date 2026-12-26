# The sheet the wind beats (card #211, game/stop/wind.gdshader): its tone, its light
# and its movement only show drawn, so a headless test proves nothing about them.
extends GutTest

const SIZE := Vector2i(64, 64)
const WIND := preload("res://game/stop/wind.gdshader")

var _screen: SubViewport


func after_each() -> void:
	if is_instance_valid(_screen):
		_screen.queue_free()


# It keeps a little light in the dark, and far less than under a light: no icon.
func test_it_is_made_out_in_the_dark_and_does_not_shine() -> void:
	var dark := _luminance(await _render(0.0), 40, 64)
	var lit := _luminance(await _render(1.0), 40, 64)
	assert_gt(dark, 0.02, "it is lost in the dark")
	assert_lt(dark, lit * 0.7, "it shines by itself")


# The shade the model carries in its folds stays.
func test_the_shade_of_its_folds_stays() -> void:
	var plain := _luminance(await _render(1.0), 40, 64)
	var folded := _luminance(await _render(1.0, Color(0.3, 0.3, 0.3)), 40, 64)
	assert_lt(folded, plain * 0.8)


# The loose corner beats under a light; the foot, held by the crate, is still.
func test_the_loose_corner_beats_and_the_foot_is_still() -> void:
	await _render(1.0)
	var tops: Array[float] = []
	var feet: Array[float] = []
	for shot: int in 12:
		await wait_seconds(0.07)
		await RenderingServer.frame_post_draw
		var image := _screen.get_texture().get_image()
		tops.append(_luminance(image, 0, 20))
		feet.append(_luminance(image, 50, 64))
	assert_gt(tops.max() - tops.min(), 0.02, "the corner is still")
	assert_lt(feet.max() - feet.min(), 0.005, "the foot moves")


func _luminance(image: Image, from: int, to: int) -> float:
	var sum := 0.0
	for y: int in range(from, to):
		for x: int in SIZE.x:
			sum += image.get_pixel(x, y).get_luminance()
	return sum / ((to - from) * SIZE.x)


# The sheet fills the picture, its foot at the bottom.
func _render(light: float, shade := Color.WHITE) -> Image:
	if is_instance_valid(_screen):
		_screen.queue_free()
	_screen = SubViewport.new()
	_screen.size = SIZE
	_screen.own_world_3d = true
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_screen)
	var camera := Camera3D.new()
	_screen.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.4
	camera.position = Vector3(0.0, 0.0, 2.0)
	var dark := Environment.new()
	dark.background_mode = Environment.BG_COLOR
	dark.background_color = Color.BLACK
	camera.environment = dark
	if light > 0.0:
		var sun := DirectionalLight3D.new()
		sun.light_energy = light
		sun.basis = Basis.looking_at(Vector3(0.0, -0.4, -1.0))
		_screen.add_child(sun)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y: int in 12:
		for x: int in 12:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				tool.set_color(shade)
				tool.set_normal(Vector3.BACK)
				tool.add_vertex(Vector3((x + corner.x) / 12.0 - 0.5, (y + corner.y) / 12.0 - 0.5, 0.0) * 0.4)
	var sheet := MeshInstance3D.new()
	sheet.mesh = tool.commit()
	var material := ShaderMaterial.new()
	material.shader = WIND
	sheet.material_override = material
	_screen.add_child(sheet)
	for frame: int in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return _screen.get_texture().get_image()
