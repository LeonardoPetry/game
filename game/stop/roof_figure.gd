# Whoever clings to the roof unseen (card #99; docs/brainstorm.md, "O
# clandestino"), as the periscope shows them: low at the left end of the lens's
# reach, out of its first look and clear of every find, so the player finds them
# by turning it, not by raising it. Aimed at, they can be called to the door
# (game/stop/stop.gd).
# Shown only while the periscope is up and the core lets the player call them:
# from the window, the hatch and the camp the roof is not seen.
# Decoration (docs/arquitetura.md, section 6): it draws from no generator, and
# who is up there is RunRules.stowaway.
# Left out on purpose: art of its own (it is the door's portrait, dim as the
# step's riders) and the lightning on it.
class_name RoofFigure
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
## How far to the left of the stop's middle they cling, in radians, how far from
## the lens and how wide, in metres: within the lens's reach, and with their near
## side short of every find (tests/game/test_roof_figure.gd).
const BEARING := 0.54
const DISTANCE := 2.2
const WIDTH := 0.66
## How far under the lens's level the portrait is cut, in metres: lower than the
## lens ever sees, or half a body would float in the air (review of #99).
const CUT_BELOW := 1.15

var _shown: StringName = &""
var _figure: MeshInstance3D


func _ready() -> void:
	rotation.y = BEARING


## Shows this visitor, or nobody for &"".
func show_one(visitor_id: StringName) -> void:
	if visitor_id == _shown:
		return
	_shown = visitor_id
	if _figure != null:
		_figure.queue_free()
		_figure = null
	var def := Game.content.visitor(visitor_id) if Game.content != null and visitor_id != &"" else null
	if def == null or def.portrait == null or def.portrait.texture == null:
		return
	var image := def.portrait.texture
	var mesh := QuadMesh.new()
	mesh.size = Vector2(WIDTH, WIDTH * image.get_height() / image.get_width())
	_figure = MeshInstance3D.new()
	_figure.mesh = mesh
	_figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_figure.material_override = Stage.panel_material(image, StepRiders.NIGHT, null)
	_figure.position = Vector3(0.0, mesh.size.y * 0.5 - CUT_BELOW, -DISTANCE)
	add_child(_figure)


## The one shown, when this ray meets them, or &"".
func hit(origin: Vector3, direction: Vector3) -> StringName:
	return _shown if _figure != null and Crowd.distance_to(_figure, origin, direction) < INF else &""


## What is drawn for them, or null: the tests measure it against the lens.
func figure() -> MeshInstance3D:
	return _figure
