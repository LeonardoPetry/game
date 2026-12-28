# The theater's curtain on its way down (card #179): gathered in swags under the valance
# with none of it wound, whole down to the counter with all of it. The cloth is made again
# at each height, because gathered it is thicker and its hem hangs in swags: stretched, a
# flat one read as a red wall growing.
# Its picture is arte/cenarios/feira/originais/pano_teatro.png (card #169).
# Left out on purpose: the two sides tied back and the valance, which are the booth's
# (tools/blender/stops.py, theater_dressing).
class_name TheaterCurtain
extends MeshInstance3D

const CLOTH := preload("res://assets/graphics/stop/feira/curtain.png")
## The mouth of the booth it closes, in metres.
const WIDE := 2.62
const TALL := 1.72
## The share of it that shows gathered up, at the top.
const GATHERED := 0.1
const COLUMNS := 72
const ROWS := 14
const FOLDS := 15.0
const SWAGS := 4.0
## How far the cloth stands out of its plane, whole and gathered.
const FOLD_DEPTH := 0.035
const GATHER_DEPTH := 0.1

var _down := -1.0


func _init() -> void:
	name = "Curtain"
	mesh = ArrayMesh.new()
	layers = RefugeCamp.LAYERS
	var material := StandardMaterial3D.new()
	material.albedo_texture = CLOTH
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	material_override = material
	WorldView.mark_accent(self)
	lower(0.0)


## How far down it is, from 0 to 1.
func down() -> float:
	return _down


## Lowers it to this share of its way.
func lower(share: float) -> void:
	if is_equal_approx(share, _down):
		return
	_down = share
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for row: int in ROWS + 1:
		for column: int in COLUMNS + 1:
			var at := Vector2(column / float(COLUMNS), row / float(ROWS))
			points.append(point_at(at, share))
			var across := point_at(at + Vector2(0.002, 0.0), share) - point_at(at - Vector2(0.002, 0.0), share)
			var along := point_at(at + Vector2(0.0, 0.01), share) - point_at(at - Vector2(0.0, 0.01), share)
			normals.append(along.cross(across).normalized())
			# Gathered, the lower part of the cloth is what hangs in sight.
			uvs.append(Vector2(at.x, 1.0 - (1.0 - at.y) * lerpf(GATHERED * 2.0, 1.0, share)))
	var indices := PackedInt32Array()
	for row: int in ROWS:
		for column: int in COLUMNS:
			var corner := row * (COLUMNS + 1) + column
			var under := corner + COLUMNS + 1
			for index: int in [corner, corner + 1, under, corner + 1, under + 1, under]:
				indices.append(index)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var cloth := mesh as ArrayMesh
	cloth.clear_surfaces()
	cloth.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## Where a bit of the cloth is, from the middle of its top: across it and down it, both
## from 0 to 1, with this share of it down.
static func point_at(at: Vector2, share: float) -> Vector3:
	var gathered := 1.0 - share
	var swag := absf(sin(at.x * PI * SWAGS))
	var hem := lerpf(GATHERED, 1.0, share) * TALL + swag * 0.16 * gathered * smoothstep(0.0, 0.15, gathered)
	var fold := sin(at.x * TAU * FOLDS + sin(at.y * 5.0) * 0.5)
	var out := FOLD_DEPTH * fold * lerpf(0.5, 1.0, at.y)
	out += GATHER_DEPTH * gathered * sin(at.y * PI) * (0.6 + 0.4 * sin(at.y * 21.0))
	return Vector3((at.x - 0.5) * WIDE, -at.y * minf(hem, TALL), out)
