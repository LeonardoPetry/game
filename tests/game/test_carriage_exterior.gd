# The carriage seen from outside (card #128): the model of
# tools/blender/exterior.py and its scene, alone and around the cabin. It must
# fit round the cabin of carriage.tscn and stand on the stage's ground, keep only
# its glass red, wear only the palette's tones, turn its wheels and its door
# where they turn, and stay out of the view from the roof.
# Left out on purpose: what the window's post sees past it, in
# test_window_framing.gd.
extends GutTest

const SCENE := "res://game/carriage/carriage_exterior.tscn"
const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const PALETTE := "res://assets/graphics/palette/palette.png"
const OnScreen := preload("res://tests/helpers/on_screen.gd")
const Exterior := preload("res://game/carriage/carriage_exterior.gd")
const Stage := preload("res://game/stage/stage.gd")
## Inside the cabin, off its walls' boards.
const ROOM := AABB(Vector3(-1.19, 0.01, -0.99), Vector3(2.38, 1.88, 4.78))
const WHEELS: Array[String] = ["wheel_rear_left", "wheel_rear_right", "wheel_middle_left", "wheel_middle_right", "wheel_front_left", "wheel_front_right"]

var _exterior: Node3D


func before_each() -> void:
	_exterior = (load(SCENE) as PackedScene).instantiate()
	add_child_autofree(_exterior)


func test_only_the_lantern_s_glass_is_marked_as_accent() -> void:
	var marked := []
	for node: Node in _exterior.find_children("*", "MeshInstance3D", true, false):
		if ((node as VisualInstance3D).layers & WorldView.ACCENT_LAYER) != 0:
			marked.append(String(node.name))
	assert_eq(marked, ["lantern_glass"])


func test_the_light_burns_inside_the_glass_and_the_glass_does_not_hold_it() -> void:
	var glass := _part("lantern_glass")
	var box := glass.global_transform * glass.get_aabb()
	var light := _exterior.get_node("%LanternLight") as OmniLight3D
	assert_true(box.has_point(light.global_position), "light at %s, glass %s" % [light.global_position, box])
	assert_eq(glass.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	assert_true(light.shadow_enabled, "the lantern's light should cast the carriage's shadows")


# The cabin it is built around: nothing of the shell comes through its walls,
# its floor or its roof.
func test_nothing_of_the_shell_comes_into_the_cabin() -> void:
	assert_gt(OnScreen.triangles_in(_exterior, ROOM.grow(0.2)), 100, "no shell round the cabin")
	assert_eq(OnScreen.triangles_in(_exterior, ROOM), 0, "triangles of the shell in the cabin")


func test_the_six_wheels_stand_on_the_ground_and_turn_on_their_axles() -> void:
	for wheel: String in WHEELS:
		var part := _part(wheel)
		var box := part.global_transform * part.get_aabb()
		assert_almost_eq(box.position.y, Stage.GROUND_HEIGHT, 0.03, "%s: off the ground" % wheel)
		assert_almost_eq(box.get_center().y, part.global_position.y, 0.01, "%s: turns off its axle" % wheel)
		assert_almost_eq(box.get_center().z, part.global_position.z, 0.01, "%s: turns off its axle" % wheel)


func test_the_door_stands_at_the_cabin_s_door_on_its_hinge() -> void:
	var door := _part("door")
	var box := door.global_transform * door.get_aabb()
	assert_between(box.get_center().z, -1.2, -1.0, "not in the door's wall")
	assert_almost_eq(door.global_position.x, box.position.x, 0.03, "not on the hinge")
	assert_lt(door.global_position.x, -0.35, "narrower than the cabin's door")


# Every tone a piece wears is one of the palette's base tones; the lantern's glass
# wears its red, which the marking test covers. The pieces with a surface hold
# their tone divided by its mean: common.py checks those when it builds them.
func test_the_model_wears_only_the_palette_s_tones() -> void:
	var tones := {}
	var strip := Image.load_from_file(ProjectSettings.globalize_path(PALETTE))
	for x: int in strip.get_width():
		for y: int in strip.get_height():
			tones[strip.get_pixel(x, y).to_html(false)] = true
	var off := {}
	var seen := 0
	for node: Node in _exterior.find_children("*", "MeshInstance3D", true, false):
		if node.name == &"lantern_glass":
			continue
		var mesh := (node as MeshInstance3D).mesh
		for index: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(index) as StandardMaterial3D
			# A surface's material holds its tone over the texture's mean (common.py)
			if material.albedo_texture != null:
				continue
			seen += 1
			if not tones.has(material.albedo_color.to_html(false)):
				off[material.resource_name] = material.albedo_color.to_html(false)
	assert_gt(seen, 0)
	assert_eq(off, {}, "tones off the palette")


# Around the cabin its own door, windows and lantern show, and the eyes over the
# roof (the two periscopes' and the hook's) do not see the shell.
func test_around_the_cabin_it_gives_way_to_the_cabin_s_own() -> void:
	var carriage := (load(CARRIAGE_SCENE) as PackedScene).instantiate() as Node3D
	add_child_autofree(carriage)
	var shell := carriage.get_node("Cabin/Exterior")
	for part: String in ["Model/door", "Model/panes", "Model/lantern_glass", "LanternLight"]:
		assert_null(shell.get_node_or_null(part), "%s stands over the cabin's" % part)
	var meshes := shell.find_children("*", "MeshInstance3D", true, false)
	assert_gt(meshes.size(), 0)
	for camera: String in ["StopView/Mount/Periscope", "StopView/Mount/Hook/Lens", "VisitorPeriscope"]:
		var mask := (carriage.get_node(camera) as Camera3D).cull_mask
		for node: Node in meshes:
			# Only the accent mask's camera draws a cover (card #97).
			if node.name.begins_with("AccentCover"):
				continue
			assert_eq((node as VisualInstance3D).layers & mask, 0, "%s sees %s" % [camera, node.name])
	var eyes := (carriage.get_node("Walker") as CabinWalker).eyes
	assert_ne(eyes.cull_mask & Exterior.SHELL_LAYER, 0, "the windows do not show the shell")


func _part(named: String) -> MeshInstance3D:
	return _exterior.get_node("Model/%s" % named) as MeshInstance3D
