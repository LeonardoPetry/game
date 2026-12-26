# One visitor riding on the bench (card #126): their model, seated, that
# breathes, blinks and now and then turns the head to the player.
# Decoration (docs/arquitetura.md, section 6): it touches no rule, and its
# generator is its own. It never asks the nature nor the tells: a human and an
# impostor sit alike, or the bench would give away what the door made the player
# work for.
# At the refuge's fire they sit on a log the same way (card #133,
# game/refuge/fire_circle.gd) and look at the player while they talk.
# Left out on purpose: the body's sway on the road, a mouth that moves, and the
# lightning.
class_name SeatedRider
extends Node3D

const Portrait := preload("res://game/door/portrait.gd")
## The breath lifts the chest and leans it back this much.
const BREATH_RISE := 0.007
const BREATH_LEAN := deg_to_rad(1.4)
## How far the head turns to each side, up and down. The player beside them is
## past it: the eyes, painted, do not make up the rest.
const LOOK_YAW := deg_to_rad(70.0)
const LOOK_UP := deg_to_rad(22.0)
const LOOK_DOWN := deg_to_rad(28.0)
## The neck's share of the turn; the head does the rest.
const NECK_SHARE := 0.4
## How quickly the head follows; twice over, so it starts and stops slowly.
const TURN_RATE := 4.0
## Seconds between the looks at the player, and how long each lasts.
const AWAY_SECONDS := Vector2(7.0, 16.0)
const LOOK_SECONDS := Vector2(3.0, 6.0)
## How far from straight ahead the head rests in between.
const REST_YAW := deg_to_rad(20.0)
const REST_DOWN := deg_to_rad(12.0)
## The legs and lap, for the player not to walk into them.
const LAP := AABB(Vector3(-0.18, 0.0, -0.55), Vector3(0.36, 0.9, 0.5))
const WALLS := 1
## The bone, in some bodies, of what their hands hold when seated.
const HELD := &"held"

## Where the player's eyes are, in world space.
var player_eyes := Vector3.ZERO
var looks_at_player := false
## What the head follows instead of all else, in world space, or Vector3.INF for
## nothing (card #150).
var watched := Vector3.INF
var eyes_shut := false
## The head's yaw (x, to their left positive) and pitch (y), as turned now.
var facing := Vector2.ZERO

var _body: BodyDef
var _skeleton: Skeleton3D
var _material: StandardMaterial3D
var _chest := -1
var _neck := -1
var _head := -1
# Those bones as the animation seats them, in the skeleton's space.
var _chest_rest: Transform3D
var _neck_rest: Transform3D
var _head_rest: Transform3D
var _rest_facing := Vector2.ZERO
var _easing := Vector2.ZERO
var _until_change := 0.0
var _breath_time := 0.0
var _until_blink := 0.0
var _blink_left := 0.0
var _rng := RandomNumberGenerator.new()


## The rider this body makes, seated; add it to the tree where they sit.
static func of(body: BodyDef) -> SeatedRider:
	var rider := SeatedRider.new()
	rider._build(body)
	return rider


func _process(delta: float) -> void:
	advance(delta)


## Lives this many seconds.
func advance(delta: float) -> void:
	_until_change -= delta
	if _until_change <= 0.0:
		_change_mind()
	var wanted := _rest_facing
	if watched.is_finite():
		wanted = toward(to_local(watched) - _head_rest.origin)
	elif looks_at_player:
		wanted = toward(to_local(player_eyes) - _head_rest.origin)
	var share := 1.0 - exp(-TURN_RATE * delta)
	_easing = _easing.lerp(wanted, share)
	facing = facing.lerp(_easing, share)
	_breath_time += delta
	_blink(delta)
	_pose()


## Looks at the player from now on, for this many seconds at least.
func look_for(seconds: float) -> void:
	looks_at_player = true
	_until_change = maxf(_until_change, seconds)


## Yaw and pitch of a head that looks this way (the rider faces -z), within
## what a neck turns.
static func toward(way: Vector3) -> Vector2:
	if way.is_zero_approx():
		return Vector2.ZERO
	var pitch := atan2(way.y, Vector2(way.x, way.z).length())
	return Vector2(clampf(atan2(-way.x, -way.z), -LOOK_YAW, LOOK_YAW), clampf(pitch, -LOOK_DOWN, LOOK_UP))


func _build(body: BodyDef) -> void:
	_rng.randomize()
	_body = body
	var model := body.model.instantiate() as Node3D
	add_child(model)
	_material = StandardMaterial3D.new()
	_material.albedo_texture = body.albedo
	_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	# The coat's skirt is a sheet, seen from inside where it opens.
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.roughness = 0.85
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _material
		# Keeps the red of the refuge's fire behind them off their body (card
		# #97), seated as they are.
		var cover := WorldView.cover_accent(mesh)
		cover.skin = mesh.skin
		cover.skeleton = cover.get_path_to(_skeleton)
	_chest = _skeleton.find_bone("chest")
	_neck = _skeleton.find_bone("neck")
	_head = _skeleton.find_bone("head")
	_sit(model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer)
	_chest_rest = _skeleton.get_bone_global_pose(_chest)
	_neck_rest = _skeleton.get_bone_global_pose(_neck)
	_head_rest = _skeleton.get_bone_global_pose(_head)
	add_child(_lap())
	_breath_time = _rng.randf() * Portrait.BREATH_PERIOD
	_until_blink = _next_blink_gap()
	_rest_facing = _somewhere()
	facing = _rest_facing
	_easing = facing
	_until_change = _rng.randf_range(AWAY_SECONDS.x, AWAY_SECONDS.y)


# The animation is one held pose: its keys go straight into the bones, which
# this script moves from then on.
func _sit(player: AnimationPlayer) -> void:
	var pose := player.get_animation(BodyDef.SIT)
	for track: int in pose.get_track_count():
		var bone := _skeleton.find_bone(pose.track_get_path(track).get_concatenated_subnames())
		if bone < 0:
			continue
		match pose.track_get_type(track):
			Animation.TYPE_POSITION_3D:
				_skeleton.set_bone_pose_position(bone, pose.position_track_interpolate(track, 0.0))
			Animation.TYPE_ROTATION_3D:
				_skeleton.set_bone_pose_rotation(bone, pose.rotation_track_interpolate(track, 0.0))
	player.queue_free()


func _lap() -> StaticBody3D:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = LAP.size
	shape.shape = box
	shape.position = LAP.get_center()
	var body := StaticBody3D.new()
	body.collision_layer = WALLS
	body.collision_mask = 0
	body.add_child(shape)
	return body


func _change_mind() -> void:
	looks_at_player = not looks_at_player
	var seconds := LOOK_SECONDS if looks_at_player else AWAY_SECONDS
	_until_change = _rng.randf_range(seconds.x, seconds.y)
	if not looks_at_player:
		_rest_facing = _somewhere()


func _somewhere() -> Vector2:
	return Vector2(_rng.randf_range(-REST_YAW, REST_YAW), _rng.randf_range(-REST_DOWN, 0.0))


func _blink(delta: float) -> void:
	if _blink_left > 0.0:
		_blink_left -= delta
	else:
		_until_blink -= delta
		if _until_blink <= 0.0:
			_blink_left = Portrait.BLINK_TIME
			_until_blink = _next_blink_gap()
	if eyes_shut != (_blink_left > 0.0):
		eyes_shut = _blink_left > 0.0
		_material.albedo_texture = _body.eyes_closed if eyes_shut else _body.albedo


func _next_blink_gap() -> float:
	return _rng.randf_range(Portrait.BLINK_GAP.x, Portrait.BLINK_GAP.y)


# From the chest up, each bone after the one that carries it.
func _pose() -> void:
	var breath := 0.5 - 0.5 * cos(TAU * _breath_time / Portrait.BREATH_PERIOD)
	var chest := Transform3D(Basis(Vector3.RIGHT, BREATH_LEAN * breath) * _chest_rest.basis, _chest_rest.origin + Vector3.UP * BREATH_RISE * breath)
	var neck := Transform3D(_turn(NECK_SHARE) * _neck_rest.basis, chest * (_chest_rest.affine_inverse() * _neck_rest.origin))
	var head := Transform3D(_turn(1.0) * _head_rest.basis, neck * (_neck_rest.affine_inverse() * _head_rest.origin))
	_skeleton.set_bone_global_pose(_chest, chest)
	_skeleton.set_bone_global_pose(_neck, neck)
	_skeleton.set_bone_global_pose(_head, head)


func _turn(share: float) -> Basis:
	return Basis(Vector3.UP, facing.x * share) * Basis(Vector3.RIGHT, facing.y * share)
