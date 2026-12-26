# The face at the periscope's lens (card #199; felt in the trial stretch of card #153):
# the lens the player raises shows the stop for a blink, and then someone who was
# leaning on its other side, who thrashes and is gone. Large and lit, as at the window
# (game/scares/window_spy.gd). When it may happen is game/scares/scares.gd's.
# Left out on purpose: anything it would say of who they are.
class_name LensFace
extends Node3D

## The face is before the lens, just now.
signal seen

enum Doing { NOTHING, CLEAR, FACE }

const CLEAR_FOR := 0.12
const FROZEN := 0.15
const STAYS := 0.7
const SLIPS_IN := 0.14
## From the camera to where the hands lie, and from there to the eyes.
const PANE := 0.42
const EYES := Vector3(0.0, 0.0, 0.16)
const GONE_EYES := Vector3(0.1, -0.6, 0.3)
const HANDS: Array[Vector2] = [Vector2(-0.13, -0.1), Vector2(0.135, -0.13)]
const BEND := 0.2
const GLOW := 0.7
const GLOW_AT := Vector3(-0.05, 0.1, -0.2)

var doing := Doing.NOTHING

var _time := 0.0
var _body: SpyFigure
var _pane: Node3D


## Someone is on the other side of the lens this camera looks through.
func meet(visitor_id: StringName, camera: Camera3D) -> void:
	var def := BenchRiders.body_of(visitor_id)
	if doing != Doing.NOTHING or def == null:
		return
	_pane = Node3D.new()
	camera.add_child(_pane)
	_pane.position = Vector3(0.0, 0.0, -PANE)
	_pane.rotation.y = PI
	var light := WindowSpy.glow()
	light.light_energy = GLOW
	light.position = GLOW_AT
	_pane.add_child(light)
	_body = SpyFigure.at(_pane, def, 1.0)
	_body.eyes = EYES
	_body.hands = HANDS.duplicate()
	_body.bend = BEND
	_pane.visible = false
	_time = 0.0
	doing = Doing.CLEAR


func advance(delta: float) -> void:
	if doing == Doing.NOTHING:
		return
	_time += delta
	if doing == Doing.CLEAR and _time >= CLEAR_FOR:
		doing = Doing.FACE
		_time = 0.0
		_pane.visible = true
		seen.emit()
	if doing != Doing.FACE:
		return
	var away := clampf((_time - STAYS) / SLIPS_IN, 0.0, 1.0)
	_body.eyes = EYES.lerp(GONE_EYES, away * away)
	_body.watched = _pane.get_parent_node_3d().global_position
	_body.agitation = 0.0 if _time < FROZEN else 1.0
	_body.advance(delta)
	if away >= 1.0:
		quiet()


func quiet() -> void:
	doing = Doing.NOTHING
	if _pane != null:
		_pane.queue_free()
		_pane = null
		_body = null
