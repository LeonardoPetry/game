# The grafts the carriage grew (cards #164 and #165; tools/blender/grafts.py): the eye
# in the door's wall and the arm by the hatch. The rules own the gaze and the catches;
# here they only become a look, a lid and a gesture.
#
# The eye is shut until it has something to look at: the road, to the side, or the
# player. The arm waits with its palm up. What it keeps it closes its hand on and
# takes up into the wood.
# Left out on purpose: any shadow of theirs, which the lantern, so close, would throw
# over half the cabin.
class_name CabinGrafts
extends Node3D

const EYE := preload("res://assets/graphics/grafts/eye.glb")
const ARM := preload("res://assets/graphics/grafts/arm.glb")
## Clear of the periscope, seen from the middle of the cabin, and over the map's nail.
## Its back is open: any nearer, a gap shows between it and the planks.
const EYE_AT := Vector3(-0.88, 1.5, -0.985)
## Between the hatch and the door's wall, clear of the rope by the window.
const ARM_AT := Vector3(0.72, 1.895, -0.2)
## How far each lid turns from shut, in radians: the upper goes up, the lower down.
const LID_OPEN := 0.62
## Where it looks when it looks at the road: past the side of the carriage, away from
## the player, wherever they stand.
const ROAD_GAZE := Vector3(-0.62, 0.0, 0.78)
## Past these, aside and down, the pupil would go under the wood: the opening is low,
## and the player is always below it.
const GAZE_ASIDE := 0.62
const GAZE_DOWN := 0.3
## How bent the elbow waits, and how much more it folds to put away, in radians.
const ELBOW_BENT := 1.35
const ELBOW_FOLDED := 0.95
const FINGERS: Array[String] = ["Index", "Middle", "Ring", "Little"]
const KEEP_SECONDS := 2.6

## Whose eyes the gesture waits for.
var walker: CabinWalker

var _eye: Node3D
var _ball: Node3D
var _lids: Array[Node3D] = []
var _arm: Node3D
var _bones: Skeleton3D
var _elapsed := 0.0
var _open := 0.0
var _gaze := ROAD_GAZE
## A catch it kept and the player has not seen it put away yet.
var _kept := false
## How far the gesture went, 0 to 1.
var _keeping := 1.0


func _ready() -> void:
	name = "Grafts"
	Game.state_changed.connect(_refresh)
	Game.fact_recorded.connect(_on_fact)
	_refresh()


func _refresh() -> void:
	var token := Game.rules.graft if Game.rules != null else &""
	if token == ChooseGraft.LAMP and _eye == null:
		_build_eye()
	if token == ChooseGraft.GLOVE and _arm == null:
		_build_arm()
	if _eye != null:
		_eye.visible = token == ChooseGraft.LAMP
	if _arm != null:
		_arm.visible = token == ChooseGraft.GLOVE
	if token != ChooseGraft.GLOVE:
		_kept = false
		_keeping = 1.0
	set_process(token == ChooseGraft.LAMP or token == ChooseGraft.GLOVE)


func _on_fact(fact: Fact) -> void:
	if fact.type == FactTypes.ARM_KEPT:
		_kept = true


func _process(delta: float) -> void:
	if Game.rules == null:
		return
	_elapsed += delta
	var camera := get_viewport().get_camera_3d()
	if _eye != null and _eye.visible:
		_look(camera, delta)
	if _arm != null and _arm.visible:
		if _kept and _is_seen(camera):
			_kept = false
			_keeping = 0.0
		_keeping = minf(1.0, _keeping + delta / KEEP_SECONDS)
		_pose_arm()


func _look(camera: Camera3D, delta: float) -> void:
	var inward := Game.rules.eye_inward
	var awake := Game.rules.ringmaster_bows() or inward
	_open = move_toward(_open, 1.0 if awake else 0.0, delta * 3.0)
	var blink := 1.0 - pow(maxf(cos(_elapsed * 1.5), 0.0), 90.0)
	var turn := LID_OPEN * smoothstep(0.0, 1.0, _open) * blink
	_lids[0].rotation.x = -turn
	_lids[1].rotation.x = turn
	var gaze := ROAD_GAZE
	if inward and camera != null:
		gaze = _eye.to_local(camera.global_position) - _ball.position
	var aside := clampf(atan2(gaze.x, gaze.z), -GAZE_ASIDE, GAZE_ASIDE)
	var up := clampf(atan2(gaze.y, Vector2(gaze.x, gaze.z).length()), -GAZE_DOWN, GAZE_DOWN)
	gaze = Vector3(sin(aside) * cos(up), sin(up), cos(aside) * cos(up))
	_gaze = _gaze.slerp(gaze, minf(1.0, delta * 6.0)).normalized()
	_ball.basis = Basis.looking_at(_gaze, Vector3.UP, true)


func _is_seen(camera: Camera3D) -> bool:
	# Not through the lens of the hook or the periscope, nor from the camp, nor behind a
	# sheet that covers the view.
	if walker == null or camera != walker.eyes or walker.outside() or walker.covered:
		return false
	return camera.is_position_in_frustum(_arm.to_global(Vector3(0.0, -0.25, -0.35)))


# Waiting, it breathes and the fingers move one after the other. Keeping, the hand
# closes, the elbow folds up to the wood, and it comes back open.
func _pose_arm() -> void:
	var grip := smoothstep(0.0, 0.18, _keeping) * (1.0 - smoothstep(0.8, 1.0, _keeping))
	var fold := smoothstep(0.18, 0.45, _keeping) * (1.0 - smoothstep(0.66, 0.92, _keeping))
	var breath := sin(_elapsed * 1.3)
	_bend("Upper", Vector3(0.05 * breath - 0.25 * fold, 0.0, 0.04 * sin(_elapsed * 0.7)))
	_bend("Fore", Vector3(ELBOW_BENT + 0.06 * breath + ELBOW_FOLDED * fold, 0.0, 0.0))
	_bend("Hand", Vector3(-0.3 + 0.08 * sin(_elapsed * 1.3 - 0.8) + 0.5 * grip, 0.0, 0.0))
	for index: int in FINGERS.size():
		var stir := 0.12 * maxf(0.0, sin(_elapsed * 1.9 - index * 0.55))
		_bend(FINGERS[index] + "1", Vector3(lerpf(0.22 + stir, 1.25, grip), 0.0, 0.0))
		_bend(FINGERS[index] + "2", Vector3(lerpf(0.3 + stir, 1.35, grip), 0.0, 0.0))
	_bend("Thumb1", Vector3(lerpf(0.1, 0.6, grip), 0.0, lerpf(0.0, 0.45, grip)))
	_bend("Thumb2", Vector3(lerpf(0.1, 0.5, grip), 0.0, lerpf(0.0, 0.4, grip)))


# Turns a bone from its rest round the axes of the arm, not its own.
func _bend(bone_name: String, angles: Vector3) -> void:
	var bone := _bones.find_bone(bone_name)
	var rest := _bones.get_bone_global_rest(bone).basis.orthonormalized()
	var turn := rest.inverse() * Basis.from_euler(angles) * rest
	_bones.set_bone_pose_rotation(bone, (_bones.get_bone_rest(bone).basis.orthonormalized() * turn).get_rotation_quaternion())


func _build_eye() -> void:
	_eye = EYE.instantiate() as Node3D
	_eye.position = EYE_AT
	add_child(_eye)
	_ball = _eye.find_child("Ball", true, false) as Node3D
	_lids = [_eye.find_child("LidUpper", true, false) as Node3D, _eye.find_child("LidLower", true, false) as Node3D]
	_dress(_eye.find_child("Socket", true, false), _paint(preload("res://assets/graphics/grafts/eye_socket.png")))
	var lid := _paint(preload("res://assets/graphics/grafts/eye_lid.png"))
	for one: Node3D in _lids:
		_dress(one, lid)
	# The flame of the lamp it came from is still in it.
	var glass := _paint(preload("res://assets/graphics/grafts/eye_ball.png"))
	glass.emission_enabled = true
	glass.emission_texture = preload("res://assets/graphics/grafts/eye_glow.png")
	glass.emission_energy_multiplier = 1.0
	_dress(_ball, glass)


func _build_arm() -> void:
	_arm = ARM.instantiate() as Node3D
	_arm.position = ARM_AT
	add_child(_arm)
	_bones = _arm.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_dress(_arm, _paint(preload("res://assets/graphics/grafts/arm_albedo.png")))
	_pose_arm()


static func _paint(image: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = image
	material.roughness = 0.8
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return material


static func _dress(model: Node, material: Material) -> void:
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.append(model)
	for mesh: MeshInstance3D in meshes:
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Keeps the red of the refuge's fire and of the road behind them off the wood.
		var cover := WorldView.cover_accent(mesh)
		if mesh.skin != null:
			cover.skin = mesh.skin
			cover.skeleton = cover.get_path_to(mesh.get_node(mesh.skeleton))
