# The ground of the refuge's camp under light (card #97, game/refuge/camp_ground.gdshader):
# what it does only shows lit, so a headless test proves nothing about it.
extends GutTest

const SIZE := Vector2i(64, 64)

var _screen: SubViewport


func after_each() -> void:
	if is_instance_valid(_screen):
		_screen.queue_free()


# The water that stays in the low ground is black beside the dry earth.
func test_the_low_ground_holds_dark_water() -> void:
	var dry := await _mean(1.0, false)
	var wet := await _mean(0.0, false)
	assert_gt(dry, 0.02, "the ground is not lit: the test proves nothing")
	assert_lt(wet, dry * 0.6)


# The painting's light and dark is relief: a light from the side draws it.
func test_the_painting_stands_out_under_a_light_from_the_side() -> void:
	var plain := await _spread(false)
	var painted := await _spread(true)
	assert_gt(painted, plain + 0.02)


func _mean(low: float, striped: bool) -> float:
	var image := await _render(low, striped)
	var sum := 0.0
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			sum += image.get_pixel(x, y).get_luminance()
	return sum / (SIZE.x * SIZE.y)


func _spread(striped: bool) -> float:
	var image := await _render(1.0, striped)
	var least := 1.0
	var most := 0.0
	for x: int in range(8, SIZE.x - 8):
		var light := image.get_pixel(x, SIZE.y / 2).get_luminance()
		least = minf(least, light)
		most = maxf(most, light)
	return most - least


func _render(low: float, striped: bool) -> Image:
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
	camera.size = 2.0
	camera.position = Vector3(5.0, 3.0, 0.0)
	camera.rotation.x = -PI / 2.0
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(Vector3(1.0, -0.5, 0.0))
	_screen.add_child(sun)
	var earth := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	for x: int in 64:
		for y: int in 64:
			earth.set_pixel(x, y, Color(0.75, 0.75, 0.75) if striped and (x / 4) % 2 == 0 else Color(0.45, 0.45, 0.45))
	var noise := Image.create_empty(4, 4, false, Image.FORMAT_R8)
	noise.fill(Color(low, low, low))
	var material := ShaderMaterial.new()
	material.shader = load("res://game/refuge/camp_ground.gdshader")
	material.set_shader_parameter(&"earth", ImageTexture.create_from_image(earth))
	material.set_shader_parameter(&"noise", ImageTexture.create_from_image(noise))
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(20.0, 20.0)
	ground.mesh = plane
	ground.material_override = material
	_screen.add_child(ground)
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return _screen.get_texture().get_image()
