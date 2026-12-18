# The carriage interior in blockout (card #42; docs/arquitetura.md, sections 7
# and 9): the cabin where the door happens, loaded the whole game inside the
# world's SubViewport. It only shows what the core decided: the gap opens and
# the lantern is raised toward the door while the visitor there has been
# investigated with them in this encounter, and both go back when the visitor
# leaves the door (decided by Leonardo on 15/12); when an action sent the
# visitor away, both stay for the departure, and the gap or the lantern that
# action paid for comes too (cards #74 and #86). Outside stands the
# stage of the region (#48): the door is at the back of the carriage, which
# rides away from it, and a window in each side wall shows the layers passing
# (decided by Leonardo on 16/12). There is no window to the front: the road
# ahead is never seen.
# The boxes wear the cabin's art (card #76): tiled textures projected in world
# space, so a box can change size without stretching its planks, and the door
# leaf in its own space, so the door's art swings with it. The lantern is a
# sprite drawn unlit, with a small flame just in front of it: the flame is the
# only place the player reads the oil (card #57), shrinking and dimming the
# cabin as it burns, and gone when the lantern is out. At a stop (card #55) the
# lantern goes to the right window, where the view stands, and stays there
# until the carriage leaves or it is raised at a visitor. Raised, it hangs left
# of the gap's line of sight (card #76): the sprite is wider than the old
# cylinder and hid the visitor. The roots on the left wall are a Proposal that
# waits for card #17 (what the living carriage is); deleting the Roots node
# removes them.
# The player goes to the door (card #83): a click on the door, or the door's
# screen on the interact key, brings the camera from the bench to DoorSpot and
# holds it there, and the player's hand rises from the bottom of the screen
# toward the door, until the door's screen sends them back. The hand is drawn in
# the world, under the final shader, so it gets the palette and the dithering
# like the rest of the cabin; the plaques are the interface's.
# Left out on purpose: real 3D models (the cabin keeps its boxes), the red
# accent mark on the flame (the shader card, #40), and the door's and the
# flame's sound, which come with their cards.
extends Node3D

## The player clicked the door. The door's screen decides whether there is
## anyone there to go to.
signal door_pressed

const Portrait := preload("res://game/door/portrait.gd")
const DOOR_GAP := &"investigation.door_gap"
const LANTERN := &"investigation.lantern"
## How far the door swings out for the gap. 26°, decided by Matheus on 16/12
## (card #71) from the angle comparison: the 14° of the blockout showed half the
## face and no lightning shadow at all; past 40° the door frame cuts the
## portrait and nothing is gained.
const GAP_ANGLE := deg_to_rad(26.0)
## How quickly the door and the lantern reach where the core put them.
const SETTLE_RATE := 6.0
## How each flame of the core burns in the cabin, against a full lantern: the
## size of the flame, the strength of its light, and how much it wavers.
const FLAME_LOOKS: Dictionary[StringName, Vector3] = {
	RunRules.FLAME_FULL: Vector3(1.0, 1.0, 1.0),
	RunRules.FLAME_LOW: Vector3(0.7, 0.6, 1.5),
	RunRules.FLAME_DYING: Vector3(0.45, 0.3, 3.0),
	RunRules.FLAME_OUT: Vector3.ZERO,
}
## How far the arm still goes past the bottom of the screen, raised: the sleeve
## is cut by the image, not by the hand's end.
const HAND_OVERHANG := 30.0

var _gap_open := false
# The visitor the gap and the lantern answer, and the seconds left of their
# departure when an action sent them away: the portrait still shows them.
var _shown_visitor := &""
var _departure_left := 0.0
var _lantern_raised := false
var _lantern_at_window := false
var _flame := RunRules.FLAME_FULL
var _flicker_time := 0.0
var _at_door := false
var _seat_position: Vector3

@onready var _door_hinge: Node3D = %DoorHinge
@onready var _lantern: Node3D = %Lantern
@onready var _lantern_light: OmniLight3D = %LanternLight
@onready var _lantern_flame: MeshInstance3D = %LanternFlame
@onready var _lantern_rest: Marker3D = %LanternRest
@onready var _lantern_raised_at: Marker3D = %LanternRaised
@onready var _lantern_window: Marker3D = %LanternWindow
@onready var _lantern_at_door: Marker3D = %LanternAtDoor
@onready var _light_energy: float = _lantern_light.light_energy
@onready var _camera: SeatedCamera = $SeatedCamera
@onready var _door_spot: Marker3D = %DoorSpot
@onready var _hand: Control = %Hand


func _ready() -> void:
	_seat_position = _camera.position
	var pick := %DoorPick as Area3D
	pick.input_event.connect(_on_door_input)
	pick.mouse_entered.connect(_on_door_hovered.bind(true))
	pick.mouse_exited.connect(_on_door_hovered.bind(false))
	Game.state_changed.connect(_refresh)
	_refresh()
	_settle(1.0)


func _process(delta: float) -> void:
	if _departure_left > 0.0:
		_departure_left -= delta
		if _departure_left <= 0.0:
			_shown_visitor = &""
			_refresh()
	_settle(1.0 - exp(-SETTLE_RATE * delta))
	# Decoration only (section 6): a steady wobble, no generator, so it never
	# touches a rule.
	_flicker_time += delta
	var look := FLAME_LOOKS[_flame]
	var flicker := (0.06 * sin(_flicker_time * 11.0) + 0.04 * sin(_flicker_time * 6.3)) * look.z
	_lantern_light.light_energy = _light_energy * look.y * (1.0 + flicker)
	_lantern_flame.visible = look.x > 0.0
	_lantern_flame.scale = Vector3.ONE * maxf(look.x * (1.0 + flicker), 0.01)


## Takes the camera to the door and raises the hand, or back to the bench.
func approach_door(at_door: bool) -> void:
	_at_door = at_door
	_camera.still = at_door
	if at_door:
		_on_door_hovered(false)


func _on_door_input(_camera_seen: Node, event: InputEvent, _at: Vector3, _normal: Vector3, _shape: int) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and not _at_door:
		door_pressed.emit()


# The pointing cursor over the door says it can be clicked, only while someone
# knocks: there is nothing to go to otherwise.
func _on_door_hovered(hovered: bool) -> void:
	var knocking := Game.rules != null and Game.rules.visitor_at_door() != &""
	var shape := Input.CURSOR_POINTING_HAND if hovered and knocking and not _at_door else Input.CURSOR_ARROW
	Input.set_default_cursor_shape(shape)


# The flame follows the core even while a visitor's departure holds the door.
func _refresh() -> void:
	_flame = Game.rules.flame() if Game.rules != null else RunRules.FLAME_FULL
	if _departure_left > 0.0:
		return
	var visitor := Game.rules.visitor_at_door() if Game.rules != null else &""
	var departure := Portrait.departure_seconds(Game.rules, _shown_visitor) if visitor != _shown_visitor else 0.0
	if departure > 0.0:
		_departure_left = departure
		# The encounter's queries stop at the door: the action that sent them
		# away is the last one of it.
		var sent := Game.rules.action_that_sent_away(_shown_visitor)
		_gap_open = _gap_open or sent == DOOR_GAP
		_lantern_raised = _lantern_raised or sent == LANTERN
		return
	_shown_visitor = visitor
	_gap_open = visitor != &"" and Game.rules.investigated_this_encounter(visitor, DOOR_GAP)
	_lantern_raised = visitor != &"" and Game.rules.investigated_this_encounter(visitor, LANTERN)
	_lantern_at_window = Game.rules != null and Game.rules.lantern_lights_stop()


func _settle(weight: float) -> void:
	_door_hinge.rotation.y = lerpf(_door_hinge.rotation.y, GAP_ANGLE if _gap_open else 0.0, weight)
	var target := _lantern_rest
	if _lantern_raised:
		# Raised where it hangs from the bench, it would fill the view of the
		# player standing at the door.
		target = _lantern_at_door if _at_door else _lantern_raised_at
	elif _lantern_at_window:
		target = _lantern_window
	_lantern.transform = _lantern.transform.interpolate_with(target.transform, weight)
	_camera.position = _camera.position.lerp(_door_spot.position if _at_door else _seat_position, weight)
	if _at_door:
		var facing := Vector2(_door_spot.rotation.x, _door_spot.rotation.y)
		_camera.angles = _camera.angles.lerp(facing, weight)
	var bottom := _hand.get_viewport_rect().size.y
	var hand_top := bottom - _hand.size.y + HAND_OVERHANG if _at_door else bottom
	_hand.position.y = lerpf(_hand.position.y, hand_top, weight)
