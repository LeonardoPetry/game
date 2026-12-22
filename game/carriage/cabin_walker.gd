# The player on foot inside the cabin (card #88; docs/brainstorm.md, "Andar pela
# cabine e os postos"): W A S D and the left stick walk, with the walls and the
# bench in the way; the mouse and the right stick look; the sight in the middle
# of the view finds what can be used within reach. It replaces the seated
# camera of #42, which turned by the window's edges and did not work in the test
# of 17/12.
# At a post the eyes leave the head for the post's spot, and the body stays where
# it stood: nothing walks or looks until the player gets up. What a post is and
# when it can be used is not this script's: game/carriage/posts.gd decides, and
# the core keeps the post (docs/arquitetura.md, section 2).
# The eyes are their own node, placed in world space every frame, so they can
# blend between the head and a post without the body moving.
# The player also sits on the bench and crouches (card #125). Both are only
# this screen's, as the lantern in hand is: no rule asks for them, and the core
# keeps the player walking. Sat down, the eyes go to the seat by the way of
# game/carriage/sit_motion.gd and look around as a seated person does, not
# behind; the body waits in front of that seat, where they get up. Crouched, the
# eyes come down and the player walks slower; the body keeps its shape, since
# nothing in the cabin is there to go under.
# At the refuge the player walks out of the door and down into the camp (card
# #97): the body falls onto whatever floor is under it, the cabin's or the
# camp's ground, and walks faster outside, where the camp is twenty metres
# across and not two.
# Left out on purpose: the carriage's sway on the road, the sound of the
# steps (game/sound/game_sounds.gd),
# and an adjustable field of view (docs/brainstorm.md, "Em aberto").
class_name CabinWalker
extends CharacterBody3D

## Metres per second: from the door to the bench is under three seconds.
const SPEED := 1.3
## Metres per second outside the cabin, at the refuge's camp (card #97).
const OUTSIDE_SPEED := 2.2
## The cabin's walls, x and z of the carriage's space (carriage.tscn, Walls):
## past them the player is outside, at the camp.
const CABIN := Rect2(-1.225, -1.025, 2.45, 4.85)
## How near the walls' line the body is only in the doorway: the walls stop it
## before that.
const DOORWAY := 0.2
## Metres per second per second the body falls when no floor holds it.
const GRAVITY := 9.8
## Height of the eyes over the floor (card #108: Matheus lowered them on 21/12,
## the number is a Proposta until the playtest):
## at 1.45 m they were at the top edge of the windows, made for a seated player,
## and saw only the ground outside. The door's and the window's posts are at the
## same height, so stopping at them does not lift or drop the view.
const EYE_HEIGHT := 1.2
## The same height crouched, how long going down or up takes, and how fast the
## player walks down there (card #125, Proposta until the playtest).
const CROUCHED_EYE_HEIGHT := 0.7
const CROUCH_SECONDS := 0.3
const CROUCHED_SPEED := 0.7
## How far the head turns to each side of a seat, and down: farther it would look
## through the bench's back, or into the player's own lap.
const SEAT_YAW := deg_to_rad(110.0)
const SEAT_DOWN := deg_to_rad(40.0)
## How far in front of the seat's eyes the body stands, clear of the bench.
const STAND_AHEAD := 0.37
## Radians per pixel the mouse moves, and per second at a full push of the stick.
const MOUSE_TURN := 0.0025
const STICK_TURN := 2.4
## How far up and down the player looks, short of straight, where the yaw would
## spin.
const PITCH_LIMIT := deg_to_rad(80.0)
## How far the sight reaches: the player walks to what they use.
const REACH := 1.1
## The physics layers of the walls (1) and of what can be used (2).
const WALLS := 1
const USABLE := 2
## How quickly the eyes reach a post and come back.
const SETTLE_RATE := 7.0
const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_forward", &"move_back"]
const LOOK_ACTIONS: Array[StringName] = [&"look_left", &"look_right", &"look_up", &"look_down"]

## Pitch (x) and yaw (y) of the head.
var angles := Vector2.ZERO
## Off at a post and under the map: the body stands and the head keeps still.
var walking := true
## Off under an overlay (the map), which keeps the mouse for itself.
var covered := false
## On a seat (the bench, a log at the camp), from the moment the player goes for it until they go to get up.
var seated := false
## The seat they sit on, or sat on last (game/carriage/bench_riders.gd).
var seat: Node3D
## Eyes down, or on their way down.
var crouched := false

# Where the eyes go at a post, and how far they are from the head to it (0 is
# the head, 1 the post). The last spot stays while the eyes come back from it.
var _spot: Transform3D
# Where the scene puts the body, in the cabin.
var _home := Vector3.ZERO
var _at_post := false
var _blend := 0.0
# The view's angle at the post, which its spot may narrow (the "fov" meta).
var _spot_fov := 0.0
# The way to the seat or from it: how much of it is done (1, no motion), where
# the eyes and the head's angles were when it began, how much they were on the seat then,
# and the eyes on the seat.
var _motion := 1.0
var _motion_from := Vector3.ZERO
var _motion_angles := Vector2.ZERO
var _motion_share := 0.0
var _seat_eyes := Vector3.ZERO
var _seat_yaw := 0.0
# The body still turns its back to the seat: the head is not the player's yet.
var _turning := false
# How far down the crouch is, from 0 to 1.
var _crouch := 0.0

@onready var eyes: Camera3D = $Eyes
@onready var _walk_fov: float = eyes.fov


func _ready() -> void:
	_home = position
	eyes.top_level = true
	# Before the cabin, its parent, which places the lantern in hand on the eyes:
	# after it, the lantern trailed the head by a frame (review of #88).
	process_priority = -1
	place_eyes(0.0)


# Grounded since card #97: the cabin's floor is flat, but the camp's ground has
# relief and the steps under the door go down to it.
func _physics_process(delta: float) -> void:
	var push := Vector2.ZERO
	if walking and not covered and not seated and settled():
		push = Input.get_vector(MOVE_ACTIONS[0], MOVE_ACTIONS[1], MOVE_ACTIONS[2], MOVE_ACTIONS[3])
	var fall := velocity.y
	velocity = step_velocity(push, angles.y, speed())
	velocity.y = 0.0 if is_on_floor() else fall - GRAVITY * delta
	move_and_slide()


## Whether the body stands outside the cabin's walls, at the camp (card #97),
## or within margin metres of leaving them.
func outside(margin := 0.0) -> bool:
	return not CABIN.grow(-margin).has_point(Vector2(position.x, position.z))


## Brings the body back to where it starts in the cabin when the way out shuts
## with it outside or in the doorway: the camp's ground goes with the camp, and
## whoever stood on it would fall for ever, and whoever sat by the fire would
## go on sitting in the air.
func come_in() -> void:
	if outside(DOORWAY):
		seated = false
		_motion = 1.0
		position = _home
		velocity = Vector3.ZERO


func _process(delta: float) -> void:
	if walking and not covered:
		var push := Input.get_vector(LOOK_ACTIONS[0], LOOK_ACTIONS[1], LOOK_ACTIONS[2], LOOK_ACTIONS[3])
		angles = turned(push * STICK_TURN * delta, 1.0)
	place_eyes(delta)


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and walking and not covered and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		angles = turned(motion.screen_relative, MOUSE_TURN)


## The velocity of a push of the move actions (Input.get_vector: right and back
## positive) for a player facing this yaw. A diagonal is no faster.
static func step_velocity(push: Vector2, yaw: float, speed: float) -> Vector3:
	var flat := Vector3(push.x, 0.0, push.y).limit_length(1.0) * speed
	return flat.rotated(Vector3.UP, yaw)


## The angles after a motion of the mouse (right and down positive, as the mouse
## reports it) at this many radians per pixel. The yaw wraps around; the pitch
## stops short of straight up and down.
static func looked(from: Vector2, motion: Vector2, per_pixel: float) -> Vector2:
	var pitch := clampf(from.x - motion.y * per_pixel, -PITCH_LIMIT, PITCH_LIMIT)
	return Vector2(pitch, wrapf(from.y - motion.x * per_pixel, -PI, PI))


## The angles after a motion of the mouse or of the stick, as looked: on the
## seat within what a seated head turns, and none on the way down to it, where
## the body turns by itself.
func turned(motion: Vector2, per_pixel: float) -> Vector2:
	if not seated:
		return looked(angles, motion, per_pixel)
	if not settled():
		return angles
	return Vector2(
		clampf(angles.x - motion.y * per_pixel, -SEAT_DOWN, PITCH_LIMIT),
		_seat_yaw + clampf(angle_difference(_seat_yaw, angles.y) - motion.x * per_pixel, -SEAT_YAW, SEAT_YAW)
	)


## Where the eyes are while walking, or on a seat and on the way to it.
func head() -> Transform3D:
	var at := _seat_eyes if seated else global_position + Vector3.UP * lerpf(EYE_HEIGHT, CROUCHED_EYE_HEIGHT, crouch_share())
	if not settled():
		at = SitMotion.eyes_down(_motion_from, at, _motion) if seated else SitMotion.eyes_up(_motion_from, at, _motion)
	return Transform3D(Basis.from_euler(Vector3(angles.x, angles.y, 0.0)), at)


## The player sits: the seat's Spot is where the eyes go and the way they face.
func sit_on(on: Node3D) -> void:
	seat = on
	var spot := on.get_node(^"Spot") as Node3D
	_begin_motion()
	seated = true
	_turning = true
	crouched = false
	_seat_eyes = spot.global_position
	_seat_yaw = spot.global_rotation.y
	# Where they will get up: the eyes no longer follow the body, so nobody sees
	# it go there.
	var ahead := _seat_eyes - spot.global_basis.z * STAND_AHEAD
	global_position = Vector3(ahead.x, global_position.y, ahead.z)


## Up from the seat, still looking where they looked, or from crouching.
func get_up() -> void:
	if seated:
		_begin_motion()
		seated = false
	crouched = false


func toggle_crouch() -> void:
	if not seated and settled():
		crouched = not crouched


## Whether the eyes are not on their way to a seat or from it.
func settled() -> bool:
	return _motion >= 1.0


## How far down the eyes are crouched, from 0 to 1, and how much the player is
## on a seat: what the lantern in hand must keep clear of goes by them.
func crouch_share() -> float:
	return smoothstep(0.0, 1.0, _crouch)


func seat_share() -> float:
	return lerpf(_motion_share, 1.0 if seated else 0.0, _motion)


## Metres per second now.
func speed() -> float:
	if crouched:
		return CROUCHED_SPEED
	return OUTSIDE_SPEED if outside() else SPEED


func _begin_motion() -> void:
	_motion_from = head().origin
	# From where it is: the player may give up on the way down.
	_motion_share = seat_share()
	_motion_angles = angles
	_motion = 0.0


## The player stops at a post: the eyes go to its spot and the body stands,
## also one who sat or crouched.
func lock_to(spot: Node3D) -> void:
	seated = false
	crouched = false
	_motion = 1.0
	_spot = spot.global_transform
	_spot_fov = spot.get_meta(&"fov", _walk_fov)
	_at_post = true
	walking = false


## The player gets up and walks again, facing the way the post faced.
func unlock() -> void:
	if not _at_post:
		return
	_at_post = false
	walking = true
	var facing := _spot.basis.get_euler()
	angles = Vector2(clampf(facing.x, -PITCH_LIMIT, PITCH_LIMIT), facing.y)


## Moves the eyes this many seconds toward the head or the post, and the head
## toward the seat, or up from it, or down to where it crouches.
func place_eyes(delta: float) -> void:
	_motion = minf(_motion + delta / (SitMotion.DOWN_SECONDS if seated else SitMotion.UP_SECONDS), 1.0)
	_crouch = move_toward(_crouch, 1.0 if crouched else 0.0, delta / CROUCH_SECONDS)
	if seated and _turning:
		var share := SitMotion.turned(_motion)
		angles = Vector2(lerpf(_motion_angles.x, 0.0, share), wrapf(lerp_angle(_motion_angles.y, _seat_yaw, share), -PI, PI))
		_turning = not settled()
	var target := 1.0 if _at_post else 0.0
	if delta > 0.0:
		_blend = lerpf(_blend, target, 1.0 - exp(-SETTLE_RATE * delta))
	if absf(_blend - target) < 0.001:
		_blend = target
	eyes.global_transform = head().interpolate_with(_spot, _blend) if _blend > 0.0 else head()
	eyes.fov = lerpf(_walk_fov, _spot_fov, _blend)


## What the sight points at within reach: a usable thing's Area3D, or null when
## nothing is there or a wall stands in the way.
func aimed() -> Area3D:
	var space := get_world_3d().direct_space_state
	var from := eyes.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - eyes.global_basis.z * REACH, WALLS | USABLE, [get_rid()])
	query.collide_with_areas = true
	var hit := space.intersect_ray(query)
	return hit.get("collider") as Area3D if not hit.is_empty() else null
