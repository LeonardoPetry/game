# The Apresentador on the road behind the carriage (card #153): a provisional
# silhouette, tall and thin with a top hat, of plain shapes in one dark tone. He
# walks and claps, or stops and bows; the face is not there to see.
# He is as far as the pursuit says, and the road's own fog takes his colour with
# the distance, never whole: he has to be found far away.
# Provisional: the figure and its poses are card #161's.
class_name PursuerFigure
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
## Where he stands with no time left, and how far he is for each second of it.
const AT_DOOR := 2.6
## Off the middle of the road, on the side the gap of the door shows.
const BESIDE := 0.3
const METRES_PER_SECOND := 0.36
const NEAR_TONE := Color(0.018, 0.015, 0.016)
## Of the fog's colour, how much he takes at the far end.
const FOG_SHARE := 0.45
const FOG := Color(0.205, 0.159, 0.113)
const BOW_ANGLE := deg_to_rad(72.0)
const BOW_RATE := 3.0
const STRIDE_RATE := 2.6

## The clap under way, from 0 (hands apart) to 1 (together).
var clap := 0.0

var _tone := StandardMaterial3D.new()
var _bow := 0.0
var _time := 0.0
var _hips := Node3D.new()
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []


func _ready() -> void:
	_tone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hips.position.y = 1.15
	add_child(_hips)
	for side: float in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.1 * side, 1.15, 0.0)
		add_child(leg)
		_part(leg, _tube(0.05, 0.07, 1.15), Vector3(0.0, -0.575, 0.0))
		_legs.append(leg)
	# The coat, flared below the hips, the chest, the neck and the head with its hat.
	_part(_hips, _tube(0.17, 0.27, 0.55), Vector3(0.0, -0.18, 0.0))
	_part(_hips, _tube(0.23, 0.15, 0.75), Vector3(0.0, 0.42, 0.0))
	_part(_hips, _tube(0.05, 0.06, 0.2), Vector3(0.0, 0.85, 0.0))
	_part(_hips, _tube(0.09, 0.075, 0.27), Vector3(0.0, 1.03, 0.0))
	_part(_hips, _tube(0.21, 0.21, 0.025), Vector3(0.0, 1.17, 0.0))
	_part(_hips, _tube(0.14, 0.115, 0.34), Vector3(0.0, 1.34, 0.0))
	for side: float in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(0.23 * side, 0.74, 0.0)
		_hips.add_child(shoulder)
		_part(shoulder, _tube(0.045, 0.035, 0.95), Vector3(0.0, -0.475, 0.0))
		_arms.append(shoulder)


## Puts him this many seconds away, walking or bowing.
func show_at(seconds: float, bowing: bool, delta: float) -> void:
	position = Vector3(BESIDE, Stage.GROUND_HEIGHT, -AT_DOOR - seconds * METRES_PER_SECOND)
	_tone.albedo_color = NEAR_TONE.lerp(FOG * FOG_SHARE, clampf(-position.z / 32.0, 0.0, 1.0))
	_bow = lerpf(_bow, 1.0 if bowing else 0.0, 1.0 - exp(-BOW_RATE * delta))
	clap = maxf(clap - delta * 3.0, 0.0)
	if not bowing:
		_time += delta
	# Toward the carriage, which is at +z of him.
	_hips.rotation.x = BOW_ANGLE * _bow
	for index: int in 2:
		var side := -1.0 if index == 0 else 1.0
		_legs[index].rotation.x = sin(_time * STRIDE_RATE) * 0.3 * side * (1.0 - _bow)
		var apart := lerpf(0.75, -0.24, clap)
		# Bowing, one arm goes out to the side and the other across the waist.
		var bowed := Vector3(-0.2, 0.0, 1.35) if index == 0 else Vector3(-1.2, 0.0, 0.7)
		_arms[index].rotation = Vector3(-1.45, 0.0, apart * side).lerp(bowed, _bow)


func _tube(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 10
	return mesh


func _part(parent: Node3D, mesh: Mesh, at: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _tone
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position = at
	parent.add_child(part)
