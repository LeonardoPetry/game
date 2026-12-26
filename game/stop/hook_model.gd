# The hook and the winch Matheus modelled (card #214; tools/blender/hook.py), in place
# of the lines HookView used to draw. The winch stands low in the view of the hatch and
# turns with the crank; the hook is wherever the view says, its crown on what it aims
# at and its shank toward the rope. The rope itself stays a line: it stretches.
# Left out on purpose: any light of the cabin on them, which stays below the roof
# (hook.gdshader has its own).
class_name HookModel
extends Node3D

const HOOK := preload("res://assets/graphics/hook/hook.glb")
const WINCH := preload("res://assets/graphics/hook/winch.glb")
const HOOK_PAINT := preload("res://assets/graphics/hook/hook_albedo.png")
const WINCH_PAINT := preload("res://assets/graphics/hook/winch_albedo.png")
const ModelShader := preload("res://game/stop/hook.gdshader")
## Where the rope is tied, over the crown.
const TIE := 0.382
## The hook never looks smaller than this share of its distance from the lens.
const LEAST := 0.055
## Where the winch stands from the lens, and how it is turned to show the crank.
const WINCH_AT := Vector3(0.37, -0.27, -1.75)
const WINCH_TURN := Vector3(0.22, -0.5, 0.0)
## Where the rope leaves the drum, from the winch.
const ROPE_FROM := Vector3(-0.035, 0.17, 0.0)

var _hook: Node3D
var _winch: Node3D
var _drum: Node3D
var _crank: Node3D
var _iron := _paint(HOOK_PAINT, 0.95)


# Under the lens, so the winch goes with the view.
func _ready() -> void:
	_winch = WINCH.instantiate() as Node3D
	_winch.position = WINCH_AT
	_winch.rotation = WINCH_TURN
	add_child(_winch)
	_drum = _winch.find_child("Drum", true, false) as Node3D
	_crank = _winch.find_child("Crank", true, false) as Node3D
	_hook = HOOK.instantiate() as Node3D
	_hook.top_level = true
	add_child(_hook)
	_dress(_winch, _paint(WINCH_PAINT, 1.1))
	_dress(_hook, _iron)
	visible = false


## Turns the crank and the drum to this angle, shaken this much.
func turn(angle: float, shaken: float) -> void:
	_drum.rotation.x = -angle
	_crank.rotation.x = -angle
	_winch.position = WINCH_AT + Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * 0.004 * shaken


func rope_from() -> Vector3:
	return _winch.global_transform * ROPE_FROM


## Lays the hook with its crown at a point and its shank toward another, and answers
## where the rope is tied.
func lay(point: Vector3, toward: Vector3, eye: Vector3, ready_to_catch: bool, shown: bool) -> Vector3:
	var away := eye.distance_to(point)
	var up := (toward - point).normalized()
	# In front of the lens the shank would point at it and not be seen: it leans.
	var ahead := (point - eye) / away
	up = (up.slide(ahead).normalized() - ahead * 0.35).normalized()
	var side := up.cross(ahead).normalized()
	var size := maxf(1.0, LEAST * away / TIE)
	_hook.visible = shown
	_hook.global_transform = Transform3D(Basis(side, up, side.cross(up)).rotated(up, 0.5) * size, point)
	_iron.set_shader_parameter(&"glow", 1.0 if ready_to_catch else 0.0)
	return point + up * TIE * size


static func _paint(image: Texture2D, bright: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = ModelShader
	material.set_shader_parameter(&"image", image)
	material.set_shader_parameter(&"bright", bright)
	return material


func _dress(model: Node3D, material: ShaderMaterial) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The stops have marked reds behind: the iron hides them (card #97).
		WorldView.cover_accent(mesh)
