# A rope drawn as a strip that faces whoever looks, as wide on the screen near as far:
# the hook's (hook_view.gd) and the curtain's (curtain_view.gd, card #179). Its points are
# in the world, so it hangs from nothing that moves.
# Left out on purpose: a rope with a body of its own, which stretches badly.
class_name RopeLine
extends MeshInstance3D

const HEMP := Color(0.46, 0.36, 0.25)
## Its width as a share of the distance from the lens.
const WIDTH := 0.0035
const STEPS := 14

var _strip := ImmediateMesh.new()


func _init() -> void:
	name = "Rope"
	mesh = _strip
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = material


func clear() -> void:
	_strip.clear_surfaces()


## Hangs it between two points, with this much slack for its length.
func hang(from: Vector3, to: Vector3, slack: float, eye: Vector3) -> void:
	var points := PackedVector3Array()
	var length := from.distance_to(to)
	for step: int in STEPS + 1:
		var at := step / float(STEPS)
		points.append(from.lerp(to, at) + Vector3.DOWN * (4.0 * at * (1.0 - at) * slack * length))
	lay(points, HEMP, eye)


## Lays it along these points.
func lay(points: PackedVector3Array, color: Color, eye: Vector3, width := 1.0) -> void:
	_strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for index: int in points.size():
		var along := points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]
		var to_eye := eye - points[index]
		var side := along.cross(to_eye).normalized() * (WIDTH * width * 0.5 * to_eye.length())
		for edge: Vector3 in [points[index] - side, points[index] + side]:
			_strip.surface_set_color(color)
			_strip.surface_add_vertex(edge)
	_strip.surface_end()
