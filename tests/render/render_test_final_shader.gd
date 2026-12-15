# The final shader of card #40 (game/shaders/final.gdshader) as the player sees
# it: every pixel of the world comes out as a palette tone, red only where the
# content is marked as accent (docs/arquitetura.md, section 9), the dither stays
# on the 480×270 grid at any window scale, and the accent mask follows the 2D
# and 3D cameras.
#
# These tests need a real renderer: the files are named render_test_*.gd so the
# headless GUT run skips them, and tools/test.sh runs them in a windowed pass.
extends GutTest

const Fixture := preload("res://tests/helpers/render_fixture.gd")
const RED := Color8(188, 79, 61)

var _fx: Fixture
var _base: Array[Color]
var _accent: Array[Color]


func before_all() -> void:
	_base = Fixture.tones(Fixture.PALETTE)
	_accent = Fixture.tones(Fixture.PALETTE_ACCENT)


func before_each() -> void:
	_fx = Fixture.new()


func after_each() -> void:
	_fx.free_all()


func _flat_look() -> void:
	_fx.view.material.set_shader_parameter(&"grain_strength", 0.0)
	_fx.view.material.set_shader_parameter(&"vignette_strength", 0.0)


## Every color of the world, swept: hue across, brightness down.
func _add_sweep() -> void:
	var image := Image.create(WorldView.WORLD_SIZE.x, WorldView.WORLD_SIZE.y, false, Image.FORMAT_RGB8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var hue := float(x) / image.get_width()
			var value := 1.0 - float(y) / image.get_height()
			image.set_pixel(x, y, Color.from_hsv(hue, 0.8, value))
	var rect := TextureRect.new()
	rect.texture = ImageTexture.create_from_image(image)
	_fx.world.add_child(rect)


func _colors_outside(counts: Dictionary, allowed: Array[Color]) -> Array:
	return counts.keys().filter(func(c: Color) -> bool: return not allowed.has(c))


func _count_of(counts: Dictionary, wanted: Array[Color]) -> int:
	var n := 0
	for c: Color in wanted:
		n += int(counts.get(c, 0))
	return n


func test_without_accent_every_pixel_is_a_base_tone() -> void:
	_fx.build(self)
	_add_sweep()
	var counts := Fixture.histogram(await _fx.render(get_tree()))
	assert_eq(_colors_outside(counts, _base), [], "cores fora dos 13 tons de base")


func test_red_only_where_marked_as_accent() -> void:
	_fx.build(self)
	_fx.add_rect(Rect2(0, 0, 240, 270), RED)
	_fx.add_rect(Rect2(240, 0, 240, 270), RED, true)
	var image: Image = await _fx.render(get_tree())
	var plain := Fixture.histogram(image, Rect2i(0, 0, 240, 270))
	var marked := Fixture.histogram(image, Rect2i(240, 0, 240, 270))
	assert_eq(_count_of(plain, _accent), 0, "vermelho fora da camada accent")
	assert_gt(_count_of(marked, _accent), 0, "a camada accent não deixou o vermelho passar")
	assert_eq(_colors_outside(marked, _base + _accent), [], "cores fora da paleta")


# REGRESSÃO — card #40, olhando as pranchas: a sombra vermelha (a maioria dos
# vermelhos delas, brilho mediano 33) virava marrom com os dois vermelhos acesos
# do guia, e só 15 a 18% dos pixels avermelhados continuavam vermelhos.
func test_a_marked_shadow_red_stays_red() -> void:
	_fx.build(self)
	_flat_look()
	_fx.add_rect(Rect2(0, 0, 480, 270), Color8(80, 28, 22), true)
	var counts := Fixture.histogram(await _fx.render(get_tree()))
	var share := float(_count_of(counts, _accent)) / (480 * 270)
	assert_gt(share, 0.9, "a sombra vermelha virou marrom")


func test_accent_mark_lets_red_through_but_does_not_force_it() -> void:
	# A brown thing on the accent layer (or a brown thing in front of a lantern)
	# stays brown: the mark only allows red.
	_fx.build(self)
	_fx.add_rect(Rect2(0, 0, 480, 270), Color8(86, 60, 49), true)
	var counts := Fixture.histogram(await _fx.render(get_tree()))
	assert_eq(_count_of(counts, _accent), 0)


func test_a_flat_palette_tone_stays_flat() -> void:
	_fx.build(self)
	_flat_look()
	var tone: Color = _base[6]
	_fx.add_rect(Rect2(0, 0, 480, 270), tone)
	var counts := Fixture.histogram(await _fx.render(get_tree()))
	assert_eq(counts.keys(), [tone])


func test_dither_mixes_the_two_neighbours_in_proportion() -> void:
	_fx.build(self)
	_flat_look()
	var low: Color = _base[5]
	var high: Color = _base[6]
	_fx.add_rect(Rect2(0, 0, 480, 270), low.lerp(high, 0.25))
	var counts := Fixture.histogram(await _fx.render(get_tree()))
	assert_eq(_colors_outside(counts, [low, high] as Array[Color]), [], "pontilhado fora dos dois vizinhos")
	var share := float(counts.get(high, 0)) / (480 * 270)
	assert_almost_eq(share, 0.25, 0.07, "proporção do tom mais claro")


func test_dither_stays_on_the_world_grid_at_twice_the_scale() -> void:
	_fx.build(self, 2)
	_add_sweep()
	var image: Image = await _fx.render(get_tree())
	var broken := 0
	for y: int in range(0, image.get_height(), 2):
		for x: int in range(0, image.get_width(), 2):
			var c := image.get_pixel(x, y)
			if image.get_pixel(x + 1, y) != c or image.get_pixel(x, y + 1) != c or image.get_pixel(x + 1, y + 1) != c:
				broken += 1
	assert_eq(broken, 0, "blocos 2×2 de um pixel do mundo com cores diferentes")


func test_accent_mask_follows_the_2d_camera() -> void:
	_fx.build(self)
	var camera := Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.position = Vector2(100, 0)
	_fx.world.add_child(camera)
	camera.make_current()
	# At world x 300..340, seen on screen at 200..240 through the camera.
	_fx.add_rect(Rect2(300, 0, 40, 270), RED, true)
	var image: Image = await _fx.render(get_tree())
	var on_screen := Fixture.histogram(image, Rect2i(200, 0, 40, 270))
	assert_gt(_count_of(on_screen, _accent), 0, "a máscara não acompanhou a câmera 2D")


func test_accent_mask_follows_the_3d_camera() -> void:
	_fx.build(self)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 0, 3)
	_fx.world.add_child(camera)
	camera.make_current()
	_fx.world.add_child(_quad(Vector3(-0.8, 0, 0), false))
	_fx.world.add_child(_quad(Vector3(0.8, 0, 0), true))
	var image: Image = await _fx.render(get_tree())
	var left := Fixture.histogram(image, Rect2i(0, 0, 240, 270))
	var right := Fixture.histogram(image, Rect2i(240, 0, 240, 270))
	assert_eq(_count_of(left, _accent), 0, "vermelho 3D fora da camada accent")
	assert_gt(_count_of(right, _accent), 0, "a máscara não acompanhou a câmera 3D")


func _quad(at: Vector3, accent: bool) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = RED
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1, 1)
	mesh.material = material
	var quad := MeshInstance3D.new()
	quad.mesh = mesh
	quad.position = at
	if accent:
		quad.layers = WorldView.ACCENT_LAYER
	return quad
