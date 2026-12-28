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
	# free_all() queues the free; without this frame GUT counted the screen
	# viewport as an unfreed child of the test script.
	await wait_process_frames(1)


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


# The Bayer side changes how finely a share can be told apart: 3/16 between two
# tones is 4/16 with a 2×2 matrix (only quarters) and exactly 3/16 with 4×4 or 8×8.
func test_dither_size_sets_the_steps_of_the_mix() -> void:
	var expected := {2: 0.25, 4: 0.1875, 8: 0.1875}
	for size: int in expected:
		_fx.build(self)
		_flat_look()
		_fx.view.material.set_shader_parameter(&"dither_size", size)
		var low: Color = _base[10]
		var high: Color = _base[11]
		_fx.add_rect(Rect2(0, 0, 480, 270), low.lerp(high, 0.1875))
		var counts := Fixture.histogram(await _fx.render(get_tree()))
		var share := float(counts.get(high, 0)) / (480 * 270)
		assert_almost_eq(share, float(expected[size]), 0.01, "Bayer %d×%d" % [size, size])
		_fx.free_all()
		await wait_process_frames(1)


func test_vignette_darkens_the_corners_not_the_centre() -> void:
	_fx.build(self)
	_flat_look()
	_fx.view.material.set_shader_parameter(&"vignette_strength", 0.5)
	_fx.add_rect(Rect2(0, 0, 480, 270), _base[9])
	var image: Image = await _fx.render(get_tree())
	var centre := _mean_luma(image, Rect2i(220, 115, 40, 40))
	var corner := _mean_luma(image, Rect2i(0, 0, 40, 40))
	assert_almost_eq(centre, _luma(_base[9]), 0.01, "a vinheta mexeu no centro")
	assert_lt(corner, centre * 0.75, "a vinheta não escureceu o canto")


# O ajuste escolhido (vinheta 0,35) escurece as bordas, não a imagem inteira:
# num tom chapado, a média cai 21%. Uma vinheta bem mais forte (0,6 tira 35%)
# seria escura demais: as bordas engolem a cena.
func test_the_default_look_keeps_the_brightness() -> void:
	_fx.build(self)
	_fx.add_rect(Rect2(0, 0, 480, 270), _base[9])
	var image: Image = await _fx.render(get_tree())
	var mean := _mean_luma(image, Rect2i(0, 0, 480, 270))
	assert_gt(mean, _luma(_base[9]) * 0.75, "o ajuste padrão escureceu a imagem")


func _luma(c: Color) -> float:
	return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b


func _mean_luma(image: Image, rect: Rect2i) -> float:
	var total := 0.0
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			total += _luma(image.get_pixel(x, y))
	return total / (rect.size.x * rect.size.y)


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


# REGRESSÃO — revisão do #40: um item 2D marcado dentro de um pai sem marca não
# entrava na máscara (o viewport só desenha um item se ele e todos os pais têm a
# camada), e a luz vermelha saía marrom.
func test_a_marked_item_inside_an_unmarked_parent_stays_red() -> void:
	_fx.build(self)
	var street := Node2D.new()
	_fx.world.add_child(street)
	var lantern := ColorRect.new()
	lantern.size = Vector2(480, 270)
	lantern.color = RED
	street.add_child(lantern)
	WorldView.mark_accent(lantern)
	var counts := Fixture.histogram(await _fx.render(get_tree()))
	assert_gt(_count_of(counts, _accent), 0, "item aninhado marcado sem vermelho")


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


# REGRESSÃO — revisão do #40: a máscara copiava as câmeras no _process, e um
# Tween roda depois dele. No quadro em que um Tween movia a câmera, o mundo saía
# com a câmera nova e a máscara com a velha, e o vermelho ficava fora do lugar.
func test_accent_mask_follows_a_camera_moved_by_a_tween_in_the_same_frame() -> void:
	_fx.build(self)
	var camera := Camera3D.new()
	camera.position = Vector3(1.6, 0, 3)
	_fx.world.add_child(camera)
	camera.make_current()
	_fx.world.add_child(_quad(Vector3(0.8, 0, 0), true))
	await _fx.render(get_tree())
	# Seen from x 1.6 the quad is on the left half; from x 0 on the right half.
	create_tween().tween_callback(func() -> void: camera.position = Vector3(0, 0, 3))
	await RenderingServer.frame_post_draw
	var image := _fx.screen.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var right := Fixture.histogram(image, Rect2i(240, 0, 240, 270))
	assert_gt(_count_of(right, _accent), 0, "a máscara ficou um quadro atrás da câmera")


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
		WorldView.mark_accent(quad)
	return quad


# Card #97: the camp's red flags showed as red specks on the cabin's boards, whose
# tone under the lantern is near enough to red, because the mask does not see
# what stands in front. What covers them says so (WorldView.cover_accent).
func test_what_covers_an_accent_keeps_its_red_out() -> void:
	_fx.build(self)
	_flat_look()
	var camera := Camera3D.new()
	_fx.world.add_child(camera)
	camera.current = true
	var red := _plate(Color8(188, 79, 61), -4.0)
	WorldView.mark_accent(red)
	var board := _plate(Color8(150, 66, 50), -2.0)
	var bare := Fixture.histogram(await _fx.render(get_tree()))
	assert_gt(_count_of(bare, _accent), 0, "the board would not turn red: the test proves nothing")
	WorldView.cover_accent(board)
	var covered := Fixture.histogram(await _fx.render(get_tree()))
	assert_eq(_count_of(covered, _accent), 0, "red through the board")
	board.position.x = 50.0
	var open := Fixture.histogram(await _fx.render(get_tree()))
	assert_gt(_count_of(open, _accent), 0, "the cover stayed when the board left")


# REGRESSÃO — card #97: the camp's cloths and boards repeat their texture, with
# UVs past 1, and the cut-out's test threw all of that away: Matheus saw the red
# through the stall like an x-ray.
func test_a_cover_with_a_repeating_texture_covers_whole() -> void:
	_fx.build(self)
	_flat_look()
	var camera := Camera3D.new()
	_fx.world.add_child(camera)
	camera.current = true
	WorldView.mark_accent(_plate(Color8(188, 79, 61), -4.0))
	var board := _plate(Color8(150, 66, 50), -2.0)
	var arrays := (board.mesh as QuadMesh).get_mesh_arrays()
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for index: int in uvs.size():
		uvs[index] = uvs[index] * 6.0 - Vector2(3.0, 3.0)
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, (board.mesh as QuadMesh).material)
	board.mesh = mesh
	var bare := _count_of(Fixture.histogram(await _fx.render(get_tree())), _accent)
	assert_gt(bare, 0, "the board would not turn red: the test proves nothing")
	WorldView.cover_accent(board)
	assert_eq(_count_of(Fixture.histogram(await _fx.render(get_tree())), _accent), 0, "red through the board")


# Card #97: with the door open to the camp, the fire's mark reddened the mouth of
# whoever stood there. A figure covers with its own outline, not its whole quad.
func test_a_cut_out_figure_covers_only_its_outline() -> void:
	_fx.build(self)
	_flat_look()
	var camera := Camera3D.new()
	_fx.world.add_child(camera)
	camera.current = true
	WorldView.mark_accent(_plate(Color8(188, 79, 61), -4.0))
	var board := _plate(Color8(150, 66, 50), -2.0)
	# The left half is the figure, the right half is empty.
	var image := Image.create(2, 1, false, Image.FORMAT_RGBA8)
	image.set_pixel(0, 0, Color.WHITE)
	var cover := WorldView.cover_accent(board)
	var bare := _count_of(Fixture.histogram(await _fx.render(get_tree())), _accent)
	assert_eq(bare, 0, "a whole cover lets red through")
	(cover.material_override as ShaderMaterial).set_shader_parameter(&"cut_out", true)
	(cover.material_override as ShaderMaterial).set_shader_parameter(&"cutout", ImageTexture.create_from_image(image))
	(cover.material_override as ShaderMaterial).set_shader_parameter(&"size", Vector2(2.0, 1.0))
	var cut := _count_of(Fixture.histogram(await _fx.render(get_tree())), _accent)
	cover.visible = false
	var open := _count_of(Fixture.histogram(await _fx.render(get_tree())), _accent)
	assert_gt(open, 0, "the board would not turn red: the test proves nothing")
	assert_between(cut, int(open * 0.3), int(open * 0.7), "not the outline")


func _plate(color: Color, z: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	quad.material = material
	var plate := MeshInstance3D.new()
	plate.mesh = quad
	plate.position.z = z
	_fx.world.add_child(plate)
	return plate


# Card #227: on a small screen the picture grows by a fraction (1366×768 is 2.84
# times), where the nearest world pixel alone made some columns 2 wide and others 3.
func test_enlarged_by_a_fraction_every_column_is_as_wide_as_the_next() -> void:
	_fx.build(self)
	_flat_look()
	_fx.screen.size = Vector2i(1365, 768)
	_fx.screen.size_2d_override = WorldView.WORLD_SIZE
	_fx.screen.size_2d_override_stretch = true
	_fx.add_rect(Rect2(0, 0, 480, 270), _base[0])
	for x: int in range(10, 470, 7):
		_fx.add_rect(Rect2(x, 0, 1, 270), _base[-1])
	var image: Image = await _fx.render(get_tree())
	assert_eq(_fx.world.size, WorldView.WORLD_SIZE)
	var scale := 1365.0 / WorldView.WORLD_SIZE.x
	for x: int in range(10, 470, 7):
		var wide := 0.0
		for at: int in range(floori((x - 1) * scale), ceili((x + 2) * scale)):
			wide += inverse_lerp(_base[0].r, _base[-1].r, image.get_pixel(at, 400).r)
		assert_almost_eq(wide, scale, 0.06, "column %d" % x)
