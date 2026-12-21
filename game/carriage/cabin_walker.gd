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
# Left out on purpose: the carriage's sway on the road, steps and their sound,
# crouching, and an adjustable field of view (docs/brainstorm.md, "Em aberto").
class_name CabinWalker
extends CharacterBody3D

## Metres per second: the cabin is two metres long.
const SPEED := 1.3
## Height of the eyes over the floor (card #108: Matheus lowered them on 21/12,
## the number is a Proposta until the playtest):
## at 1.45 m they were at the top edge of the windows, made for a seated player,
## and saw only the ground outside. The door's and the window's posts are at the
## same height, so stopping at them does not lift or drop the view.
const EYE_HEIGHT := 1.2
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

# Where the eyes go at a post, and how far they are from the head to it (0 is
# the head, 1 the post). The last spot stays while the eyes come back from it.
var _spot: Transform3D
var _at_post := false
var _blend := 0.0
# The view's angle at the post, which its spot may narrow (the "fov" meta).
var _spot_fov := 0.0

@onready var eyes: Camera3D = $Eyes
@onready var _walk_fov: float = eyes.fov


func _ready() -> void:
	eyes.top_level = true
	# Before the cabin, its parent, which places the lantern in hand on the eyes:
	# after it, the lantern trailed the head by a frame (review of #88).
	process_priority = -1
	place_eyes(0.0)


# Floating (set in the scene): the cabin floor is flat, so the body slides along
# the walls and never needs gravity or a floor to stand on.
func _physics_process(_delta: float) -> void:
	var push := Vector2.ZERO
	if walking and not covered:
		push = Input.get_vector(MOVE_ACTIONS[0], MOVE_ACTIONS[1], MOVE_ACTIONS[2], MOVE_ACTIONS[3])
	velocity = step_velocity(push, angles.y, SPEED)
	move_and_slide()


func _process(delta: float) -> void:
	if walking and not covered:
		var push := Input.get_vector(LOOK_ACTIONS[0], LOOK_ACTIONS[1], LOOK_ACTIONS[2], LOOK_ACTIONS[3])
		angles = looked(angles, push * STICK_TURN * delta, 1.0)
	place_eyes(delta)


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and walking and not covered and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		angles = looked(angles, motion.screen_relative, MOUSE_TURN)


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


## Where the eyes are while walking.
func head() -> Transform3D:
	var facing := Basis.from_euler(Vector3(angles.x, angles.y, 0.0))
	return Transform3D(facing, global_position + Vector3.UP * EYE_HEIGHT)


## The player stops at a post: the eyes go to its spot and the body stands.
func lock_to(spot: Node3D) -> void:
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


## Moves the eyes this many seconds toward the head or the post.
func place_eyes(delta: float) -> void:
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
