# A camera that turns in place, within limits of its own (card #42): the look
# actions turn it at a steady speed (the right stick, docs/arquitetura.md,
# section 11), and so does the cursor near the window's edges, where the cursor
# is free. It was the seated camera of the cabin; since card #88 the player
# walks (game/carriage/cabin_walker.gd), and these are the cameras the player
# looks through standing at a post with the cursor free: the stop's periscope
# (card #55), the hook's lens (card #56) and the periscope that looks down at
# the visitor from the roof. Only the one the player looks through turns.
# The name stays from #42: the scenes and the tests know it by it.
# Both periscopes look freely since card #109: the captured mouse turns them, as
# on foot, and so do W A S D and the left stick, since nobody walks at a post.
# The edges of the window were hard to aim with (Leonardo's test of 19/12). The
# hook's lens keeps the cursor, which its throw is made with.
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
## The share of the window, from each edge, where the cursor turns the camera.
const EDGE_BAND := Vector2(0.12, 0.08)
const LOOK_ACTIONS: Array[StringName] = [&"look_left", &"look_right", &"look_up", &"look_down"]
const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_forward", &"move_back"]
## The angle of view on foot, in degrees, that CabinWalker.MOUSE_TURN is for.
const WALK_FOV := 70.0

## Pitch (x) and yaw (y) away from facing the door.
var angles := Vector2.ZERO
## Off in the tests, which would read the real cursor when run in a window.
var follows_cursor := true
## The mouse's motion and the move actions turn it, and never the cursor. Whoever
## looks through it keeps the mouse captured (game/carriage/posts.gd).
var free_look := false
## On, nothing the player does turns it.
var still := false
var limits := SEAT_LIMITS
var turn_speed := TURN_SPEED
var edge_band := EDGE_BAND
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
	if free_look:
		var moves := Input.get_vector(MOVE_ACTIONS[0], MOVE_ACTIONS[1], MOVE_ACTIONS[2], MOVE_ACTIONS[3])
		_moves_let_up = _moves_let_up or moves == Vector2.ZERO
		if _moves_let_up:
			push += moves
	else:
		push += _cursor_push()
	if not still:
		angles = turned(angles, push.limit_length(1.0), delta, limits, turn_speed)
	rotation = Vector3(angles.x + sway.x, angles.y + sway.y, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and free_look and current and not still:
		var turn := motion.screen_relative * mouse_turn(fov)
		angles = Vector2(angles.x - turn.y, angles.y - turn.x).clamp(limits.position, limits.end)


## Radians per pixel the mouse moves, for a lens this wide (degrees): the picture
## slides under a motion of the hand as far as it does on foot, where a narrow
## lens at the walker's rate would jump.
static func mouse_turn(lens_fov: float) -> float:
	return CabinWalker.MOUSE_TURN * tan(deg_to_rad(lens_fov) * 0.5) / tan(deg_to_rad(WALK_FOV) * 0.5)


## How hard the cursor pushes the camera, from -1 to 1 on each axis in the
## Input.get_vector convention (right and down positive), for a cursor at this
## point of the window (0 to 1). Nothing outside the window: the cursor went to
## another program, and the view must not spin while it is there.
static func edge_push(cursor: Vector2, band: Vector2) -> Vector2:
	if cursor.x < 0.0 or cursor.y < 0.0 or cursor.x > 1.0 or cursor.y > 1.0:
		return Vector2.ZERO
	return Vector2(_push_on_axis(cursor.x, band.x), _push_on_axis(cursor.y, band.y))


## Whether the cursor turns the camera while over this control of the window:
## only over the world, never over the interface, or pointing at a door button
## in the edge band would spin the view away from the door.
static func cursor_turns(hovered: Control) -> bool:
	return hovered == null or hovered is SubViewportContainer


## The angles after turning for delta seconds with this push, within the limits.
static func turned(from: Vector2, push: Vector2, delta: float, within := SEAT_LIMITS, speed := TURN_SPEED) -> Vector2:
	var step := push * speed * delta
	return Vector2(from.x - step.y, from.y - step.x).clamp(within.position, within.end)


static func _push_on_axis(at: float, band: float) -> float:
	if at < band:
		return -(band - at) / band
	if at > 1.0 - band:
		return (at - (1.0 - band)) / band
	return 0.0


# Read from the window, not the world's SubViewport where the camera sits: the
# cursor moves over the whole window, and the window's own coordinates hold
# when the game runs embedded in the editor. A display with no mouse (headless,
# as in the gate) still reports focus and a cursor at the window's corner,
# which would spin the view.
func _cursor_push() -> Vector2:
	var window := get_window()
	if not follows_cursor or not DisplayServer.has_feature(DisplayServer.FEATURE_MOUSE) or window == null:
		return Vector2.ZERO
	if not window.has_focus() or Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		return Vector2.ZERO
	if not cursor_turns(window.gui_get_hovered_control()):
		return Vector2.ZERO
	var cursor := window.get_mouse_position() / window.get_visible_rect().size
	return edge_push(cursor, edge_band)
