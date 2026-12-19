# The carriage seen from outside (card #118): the model tools/blender/exterior.py
# made from Tripo's mesh, and the scene that lights its lantern. The model must
# stand where a cabin inside it expects (door at -Z, floor on the origin), keep
# only its glass red, and wear only the palette's base tones.
extends GutTest

const SCENE := "res://game/carriage/carriage_exterior.tscn"
const Exterior := preload("res://game/carriage/carriage_exterior.gd")
const MODEL := "res://assets/graphics/carriage/exterior.glb"
const PALETTE := "res://assets/graphics/palette/palette.png"

var _exterior: Node3D


func before_each() -> void:
	_exterior = (load(SCENE) as PackedScene).instantiate()
	add_child_autofree(_exterior)


func test_only_the_lantern_s_glass_is_marked_as_accent() -> void:
	var meshes := _exterior.find_children("*", "MeshInstance3D", true, false)
	assert_eq(meshes.size(), 2, "the model should hold the body and the glass")
	for node: Node in meshes:
		var marked := ((node as VisualInstance3D).layers & WorldView.ACCENT_LAYER) != 0
		assert_eq(marked, node.name == &"lantern_glass", "%s marked: %s" % [node.name, marked])


func test_the_light_burns_inside_the_glass_and_the_glass_does_not_hold_it() -> void:
	var glass := _exterior.get_node("Model/lantern_glass") as MeshInstance3D
	var box := glass.global_transform * glass.get_aabb()
	var light := _exterior.get_node("%LanternLight") as OmniLight3D
	assert_true(box.has_point(light.global_position), "light at %s, glass %s" % [light.global_position, box])
	assert_eq(glass.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


# REGRESSÃO — first export of 19/12: the glTF importer leaves the rotation as a
# quaternion, the turn by Euler angles was ignored, and the door came out at the
# front. The door wall must face the cabin's door, at -Z, with the shaft ahead.
func test_the_door_faces_the_cabin_s_door_and_the_wheels_stand_on_the_ground() -> void:
	var body := _bounds(_exterior.get_node("Model/body") as MeshInstance3D)
	assert_between(body.position.z, -1.8, -1.05, "behind the door wall only the step")
	assert_gt(body.end.z, 5.0, "the shaft should run ahead, to +Z")
	assert_almost_eq(body.position.y, -Exterior.GROUND_BELOW_FLOOR, 0.02, "the wheels' bottom")


# The body is 3.2 m wide (Proposta for a larger cabin): wider than today's
# cabin, which must fit between its walls, and the lantern hangs past them.
func test_the_body_is_wider_than_the_cabin_and_the_lantern_hangs_outside() -> void:
	var body := _bounds(_exterior.get_node("Model/body") as MeshInstance3D)
	assert_lt(body.position.x, -1.5)
	assert_gt(body.end.x, 1.5)
	var glass := _bounds(_exterior.get_node("Model/lantern_glass") as MeshInstance3D)
	assert_gt(glass.position.x, 1.6, "the lantern's glass is inside the body")


# The texture as the .glb holds it, before Godot's import compresses it: every
# texel a base tone of the palette, so no red and no grey from the generator.
func test_the_body_s_texture_holds_only_base_tones_of_the_palette() -> void:
	var tones := {}
	var strip := Image.load_from_file(ProjectSettings.globalize_path(PALETTE))
	strip.convert(Image.FORMAT_RGB8)
	for x: int in strip.get_width():
		tones[strip.get_pixel(x, 0).to_html(false)] = true
	var state := GLTFState.new()
	assert_eq(GLTFDocument.new().append_from_file(ProjectSettings.globalize_path(MODEL), state), OK)
	var images := state.get_images()
	assert_eq(images.size(), 1, "the body has one texture; the glass has none")
	var image := images[0].get_image()
	image.convert(Image.FORMAT_RGB8)
	var off := 0
	# Every third texel in each direction: a grey patch is many texels wide.
	for y: int in range(0, image.get_height(), 3):
		for x: int in range(0, image.get_width(), 3):
			if not tones.has(image.get_pixel(x, y).to_html(false)):
				off += 1
	assert_eq(off, 0, "texels off the palette's base tones")


func _bounds(mesh: MeshInstance3D) -> AABB:
	return mesh.global_transform * mesh.get_aabb()
