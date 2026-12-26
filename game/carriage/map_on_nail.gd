# The map on its nail by the door (card #170; docs/run.md, section 3): a folded parchment
# the sight finds and the player takes with both hands, to read (game/map/map.gd). While it
# is held only the nail is there. Hung back, it is always here: which hand has it is the
# screen's alone, as the lantern's is, and is in no save (docs/arquitetura.md).
# Left out on purpose: what the story may do to it (an impostor's false road, the carriage
# eating it), which would be the core's.
class_name MapOnNail
extends Node3D

const SHEET := Vector2(0.2, 0.26)
const FOLDS := 3
const NAIL := Color(0.09, 0.08, 0.08)

## The player has it: the nail is bare.
var taken := false:
	set(value):
		taken = value
		_sheet.visible = not value
		_pick.collision_layer = 0 if value else CabinWalker.USABLE

var _sheet := Node3D.new()
var _pick := Area3D.new()


func _init() -> void:
	_sheet.name = "Sheet"
	add_child(_sheet)
	_pick.name = "Pick"
	_pick.collision_layer = CabinWalker.USABLE
	_pick.collision_mask = 0
	_pick.monitoring = false
	_pick.monitorable = false
	_pick.set_meta(&"use", CabinPosts.MAP)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(SHEET.x + 0.06, SHEET.y + 0.08, 0.08)
	shape.shape = box
	_pick.add_child(shape)
	add_child(_pick)


func _ready() -> void:
	var parchment := StandardMaterial3D.new()
	parchment.albedo_color = Color("#a5815f")
	parchment.roughness = 1.0
	parchment.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ink := parchment.duplicate() as StandardMaterial3D
	ink.albedo_color = Color("#3a2418")
	# Folded in strips that do not lie quite flat, so the lantern shades each apart.
	for fold: int in FOLDS:
		var strip := QuadMesh.new()
		strip.size = Vector2(SHEET.x / FOLDS + 0.002, SHEET.y)
		var lean := 0.28 if fold % 2 == 0 else -0.28
		_add(_sheet, strip, parchment, Vector3((fold - 1) * SHEET.x / FOLDS, 0.0, 0.012), lean)
	# A road across it, from the gate to a cross: a map, from the door.
	for step: int in 6:
		var dash := QuadMesh.new()
		dash.size = Vector2(0.014, 0.004)
		var along := (step - 2.5) * 0.027
		_add(_sheet, dash, ink, Vector3(along, 0.03 * sin(along * 24.0) - 0.02, 0.025), 0.0)
	var nail := CylinderMesh.new()
	nail.top_radius = 0.006
	nail.bottom_radius = 0.004
	nail.height = 0.05
	var iron := StandardMaterial3D.new()
	iron.albedo_color = NAIL
	_add(self, nail, iron, Vector3(0.0, SHEET.y * 0.5 - 0.015, 0.025), 0.0).rotation.x = PI * 0.5


func _add(parent: Node3D, mesh: Mesh, material: Material, at: Vector3, lean: float) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	part.rotation.y = lean
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part
