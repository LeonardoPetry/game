# The map held in both hands before the eyes (card #137): a sheet of parchment
# with its folds, lit by whatever lights the cabin or the camp, with a gloved
# hand on each side, the thumb over the paper and the fingers behind it. It goes
# up and down with the map's screen (game/map/map.gd), which writes the names
# over it where to_screen says.
# It is a child of the player's eyes, and looks the same wherever they are: a
# narrower lens (the window's) shrinks it as much as it magnifies, and what
# stands nearer than the arms' reach (a wall, the door) does not cut it.
class_name MapSheet
extends Node3D

## The sheet, in metres, and where its middle is held before the eyes.
const SIZE := Vector2(0.62, 0.3875)
const HELD := Vector3(0.0, 0.0, -0.335)
const LOWERED := Vector3(0.0, -0.42, -0.22)
const TILT := deg_to_rad(-7.0)
const RAISE_SECONDS := 0.45
## The lens the sizes above were chosen in: the walking player's.
const LENS := deg_to_rad(70.0)
## How near the sheet, the ring and the hands are drawn, against where they are:
## the same for all, or one would show through the other.
const DRAWN_NEAR := 0.02
const PIXELS := Vector2i(960, 600)
const HAND := preload("res://assets/graphics/player/open_hand.glb")
const GLOVE := preload("res://assets/graphics/player/open_glove.tres")
const RED := Color("#BC4F3D")
## Under the glove's thumb, where it parts from the palm: the paper's edge goes
## in there.
const GRIP := Vector3(-0.055, 0.028, -0.060)
const SEEN_BY_ITSELF := 0.32
const UNLIT := Color(0.4, 0.4, 0.4)
const COLUMNS := 32
const ROWS := 16

var paper := MapPaper.new()
var raised := false
## There is light to read by: without it the parchment shows only what the night does.
var lit := true:
	set(value):
		lit = value
		_mark.visible = value
		if _paper_material != null:
			_paper_material.emission_energy_multiplier = SEEN_BY_ITSELF if value else 0.0
			_paper_material.albedo_color = Color.WHITE if value else UNLIT
## The carriage's point, in the sheet's units, ringed in red.
var carriage := Vector2.INF:
	set(value):
		if value != carriage:
			carriage = value
			_mark.mesh = _ring(value) if value != Vector2.INF else null

var _share := 0.0
var _hands: Array[Node3D] = []
var _screen := SubViewport.new()
var _paper_material: StandardMaterial3D
var _sheet := MeshInstance3D.new()
# Apart from the sheet: only it is marked for the red, or the parchment's own
# browns came out speckled with it.
var _mark := MeshInstance3D.new()


func _init() -> void:
	visible = false
	_screen.size = PIXELS
	_screen.size_2d_override = Vector2i(MapPaper.SHEET)
	_screen.size_2d_override_stretch = true
	_screen.transparent_bg = true
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_screen.add_child(paper)
	add_child(_screen)
	_sheet.mesh = _bent()
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The camp's lights only reach what is on its layer.
	_sheet.layers = RefugeCamp.LAYERS
	add_child(_sheet)
	var red := StandardMaterial3D.new()
	red.albedo_color = RED
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.cull_mode = BaseMaterial3D.CULL_DISABLED
	_draw_near(red)
	_mark.material_override = red
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	WorldView.mark_accent(_mark)
	add_child(_mark)
	# Lit a little more than the hand at the door, being so near and under no
	# lantern.
	var glove := GLOVE.duplicate() as StandardMaterial3D
	_draw_near(glove)
	glove.albedo_color = Color(1.0, 1.0, 1.0)
	glove.emission_energy_multiplier = 0.4
	for side: float in [-1.0, 1.0]:
		var hand := HAND.instantiate() as Node3D
		hand.transform = _hold(side)
		add_child(hand)
		for mesh: MeshInstance3D in hand.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = glove
			mesh.layers = RefugeCamp.LAYERS
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			WorldView.cover_accent(mesh, DRAWN_NEAR)
		_hands.append(hand)


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_texture = _screen.get_texture()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	# With a flame lit it is never too dark to read: a little of it is seen by itself.
	material.emission_enabled = true
	material.emission_texture = _screen.get_texture()
	material.emission_energy_multiplier = SEEN_BY_ITSELF if lit else 0.0
	material.albedo_color = Color.WHITE if lit else UNLIT
	_paper_material = material
	_draw_near(material)
	_sheet.material_override = material
	WorldView.cover_accent(_sheet, DRAWN_NEAR)


func _process(delta: float) -> void:
	_share = move_toward(_share, 1.0 if raised else 0.0, delta / RAISE_SECONDS)
	visible = _share > 0.0
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED
	var eased := smoothstep(0.0, 1.0, _share)
	transform = _before_eyes(LOWERED.lerp(HELD, eased), lerpf(deg_to_rad(-70.0), TILT, eased))


## How far up it is, for what is written over it: none until almost there.
func held_share() -> float:
	return smoothstep(0.85, 1.0, _share)


## Where a point of the sheet (MapPaper.SHEET units) is on the screen, once the
## map is held up.
func to_screen(at: Vector2) -> Vector2:
	var eyes := get_parent() as Camera3D
	if eyes == null:
		return at
	var place := _before_eyes(HELD, TILT) * _bend(at / MapPaper.SHEET - Vector2(0.5, 0.5))
	return eyes.unproject_position(eyes.global_transform * place)


# This place and tilt before the eyes, narrowed as much as their lens magnifies,
# so the picture is the same in every lens, also while one turns into another.
func _before_eyes(at: Vector3, tilt: float) -> Transform3D:
	var eyes := get_parent() as Camera3D
	var narrowed := tan(deg_to_rad(eyes.fov) * 0.5) / tan(LENS * 0.5) if eyes != null else 1.0
	return Transform3D(Basis.from_scale(Vector3(narrowed, narrowed, 1.0))) * Transform3D(Basis.from_euler(Vector3(tilt, 0.0, 0.0)), at)


static func _draw_near(material: BaseMaterial3D) -> void:
	material.use_z_clip_scale = true
	material.z_clip_scale = DRAWN_NEAR


# A point of the sheet, from -0.5 to 0.5 each way, on the bent paper: it bows
# between the hands, and its folds stand out a little.
func _bend(at: Vector2) -> Vector3:
	var deep := 0.030 * (at.x * at.x * 4.0) - 0.010 * cos(at.y * PI)
	for fold: float in [-0.25, 0.0, 0.25]:
		deep += 0.004 * exp(-pow((at.x - fold) / 0.03, 2.0))
	return Vector3(at.x * SIZE.x, -at.y * SIZE.y, deep)


# The glove (a right hand, fingers up and palm away from the eyes) turned to
# hold a side of the sheet: the palm to the eyes, the fingers inward along the
# paper's own bend, and tipped so that all four stay just behind it: measured on
# this glove, 4 mm at the nearest.
func _hold(side: float) -> Transform3D:
	var at := Vector2(0.470, 0.06)
	var lean := deg_to_rad(24.0)
	var fingers := Vector3(0.0, cos(lean), -sin(lean))
	var palm := Vector3(0.0, -sin(lean), -cos(lean))
	var from := Basis(fingers, palm, fingers.cross(palm))
	var inward := (_bend(at - Vector2(0.06, 0.0)) - _bend(at)).normalized()
	var facing := inward.cross(Vector3.DOWN).normalized()
	var fingers_to := inward.rotated(facing, deg_to_rad(-20.0))
	var palm_to := facing.rotated(fingers_to, deg_to_rad(-22.0))
	var to := Basis(fingers_to, palm_to, fingers_to.cross(palm_to))
	var turn := to * from.inverse()
	var held := Transform3D(turn, _bend(at) - turn * GRIP)
	return held if side > 0.0 else Transform3D(Basis.from_scale(Vector3(-1.0, 1.0, 1.0))) * held


# A ring drawn twice round by an unsteady hand, just over the paper.
func _ring(at: Vector2) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in 65:
		var turn := TAU * i / 30.0
		var out := Vector2(cos(turn) * 1.35, sin(turn) * 0.85)
		var reach := 12.0 + 1.6 * sin(turn * 0.5 + 1.0) + 0.7 * sin(turn * 3.0)
		for edge: float in [-1.4, 1.4]:
			var spot := (at + out * (reach + edge)) / MapPaper.SHEET - Vector2(0.5, 0.5)
			tool.add_vertex(_bend(spot) + Vector3(0.0, 0.0, 0.0015))
	return tool.commit()


func _bent() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in ROWS + 1:
		for column: int in COLUMNS + 1:
			var uv := Vector2(float(column) / COLUMNS, float(row) / ROWS)
			tool.set_uv(uv)
			tool.add_vertex(_bend(uv - Vector2(0.5, 0.5)))
	for row: int in ROWS:
		for column: int in COLUMNS:
			var i := row * (COLUMNS + 1) + column
			for corner: int in [i, i + 1, i + COLUMNS + 1, i + 1, i + COLUMNS + 2, i + COLUMNS + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()
