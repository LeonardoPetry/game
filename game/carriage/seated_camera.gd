# A camera that turns in place, within limits of its own (card #42): the look
# actions turn it at a steady speed (the right stick, docs/arquitetura.md,
# section 11), as do W A S D and the left stick, since nobody walks at a post, and
# the captured mouse turns it as on foot.
# It was the seated camera of the cabin; since card #88 the player
# walks (game/carriage/cabin_walker.gd), and these are the cameras the player
# looks through standing at a post: the stop's periscope
# (card #55), the hook's lens (card #56) and the periscope that looks down at
# the visitor from the roof. Only the one the player looks through turns.
# The name stays from #42: the scenes and the tests know it by it.
# The cursor near the window's edges turned it once: hard to aim with (Leonardo's
# test of 19/12) and always late, it went with cards #109, #175 and #214.
# Left out on purpose: the carriage's sway on the road.
class_name SeatedCamera
extends Camera3D

## How far it turns either way from facing the door, by default.
const YAW_LIMIT := deg_to_rad(110.0)
const PITCH_UP := deg_to_rad(50.0)
const PITCH_DOWN := deg_to_rad(55.0)
## Radians per second at a full push.
const TURN_SPEED := 2.0
## The limits above as a rectangle of pitch (x) and yaw (y).
const SEAT_LIMITS := Rect2(-PITCH_DOWN, -YAW_LIMIT, PITCH_DOWN + PITCH_UP, 2.0 * YAW_LIMIT)
const LOOK_ACTIONS: Array[StringName] = [&"look_left", &"look_right", &"look_up", &"look_down"]
## The angle of view on foot, in degrees, that CabinWalker.MOUSE_TURN is for (the
## walker's eyes in carriage.tscn).
const WALK_FOV := 70.0

## Pitch (x) and yaw (y) away from facing the door.
var angles := Vector2.ZERO
## On, nothing the player does turns it.
var still := false
var limits := SEAT_LIMITS
var turn_speed := TURN_SPEED
## Left, right, up and down.
var actions := LOOK_ACTIONS
## Added to the angles and never kept in them (pitch on x, yaw on y).
var sway := Vector2.ZERO

# The move actions were let up since the player began to look through it: a key
# still held from the walk to the post is no wish to turn the lens.
var _moves_let_up := false


func _process(delta: float) -> void:
	if not current:
		_moves_let_up = false
		return
	var push := Input.get_vector(actions[0], actions[1], actions[2], actions[3])
	var walk := CabinWalker.MOVE_ACTIONS
	var moves := Input.get_vector(walk[0], walk[1], walk[2], walk[3])
	_moves_let_up = _moves_let_up or moves == Vector2.ZERO
	if _moves_let_up:
		push += moves
	if not still:
		angles = turned(angles, push.limit_length(1.0), delta, limits, turn_speed)
	rotation = Vector3(angles.x + sway.x, angles.y + sway.y, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and current and not still:
		var turn := motion.screen_relative * mouse_turn(fov)
		angles = Vector2(angles.x - turn.y, angles.y - turn.x).clamp(limits.position, limits.end)


## Radians per pixel the mouse moves, for a lens this wide (degrees): the picture
## slides under a motion of the hand as far as it does on foot, where a narrow
## lens at the walker's rate would jump.
static func mouse_turn(lens_fov: float) -> float:
	return CabinWalker.MOUSE_TURN * tan(deg_to_rad(lens_fov) * 0.5) / tan(deg_to_rad(WALK_FOV) * 0.5)


## The angles after turning for delta seconds with this push, within the limits.
static func turned(from: Vector2, push: Vector2, delta: float, within := SEAT_LIMITS, speed := TURN_SPEED) -> Vector2:
	var step := push * speed * delta
	return Vector2(from.x - step.y, from.y - step.x).clamp(within.position, within.end)
