# What the open door shows of the road besides him (card #153): Matheus found the
# road behind the carriage empty (22/12), since the stage's panels stand to its
# sides and nothing closed its end. The Feira's far hill closes it, with the wheel
# over it, and dead trees, posts and flags pass on both verges.
# Shown only while the player looks back: the windows have the stage's own panels,
# and a tree in front of the carousel would hide the mask.
# Left out on purpose: the red accent, which needs a mask per piece.
class_name TrialRoadside
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
const PieceShader := preload("res://game/trial/roadside.gdshader")
const HILL := preload("res://assets/graphics/stage/feira/far.png")
const WHEEL := preload("res://assets/graphics/stop/feira/ferris_wheel.png")
const TREES: Array[PackedScene] = [
	preload("res://assets/graphics/refuge/tree_0.glb"),
	preload("res://assets/graphics/refuge/tree_1.glb"),
	preload("res://assets/graphics/refuge/tree_2.glb"),
]
const POST := preload("res://assets/graphics/refuge/lamp_post.glb")
const FLAGS := preload("res://assets/graphics/refuge/bunting.glb")
const FENCES: Array[PackedScene] = [
	preload("res://assets/graphics/refuge/fence_0.glb"),
	preload("res://assets/graphics/refuge/fence_1.glb"),
]
## The length of the model of the flags.
const FLAGS_SPAN := 6.0
## One stretch of verge every so many metres, and how many before they come round
## again: the last is lost in the fog.
const APART := 7.0
const STRETCHES := 9
const VERGE := 3.3
## The wheel in its painting, in pixels.
const WHEEL_IN := Rect2i(262, 6, 186, 212)
const LAMP_GLOW := Color(0.8, 0.55, 0.33)
## How far the hill and the wheel stand. They do not move: the ride is short for them.
const HILL_AT := 46.0
const WHEEL_AT := 52.0
## The fog is thinner on them than its distance asks, or they would not be seen.
const FAR_FOG_END := 120.0
const FAR_TINT := Color(0.16, 0.16, 0.16)

var _stretches: Array[Node3D] = []
var _fog: StageDef


func build(fog: StageDef) -> void:
	_fog = fog
	var rng := RandomNumberGenerator.new()
	rng.seed = 153
	_painting(HILL, 24.0, Vector3(0.0, -3.5, -HILL_AT), 0.4)
	# Only the wheel, without the booth and the ground painted by it.
	var wheel := WHEEL.get_image()
	if wheel.is_compressed():
		wheel.decompress()
	_painting(ImageTexture.create_from_image(wheel.get_region(WHEEL_IN)), 19.0, Vector3(8.0, 1.0, -WHEEL_AT), 0.0)
	for index: int in STRETCHES:
		var stretch := Node3D.new()
		add_child(stretch)
		_stretches.append(stretch)
		var side := -1.0 if index % 2 == 0 else 1.0
		if index % 3 == 1:
			_flagged(stretch)
		else:
			var tree := _piece(stretch, TREES[index % 3], Vector3(side * (VERGE + rng.randf_range(0.2, 0.9)), 0.0, 0.0))
			tree.rotation.y = rng.randf_range(0.0, TAU)
			tree.scale = Vector3.ONE * rng.randf_range(0.8, 1.1)
		var fence := _piece(stretch, FENCES[index % 2], Vector3(-side * VERGE, 0.0, 2.0))
		fence.rotation.y = PI * 0.5 + rng.randf_range(-0.25, 0.25)
	slide(0.0)


## Puts it all where this many metres of road have left it.
func slide(traveled: float) -> void:
	for index: int in _stretches.size():
		_stretches[index].position = Vector3(0.0, Stage.GROUND_HEIGHT, -behind(index, traveled))


## How far behind the carriage a stretch is: it falls back with the ground, and past
## the last one it comes round to the carriage again.
static func behind(index: int, traveled: float) -> float:
	return fposmod(index * APART + traveled, STRETCHES * APART)


# Two posts and the flags across the road, over whoever walks on it.
func _flagged(stretch: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		var post := _piece(stretch, POST, Vector3(side * VERGE, 0.0, 0.0))
		# The arm with the lamp reaches over the road.
		post.rotation.y = PI if side > 0.0 else 0.0
		post.scale = Vector3.ONE * 1.25
	var flags := _piece(stretch, FLAGS, Vector3(-VERGE, 3.2, 0.0))
	flags.scale = Vector3(2.0 * VERGE / FLAGS_SPAN, 1.0, 1.0)


func _piece(parent: Node3D, scene: PackedScene, at: Vector3) -> Node3D:
	var piece := scene.instantiate() as Node3D
	piece.position = at
	parent.add_child(piece)
	var meshes := piece.find_children("*", "MeshInstance3D", true, false)
	if piece is MeshInstance3D:
		meshes.append(piece)
	for mesh: MeshInstance3D in meshes:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface: int in mesh.mesh.get_surface_count():
			var paint := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
			var lamp := scene == POST and mesh.name.begins_with("red_")
			mesh.set_surface_override_material(surface, _material(null if lamp else paint.albedo_texture, LAMP_GLOW if lamp else paint.albedo_color))
	return piece


func _material(image: Texture2D, tint: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = PieceShader
	if image != null:
		material.set_shader_parameter(&"image", image)
	material.set_shader_parameter(&"tint", tint)
	material.set_shader_parameter(&"fog_color", _fog.fog_color)
	material.set_shader_parameter(&"fog_begin", _fog.fog_begin)
	material.set_shader_parameter(&"fog_end", _fog.fog_end)
	return material


# `at` is the middle of its foot, over the ground; `fade` is how much of it, from the
# foot up, thins out.
func _painting(image: Texture2D, height: float, at: Vector3, fade: float) -> void:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(height * image.get_width() / image.get_height(), height)
	var painting := MeshInstance3D.new()
	painting.mesh = mesh
	var material := Stage.panel_material(image, FAR_TINT, _fog)
	material.set_shader_parameter(&"edge_fade", Vector2(0.0, fade))
	material.set_shader_parameter(&"fog_end", FAR_FOG_END)
	painting.material_override = material
	painting.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	painting.position = at + Vector3(0.0, Stage.GROUND_HEIGHT + height * 0.5, 0.0)
	add_child(painting)
