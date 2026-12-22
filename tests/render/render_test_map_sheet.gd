# The map in the hands (card #137) through the final shader: close to a wall it
# is still drawn whole, and red stays only where it is marked. The rest of the
# sheet is in tests/game/test_map_sheet.gd, which needs no window.
extends GutTest

const Fixture := preload("res://tests/helpers/render_fixture.gd")

var _fx: Fixture


func before_each() -> void:
	_fx = Fixture.new()


func after_each() -> void:
	_fx.free_all()
	await wait_process_frames(1)


# REGRESSÃO — review of #137: with a wall, or the periscope's eyepiece, nearer than
# the arms' reach (here just past the near plane), the sheet
# went into it, and the ring and the hands with it.
func test_a_wall_near_the_eyes_does_not_cut_the_sheet() -> void:
	var sheet := _held()
	var free: Image = await _fx.render(get_tree())
	var wall := _plate(Color8(110, 130, 160), -0.055)
	WorldView.cover_accent(wall)
	var close: Image = await _fx.render(get_tree())
	assert_eq(_differences(free, close, sheet), 0, "the wall cuts the sheet")


# A marked thing between the wall and the eyes is behind the sheet for the
# player, so its red must not come through the parchment.
func test_red_nearer_than_the_sheet_stays_behind_it() -> void:
	var sheet := _held()
	# A leather near enough to red to turn, as the lantern's light can make it.
	var glove := (sheet._hands[0].find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override as StandardMaterial3D
	glove.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glove.emission_enabled = false
	glove.albedo_texture = null
	glove.albedo_color = Color8(150, 66, 50)
	for hand: Node3D in sheet._hands:
		hand.hide()
	var no_hands: Image = await _fx.render(get_tree())
	for hand: Node3D in sheet._hands:
		hand.show()
	var free: Image = await _fx.render(get_tree())
	WorldView.mark_accent(_plate(Color8(188, 79, 61), -0.055))
	var marked: Image = await _fx.render(get_tree())
	assert_eq(_differences(free, marked, sheet), 0, "red through the sheet")
	# The gloves off the sheet's sides, where only their own cover can hide it.
	var scale_ := free.get_width() / float(WorldView.WORLD_SIZE.x)
	var gloved := 0
	var red := 0
	for x: int in range(-40, 680, 5):
		if x > -10 and x < 650:
			continue
		for y: int in range(200, 330, 5):
			var at := Vector2i(sheet.to_screen(Vector2(x, y)) * scale_)
			if free.get_pixelv(at) != no_hands.get_pixelv(at):
				gloved += 1
				red += int(marked.get_pixelv(at) != free.get_pixelv(at))
	assert_gt(gloved, 50, "no glove there: the test proves nothing")
	assert_eq(red, 0, "red through the gloves")


func _held() -> MapSheet:
	_fx.build(self)
	for effect: StringName in [&"grain_strength", &"vignette_strength"]:
		_fx.view.material.set_shader_parameter(effect, 0.0)
	var eyes := Camera3D.new()
	eyes.fov = 70.0
	eyes.near = 0.05
	_fx.world.add_child(eyes)
	eyes.current = true
	var sheet := MapSheet.new()
	eyes.add_child(sheet)
	sheet.carriage = Vector2(320, 200)
	sheet.raised = true
	sheet._process(MapSheet.RAISE_SECONDS)
	return sheet


func _plate(color: Color, z: float) -> MeshInstance3D:
	var plate := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(4.0, 4.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	quad.material = material
	plate.mesh = quad
	plate.position.z = z
	_fx.world.add_child(plate)
	return plate


# How many of the sheet's own pixels, on a grid well inside it, changed.
func _differences(before: Image, after: Image, sheet: MapSheet) -> int:
	var scale_ := before.get_width() / float(WorldView.WORLD_SIZE.x)
	var changed := 0
	for x: int in range(80, 570, 7):
		for y: int in range(40, 370, 7):
			var at := Vector2i(sheet.to_screen(Vector2(x, y)) * scale_)
			if not before.get_pixelv(at).is_equal_approx(after.get_pixelv(at)):
				changed += 1
	return changed
