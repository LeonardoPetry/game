# The portrait shaders of card #44 (game/door/portrait.gdshader and
# portrait_shadow.gdshader), drawn for real: breathing lifts the head and keeps
# the waist, blinking only changes the eye box, the shine lights the eye points,
# the lightning brightens the figure, going in dissolves it, and the shadow and the lit air behind the
# visitor (outside_backdrop.gdshader) are there only in the flash.
#
# A made-up 20×30 portrait, seen head on by an orthographic camera at one pixel
# of art per pixel of screen, without lights: what shows is the shader's own
# emission, so each pixel can be traced back to a pixel of the art. Each row of
# the art has its own color, which tells where a row went. Only the relief test
# adds a light, since the relief only shows under one.
#
# These tests need a real renderer: named render_test_*.gd, the headless GUT run
# skips them and tools/test.sh runs them in a windowed pass.
extends GutTest

const FIGURE_SHADER := "res://game/door/portrait.gdshader"
const SHADOW_SHADER := "res://game/door/portrait_shadow.gdshader"
const BACKDROP_SHADER := "res://game/door/outside_backdrop.gdshader"
const SIZE := Vector2i(20, 30)
const HEADROOM := 4
const EYES := Rect2i(6, 6, 8, 2)
const EYE_POINTS := Vector4(7.5, 6.5, 12.5, 6.5)
## Metres per pixel; any value works with the camera sized to match.
const PIXEL := 0.01
const BACKGROUND := Color(0, 0, 1)

var _screen: SubViewport
var _quad: MeshInstance3D
var _material: ShaderMaterial


func after_each() -> void:
	if is_instance_valid(_screen):
		_screen.queue_free()
	await wait_process_frames(1)


func test_at_rest_the_portrait_sits_under_its_headroom() -> void:
	var image := await _render_figure({})
	for x: int in SIZE.x:
		assert_eq(image.get_pixel(x, HEADROOM - 1), BACKGROUND, "headroom at %d" % x)
	assert_eq(_row_of(image, HEADROOM, 10), 0, "the top row of the art")
	assert_eq(_row_of(image, HEADROOM + SIZE.y - 1, 10), SIZE.y - 1, "the waist")


func test_a_breath_lifts_the_head_and_keeps_the_waist() -> void:
	var image := await _render_figure({&"rise": 2.0})
	assert_eq(_row_of(image, HEADROOM - 2, 10), 0, "the head did not rise two pixels")
	assert_eq(_row_of(image, HEADROOM + SIZE.y - 1, 10), SIZE.y - 1, "the waist moved")


func test_closing_the_eyes_changes_only_the_eye_box() -> void:
	var open := await _render_figure({})
	_screen.queue_free()
	var shut := await _render_figure({&"eyes_shut": 1.0})
	var changed := Rect2i()
	for y: int in open.get_height():
		for x: int in open.get_width():
			if open.get_pixel(x, y) != shut.get_pixel(x, y):
				var cell := Rect2i(x, y - HEADROOM, 1, 1)
				changed = cell if changed.size == Vector2i.ZERO else changed.merge(cell)
	assert_eq(changed, EYES, "the pixels that changed")


func test_the_shine_lights_both_eye_points_and_not_shut_eyes() -> void:
	var dark := await _render_figure({})
	_screen.queue_free()
	var shining := await _render_figure({&"shine": 1.0})
	_screen.queue_free()
	var shut := await _render_figure({&"shine": 1.0, &"eyes_shut": 1.0})
	_screen.queue_free()
	var shut_dark := await _render_figure({&"eyes_shut": 1.0})
	for point: Vector2i in [Vector2i(7, 6), Vector2i(12, 6)]:
		var at := point + Vector2i(0, HEADROOM)
		assert_gt(shining.get_pixel(at.x, at.y).get_luminance(), dark.get_pixel(at.x, at.y).get_luminance() + 0.2, "no shine at %s" % point)
		assert_eq(shut.get_pixel(at.x, at.y), shut_dark.get_pixel(at.x, at.y), "a shine on shut eyes at %s" % point)
	assert_eq(shining.get_pixel(2 + 4, 20), dark.get_pixel(2 + 4, 20), "the shine reached the body")


func test_the_shine_darkens_a_rim_around_it_inside_the_eye() -> void:
	# Card #77: through the gap at 26°, a lone light point was 1 to 2 px of the
	# 480×270 screen, lost on the skin the lantern lights. A dark rim around it
	# keeps it a lit eye; a glow over the face (tried first) made the eye vanish.
	var dark := await _render_figure({})
	_screen.queue_free()
	var shining := await _render_figure({&"shine": 1.0})
	_screen.queue_free()
	var shut := await _render_figure({&"shine": 1.0, &"eyes_shut": 1.0})
	_screen.queue_free()
	var shut_dark := await _render_figure({&"eyes_shut": 1.0})
	# Inside the eye box, 2 px of art from the left eye point and 3 from the right.
	var rim := Vector2i(9, 6 + HEADROOM)
	var drop := dark.get_pixel(rim.x, rim.y).get_luminance() - shining.get_pixel(rim.x, rim.y).get_luminance()
	assert_gt(drop, 0.1, "no dark rim 2 px of art from the eye")
	assert_eq(shut.get_pixel(rim.x, rim.y), shut_dark.get_pixel(rim.x, rim.y), "a rim around shut eyes")
	# Just below the eye box, as close to the eye point as the rim: the face stays.
	var cheek := Vector2i(7, 8 + HEADROOM)
	assert_eq(shining.get_pixel(cheek.x, cheek.y), dark.get_pixel(cheek.x, cheek.y), "the rim left the eye box")


func test_the_lightning_brightens_the_figure() -> void:
	var night := await _render_figure({})
	_screen.queue_free()
	var flash := await _render_figure({&"flash": 1.0})
	var at := Vector2i(10, HEADROOM + 20)
	assert_gt(flash.get_pixel(at.x, at.y).get_luminance(), night.get_pixel(at.x, at.y).get_luminance() + 0.1)


# REGRESSÃO — review of #115: whoever went in vanished from one frame to the
# next; now they dissolve pixel by pixel of the art.
func test_going_takes_the_figure_away_pixel_by_pixel() -> void:
	var there := _count_not(await _render_figure({}), BACKGROUND)
	_screen.queue_free()
	var half := _count_not(await _render_figure({&"gone": 0.5}), BACKGROUND)
	_screen.queue_free()
	var gone := _count_not(await _render_figure({&"gone": 1.0}), BACKGROUND)
	assert_almost_eq(half, there / 2, there / 10, "half gone")
	assert_eq(gone, 0, "something stays once gone")


func test_the_relief_turns_the_figure_toward_the_lantern() -> void:
	# The lantern lights the figure through the pipeline's normal map, green up
	# as Godot reads it: tilted toward the light a pixel is brighter than flat,
	# tilted away it is darker, on both axes. Rows of `cases`: the light's
	# direction, a relief tilted toward it, one tilted away.
	var cases := {
		"from the left": [Vector3(1, 0, -1), Color8(64, 128, 238), Color8(192, 128, 238)],
		"from above": [Vector3(0, -1, -1), Color8(128, 192, 238), Color8(128, 64, 238)],
	}
	for name: String in cases:
		var light: Vector3 = cases[name][0]
		var flat := await _lit_luminance(light, Color8(128, 128, 255))
		var toward := await _lit_luminance(light, cases[name][1])
		var away := await _lit_luminance(light, cases[name][2])
		assert_gt(toward, flat + 0.02, "tilted toward the light %s" % name)
		assert_lt(away, flat - 0.02, "tilted away from the light %s" % name)


# Card #116: the cabin's ambient light rises in the dark so the cabin stays in
# sight, and what the dark shows of the visitor is a rule of the door, not of it.
func test_the_cabin_s_ambient_light_leaves_the_figure_alone() -> void:
	var night := await _render_figure({&"fill": 0.35})
	_screen.queue_free()
	var bright := await _render_figure({&"fill": 0.35}, Vector3.ZERO, 2.0)
	for y: int in night.get_height():
		for x: int in night.get_width():
			if night.get_pixel(x, y) != bright.get_pixel(x, y):
				fail_test("the ambient light changed the figure at %d, %d" % [x, y])
				return
	pass_test("the figure kept every pixel")


func test_the_shadow_is_the_outline_and_only_with_strength() -> void:
	var none := await _render_shadow(0.0)
	_screen.queue_free()
	var cast := await _render_shadow(1.0)
	assert_eq(_count_not(none, BACKGROUND), 0, "a shadow without strength")
	# The figure fills columns 4 to 15 of all 30 rows.
	assert_eq(_count_not(cast, BACKGROUND), 12 * SIZE.y, "the shadow is not the outline")


# Card #48: out of the flash the backdrop is gone, so the gap shows the stage
# behind the visitor; in the flash it covers it all, lit.
func test_the_backdrop_shows_only_in_the_flash() -> void:
	var none := await _render_backdrop(0.0)
	_screen.queue_free()
	var lit := await _render_backdrop(1.0)
	assert_eq(_count_not(none, BACKGROUND), 0, "the backdrop covers the stage out of the flash")
	assert_eq(_count_not(lit, BACKGROUND), lit.get_width() * lit.get_height(), "the flash does not light the backdrop")


## light: the direction of a white sun, or none for the emission alone; ambient:
## the energy of a white ambient light, or none.
func _render_figure(params: Dictionary, light := Vector3.ZERO, ambient := 0.0) -> Image:
	_build(FIGURE_SHADER, ambient)
	if light != Vector3.ZERO:
		var sun := DirectionalLight3D.new()
		sun.basis = Basis.looking_at(light)
		_screen.add_child(sun)
	_material.set_shader_parameter(&"eyes_closed", _eyes_closed_texture())
	_material.set_shader_parameter(&"relief", _flat_relief())
	_material.set_shader_parameter(&"eye_rect", Vector4(EYES.position.x, EYES.position.y, EYES.size.x, EYES.size.y))
	_material.set_shader_parameter(&"eye_points", EYE_POINTS)
	_material.set_shader_parameter(&"shoulders", 0.4)
	_material.set_shader_parameter(&"fill", 1.0)
	for name: StringName in params:
		_material.set_shader_parameter(name, params[name])
	return await _draw()


func _render_shadow(strength: float) -> Image:
	_build(SHADOW_SHADER)
	_material.set_shader_parameter(&"strength", strength)
	return await _draw()


func _render_backdrop(flash: float) -> Image:
	_build(BACKDROP_SHADER)
	_material.set_shader_parameter(&"flash", flash)
	return await _draw()


func _build(shader_path: String, ambient := 0.0) -> void:
	_screen = SubViewport.new()
	_screen.size = Vector2i(SIZE.x, SIZE.y + HEADROOM)
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_screen.own_world_3d = true
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BACKGROUND
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	if ambient > 0.0:
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = Color.WHITE
		environment.ambient_light_energy = ambient
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_screen.add_child(world_environment)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = (SIZE.y + HEADROOM) * PIXEL
	camera.position = Vector3(0, 0, 1)
	_screen.add_child(camera)
	_material = ShaderMaterial.new()
	_material.shader = load(shader_path)
	_material.set_shader_parameter(&"portrait", _portrait_texture())
	_material.set_shader_parameter(&"size", Vector2(SIZE))
	_material.set_shader_parameter(&"headroom", float(HEADROOM))
	var mesh := QuadMesh.new()
	mesh.size = Vector2(SIZE.x, SIZE.y + HEADROOM) * PIXEL
	_quad = MeshInstance3D.new()
	_quad.mesh = mesh
	_quad.material_override = _material
	_screen.add_child(_quad)
	add_child(_screen)


func _draw() -> Image:
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := _screen.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image


# A figure in columns 4 to 15; each row its own red, so a row can be found again.
func _portrait_texture() -> ImageTexture:
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	for y: int in SIZE.y:
		for x: int in range(4, 16):
			image.set_pixel(x, y, Color8(40 + y * 7, 60, 40))
	return ImageTexture.create_from_image(image)


# Shut eyes are dark, and everything else differs from the base too: only the
# eye box may ever be taken from it.
func _eyes_closed_texture() -> ImageTexture:
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill(Color8(200, 200, 200))
	image.fill_rect(EYES, Color8(20, 15, 10))
	return ImageTexture.create_from_image(image)


func _flat_relief() -> ImageTexture:
	return _relief(Color8(128, 128, 255))


func _relief(normal: Color) -> ImageTexture:
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
	image.fill(normal)
	return ImageTexture.create_from_image(image)


# How bright a pixel of the body comes out under the light alone (no night
# fill), with the whole figure tilted by this relief.
func _lit_luminance(light: Vector3, relief: Color) -> float:
	if is_instance_valid(_screen):
		_screen.queue_free()
	var image := await _render_figure({&"relief": _relief(relief), &"fill": 0.0}, light)
	return image.get_pixel(10, HEADROOM + 20).get_luminance()


# Which row of the art the screen pixel at (x, screen_y) shows, by its red; -1
# for the background.
func _row_of(image: Image, screen_y: int, x: int) -> int:
	var c := image.get_pixel(x, screen_y)
	if c == BACKGROUND:
		return -1
	var red := c.r8
	var best := -1
	var best_distance := 1000
	for y: int in SIZE.y:
		var expected := Color8(40 + y * 7, 60, 40).r8
		if absi(expected - red) < best_distance:
			best_distance = absi(expected - red)
			best = y
	return best


func _count_not(image: Image, color: Color) -> int:
	var n := 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y) != color:
				n += 1
	return n
