# The rope beside a side window (card #168; docs/run.md, section 3): at a crossroads each
# window shows a road, and the player pulls the rope by it to have the carriage turn that
# way. With only one way ahead, either rope sends the carriage on.
# It hangs in the same place whether it does anything or not, so it is learnt as a thing of
# the cabin. What it does is asked of the core each time (RunRules.way_by), never kept: a
# second pull on the way finds no road and does nothing.
# Decoration but for the pick (game/carriage/posts.gd): the road is the core's.
# Left out on purpose: the horses, and what pulls the carriage, which nobody has told yet
# (docs/lore.md).
class_name WindowRope
extends Node3D

## How far the pull brings it down, in metres, and how long it goes down and back.
const PULL := 0.11
const DOWN_SECONDS := 0.16
const BACK_SECONDS := 0.7
const LENGTH := 0.86
## How far it swings by itself, in radians, and how long each way.
const SWING := 0.09
const SWING_SECONDS := 0.45
const THICK := 0.0085
## How long the pick is, up from the knot: the hand goes to the end of it.
const PICK := 0.5
const HEMP := Color(0.36, 0.27, 0.19)

## By the left window, not the right one.
@export var left := false

var _cord: Node3D
var _pull: Tween
var _swing: Tween


func _ready() -> void:
	_cord = Node3D.new()
	_cord.name = "Cord"
	add_child(_cord)
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = HEMP
	hemp.roughness = 1.0
	# Longer than it shows: what the pull brings down comes from the ceiling's hole.
	_part(CylinderMesh.new(), Vector2(THICK, LENGTH + PULL), Vector3(0.0, PULL * 0.5, 0.0), hemp)
	var end := -LENGTH * 0.5
	_part(SphereMesh.new(), Vector2(THICK * 2.5, 0.046), Vector3(0.0, end, 0.0), hemp)
	for strand: int in 5:
		var turn := TAU * strand / 5.0
		var out := Vector3(cos(turn), 0.0, sin(turn)) * 0.011
		var loose := _part(CylinderMesh.new(), Vector2(0.0035, 0.09), Vector3(0.0, end - 0.06, 0.0) + out, hemp)
		loose.rotation = Vector3(out.z, 0.0, -out.x) * -16.0
	var pick := Area3D.new()
	pick.name = "Pick"
	pick.collision_layer = CabinWalker.USABLE
	pick.collision_mask = 0
	pick.monitoring = false
	pick.monitorable = false
	pick.set_meta(&"use", CabinPosts.LEFT_ROPE if left else CabinPosts.RIGHT_ROPE)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.12, PICK, 0.13)
	shape.shape = box
	shape.position.y = -LENGTH * 0.5 - 0.1 + PICK * 0.5
	pick.add_child(shape)
	add_child(pick)


## Down and back, with the hand that pulled it.
func pull() -> void:
	if _pull != null:
		_pull.kill()
	_pull = create_tween()
	_pull.tween_property(_cord, ^"position:y", -PULL, DOWN_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_pull.tween_property(_cord, ^"position:y", 0.0, BACK_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## Swings by itself, this much, for whoever does not know what leads on (card #181).
func stir(strength: float) -> void:
	if _swing != null:
		_swing.kill()
	_swing = create_tween()
	for turn: float in [1.0, -0.8, 0.55, -0.3, 0.0]:
		_swing.tween_property(_cord, ^"rotation:x", SWING * strength * turn, SWING_SECONDS).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


func stirring() -> bool:
	return _swing != null and _swing.is_running()


func _part(mesh: PrimitiveMesh, size: Vector2, at: Vector3, material: Material) -> MeshInstance3D:
	if mesh is CylinderMesh:
		(mesh as CylinderMesh).top_radius = size.x
		(mesh as CylinderMesh).bottom_radius = size.x
		(mesh as CylinderMesh).radial_segments = 7
		(mesh as CylinderMesh).rings = 1
	else:
		(mesh as SphereMesh).radius = size.x
		(mesh as SphereMesh).radial_segments = 8
		(mesh as SphereMesh).rings = 5
	mesh.set(&"height", size.y)
	mesh.material = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	_cord.add_child(part)
	return part
