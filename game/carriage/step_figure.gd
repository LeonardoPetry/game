# The body of one who rides on the step (card #229, game/carriage/step_riders.gd): a
# visitor's model on their feet, moved bone by bone. The feet stay on the board and
# the hands on the rail (or one of them, with whatever they carry at the chest in the
# other arm); the hips, the back and the knees take the road between the two, so the
# weight is seen to hang from the arms. The head is turned to the window.
# Decoration (docs/arquitetura.md, section 6): it touches no rule, and its generator
# is its own. It never asks the nature: a human and an impostor hang on alike.
# Spaces: the model faces -Z, its left on -X. Where it stands and what it holds are
# in the space of the node it is in, the carriage's.
# Left out on purpose: fingers that close, which have no bones; and what comes of the
# weather.
class_name StepFigure
extends Node3D

const Exterior := preload("res://game/carriage/carriage_exterior.gd")
const Portrait := preload("res://game/door/portrait.gd")
const SIDES: Array[String] = ["L", "R"]
## What the night leaves of their paint, and how much of it shows with no light at
## all: black, they would be holes in the window's view with the lantern out.
const NIGHT := Color(0.8, 0.78, 0.76)
const GLIMMER := 0.09
## How far the feet stand from the middle, and one ahead of the other.
const STANCE := Vector2(0.1, 0.05)
## How far the hips drop with the knees a little bent, and how far they are ahead of
## the feet, nearer the rail.
const CROUCH := 0.035
const HIPS_AHEAD := 0.05
## The back's lean to what they hold, in radians, for who stands straight.
const LEAN := deg_to_rad(9.0)
## How the road throws them, with the carriage standing and at full speed: this much
## of the most, which is how far the hips swing (across, up, ahead), in metres, and
## how far the back does.
const STILL := 0.12
const SWING := Vector3(0.03, 0.022, 0.035)
const SWAY := deg_to_rad(5.0)
const SWING_RATE := 0.55
const SETTLE := 0.8
## How far the neck and the head turn, in radians (across, up), and the neck's share.
const LOOK := Vector2(1.35, 0.5)
const NECK_SHARE := 0.4
const HANGING := 0.37
## From the rail to the wrist over it.
const OVER_RAIL := 0.035
const BEFORE_RAIL := 0.045
## Which way the fingers go over the rail, in the carriage's space: to the wall.
const REACHES := Vector3.LEFT
## Where the arm that is not at the rail holds what they carry, in the model's space.
const CARRIES := Vector3(0.05, 0.85, -0.26)
## How they fall: how fast they turn over, in radians a second, and drift away.
const TUMBLE := 3.4
const DRIFT := Vector3(1.1, 0.0, -1.3)

## Where each hand holds, left and right, and what they look at.
var holds: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var looks_at := Vector3.ZERO
## How far they hang out over the road, in radians: straight from the heels to the
## neck, the arms long. 0 stands on the step, bent a little to the rail, and HANGING
## is all of it.
var hangs_out := 0.0
## How far they have gone over from the rail, at 0, to the strap, at 1.
var over := 0.0
## How tall they are, in metres.
var tall := 0.0

var _body: BodyDef
var _model: Node3D
var _skeleton: Skeleton3D
var _material := StandardMaterial3D.new()
# What they carry at the chest keeps the right hand.
var _carries := false
var _time := 0.0
var _swing := STILL
var _until_blink := 0.0
var _blink_left := 0.0
var _rng := RandomNumberGenerator.new()


static func of(body: BodyDef) -> StepFigure:
	var figure := StepFigure.new()
	figure._build(body)
	return figure


## Lives this many seconds, with the carriage at this share of its speed.
func advance(delta: float, pace: float) -> void:
	_time += delta
	_swing = lerpf(_swing, lerpf(STILL, 1.0, pace), 1.0 - exp(-SETTLE * delta))
	_blink(delta)
	pose()


## Falls on, this many seconds after letting go.
func fall(delta: float) -> void:
	position += DRIFT * delta
	_model.position = Vector3.UP * 0.75
	_model.rotate_x(TUMBLE * delta)
	# The turn is about the hips, not the feet.
	_model.position -= _model.basis * (Vector3.UP * 0.75)


## Points of the body that tell whether a camera sees it, in this node's space.
func ends() -> Array[Vector3]:
	return [Vector3(0.0, 1.4, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(-0.3, 1.1, 0.0), Vector3(0.3, 1.1, 0.0), Vector3(0.0, 0.5, 0.0), Vector3(-0.2, 0.0, 0.0), Vector3(0.2, 0.0, 0.0)]


## Where a bone is now, in the space of the node this is in. For the tests.
func bone_at(bone: String) -> Vector3:
	return transform * _model.transform * _skeleton.get_bone_global_pose(_bone(bone)).origin


## Whether this hand is at the rail.
func grips(side: int) -> bool:
	return side == 0 or not _carries


## Puts every bone where it is now.
func pose() -> void:
	var beat := _time * SWING_RATE * TAU
	# Two swings that never meet again, so it does not read as a loop.
	var across := (sin(beat) + 0.6 * sin(beat * 0.47 + 1.3)) / 1.6
	var ahead := (sin(beat * 0.71 + 0.8) + 0.5 * sin(beat * 1.9)) / 1.5
	var hips := _bone("hips")
	var middle := _rest(hips) + Vector3(across * SWING.x, -absf(sin(beat * 1.3)) * SWING.y, ahead * SWING.z) * _swing
	var high := _rest(hips).y
	var hanging := clampf(hangs_out / HANGING, 0.0, 1.0)
	middle += Vector3(0.0, -high * (1.0 - cos(hangs_out)) - CROUCH, high * sin(hangs_out) - HIPS_AHEAD * (1.0 - hanging))
	var roll := Basis(Vector3.BACK, across * SWAY * _swing)
	_skeleton.set_bone_global_pose(hips, Transform3D(roll * _rest_basis(hips), middle))
	var lean := lerpf(LEAN, -hangs_out, hanging) + ahead * SWAY * _swing + 0.012 * sin(TAU * _time / Portrait.BREATH_PERIOD)
	_turn("spine", Basis(Vector3.RIGHT, -lean * 0.5))
	_turn("chest", Basis(Vector3.RIGHT, -lean * 0.5) * Basis(Vector3.BACK, -across * SWAY * _swing))
	_look()
	for side: int in 2:
		_stand(side)
		if grips(side):
			_grip(side)
		else:
			_carry(side)


func _build(body: BodyDef) -> void:
	_rng.randomize()
	_time = _rng.randf() * 60.0
	_until_blink = _next_blink_gap()
	_body = body
	_model = body.model.instantiate() as Node3D
	add_child(_model)
	_material.albedo_texture = body.albedo
	_material.albedo_color = NIGHT
	_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	# The skirts are sheets, seen from inside where they open.
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.roughness = 0.9
	_material.emission_enabled = true
	_material.emission = Color.WHITE
	_material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_material.emission_texture = body.albedo
	_material.emission_energy_multiplier = GLIMMER
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _material
		# As the carriage's outside: the moon and the lightning light them, and the
		# lantern's light on the road, five times the cabin's, does not burn them white.
		mesh.layers = Exterior.SHELL_LAYER
		tall = maxf(tall, mesh.get_aabb().end.y)
		var cover := WorldView.cover_accent(mesh)
		cover.skin = mesh.skin
		cover.skeleton = cover.get_path_to(_skeleton)
	for player: AnimationPlayer in _model.find_children("*", "AnimationPlayer", true, false):
		player.free()
	# A doll at the chest stays there; flowers in the hand, or a shovel, are put away.
	var held := _bone(SeatedRider.HELD)
	var by := _skeleton.get_bone_name(_skeleton.get_bone_parent(held)) if held >= 0 else ""
	_carries = by == "chest"
	if by.begins_with("hand"):
		_put_away(held)
	_put_away(_bone(Crowd.LEANT))


func _put_away(bone: int) -> void:
	if bone >= 0:
		_skeleton.set_bone_pose_scale(bone, Vector3.ONE * 0.001)


func _look() -> void:
	var neck := _bone("neck")
	var way := transform.affine_inverse() * looks_at - _skeleton.get_bone_global_pose(_bone("head")).origin
	var drift := 0.05 * sin(_time * 0.6) + 0.03 * sin(_time * 1.7)
	var yaw := clampf(atan2(-way.x, -way.z) + drift, -LOOK.x, LOOK.x)
	var pitch := clampf(atan2(way.y, Vector2(way.x, way.z).length()), -LOOK.y, LOOK.y)
	var above := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(neck))
	var at := (above * _skeleton.get_bone_rest(neck)).origin
	_skeleton.set_bone_global_pose(neck, Transform3D(_facing(yaw * NECK_SHARE, pitch * NECK_SHARE) * _rest_basis(neck), at))
	var head := _bone("head")
	at = (_skeleton.get_bone_global_pose(neck) * _skeleton.get_bone_rest(head)).origin
	_skeleton.set_bone_global_pose(head, Transform3D(_facing(yaw, pitch) * _rest_basis(head), at))


static func _facing(yaw: float, pitch: float) -> Basis:
	return Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)


func _stand(side: int) -> void:
	var out := -1.0 if side == 0 else 1.0
	var foot := _bone("foot." + SIDES[side])
	var to := Vector3(out * STANCE.x, _rest(foot).y, _rest(foot).z - out * STANCE.y)
	_bend("thigh.", "shin.", "foot.", side, to, Vector3(out * 0.25, 0.0, -1.0))
	_skeleton.set_bone_global_pose(foot, Transform3D(Basis(Vector3.UP, -out * 0.15) * _rest_basis(foot), _skeleton.get_bone_global_pose(foot).origin))


# The hand over the rail, its fingers down on the far side.
func _grip(side: int) -> void:
	var out := -1.0 if side == 0 else 1.0
	var rail := transform.affine_inverse() * holds[side]
	var ahead := (transform.basis.inverse() * REACHES).normalized()
	_hand(side, rail + Vector3.UP * OVER_RAIL - ahead * BEFORE_RAIL, (ahead * 0.8 + Vector3.DOWN * 0.6).normalized(), (Vector3.DOWN * 0.8 - ahead * 0.6).normalized(), Vector3(out * 0.75, -1.0, 0.25))


func _carry(side: int) -> void:
	var chest := _bone("chest")
	var at := _skeleton.get_bone_global_pose(chest) * (_skeleton.get_bone_global_rest(chest).affine_inverse() * CARRIES)
	_hand(side, at, Vector3(-0.95, 0.3, 0.0).normalized(), Vector3.BACK, Vector3(1.0, -0.8, 0.0))


# The arm so that the wrist comes there, and the hand on: its fingers this way and its
# palm that way.
func _hand(side: int, wrist: Vector3, fingers: Vector3, palm: Vector3, elbow: Vector3) -> void:
	var out := -1.0 if side == 0 else 1.0
	var hand := _bone("hand." + SIDES[side])
	_bend("upperarm.", "forearm.", "hand.", side, wrist, elbow)
	# At rest the fingers go on from the forearm and the palm looks at the thigh.
	var along := (_rest(hand) - _rest(_bone("forearm." + SIDES[side]))).normalized()
	var inward := Vector3(-out, 0.0, 0.0)
	inward = (inward - along * inward.dot(along)).normalized()
	palm = (palm - fingers * palm.dot(fingers)).normalized()
	var turn := Basis(fingers.cross(palm), fingers, palm) * Basis(along.cross(inward), along, inward).inverse()
	_skeleton.set_bone_global_pose(hand, Transform3D(turn * _rest_basis(hand), _skeleton.get_bone_global_pose(hand).origin))


# Two bones to a point, the joint between them toward `pole`.
func _bend(first: String, second: String, last: String, side: int, to: Vector3, pole: Vector3) -> void:
	var upper := _bone(first + SIDES[side])
	var lower := _bone(second + SIDES[side])
	var end := _bone(last + SIDES[side])
	var from := (_skeleton.get_bone_global_pose(_skeleton.get_bone_parent(upper)) * _skeleton.get_bone_rest(upper)).origin
	var long_a := _rest(upper).distance_to(_rest(lower))
	var long_b := _rest(lower).distance_to(_rest(end))
	var way := to - from
	var far := clampf(way.length(), absf(long_a - long_b) + 0.01, (long_a + long_b) * 0.995)
	way = way.normalized()
	var along := (long_a * long_a - long_b * long_b + far * far) / (2.0 * far)
	pole = (pole - way * pole.dot(way)).normalized()
	var joint := from + way * along + pole * sqrt(maxf(long_a * long_a - along * along, 0.0))
	_skeleton.set_bone_global_pose(upper, Transform3D(_aimed(upper, lower, joint - from), from))
	_skeleton.set_bone_global_pose(lower, Transform3D(_aimed(lower, end, from + way * far - joint), joint))
	_skeleton.set_bone_global_pose(end, Transform3D(_rest_basis(end), from + way * far))


func _aimed(bone: int, next: int, way: Vector3) -> Basis:
	return Basis(Quaternion((_rest(next) - _rest(bone)).normalized(), way.normalized())) * _rest_basis(bone)


# This turn, in the model's own axes, over where the bone below carries it.
func _turn(name_: String, turn: Basis) -> void:
	var bone := _bone(name_)
	var here := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)) * _skeleton.get_bone_rest(bone)
	_skeleton.set_bone_global_pose(bone, Transform3D(turn * here.basis, here.origin))


func _rest(bone: int) -> Vector3:
	return _skeleton.get_bone_global_rest(bone).origin


func _rest_basis(bone: int) -> Basis:
	return _skeleton.get_bone_global_rest(bone).basis.orthonormalized()


func _bone(name_: String) -> int:
	return _skeleton.find_bone(name_)


func _blink(delta: float) -> void:
	var were_shut := _blink_left > 0.0
	if were_shut:
		_blink_left -= delta
	else:
		_until_blink -= delta
		if _until_blink <= 0.0:
			_blink_left = Portrait.BLINK_TIME
			_until_blink = _next_blink_gap()
	if were_shut != (_blink_left > 0.0) and _body.eyes_closed != null:
		_material.albedo_texture = _body.eyes_closed if _blink_left > 0.0 else _body.albedo
		_material.emission_texture = _material.albedo_texture


func _next_blink_gap() -> float:
	return _rng.randf_range(Portrait.BLINK_GAP.x, Portrait.BLINK_GAP.y)
