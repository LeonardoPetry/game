# Who holds the step (card #96; docs/brainstorm.md, "Dentro e fora"): one figure
# for each one the core says travels on the step, clinging to the carriage's
# right side ahead of the window, so the right window sees them at the left edge
# of the stop's view, half behind the window's post, and the stop stays in
# sight. Each is the portrait of the door, cut at the waist, turned toward the
# window, dim as the night outside. Whoever a road loses is simply not there
# any more: the player notices only by looking, which is the point for the
# impostor who lets go without a sound.
# It reconciles with the core on every state change (RunRules.travellers), not
# on facts, so a run loaded or started anew shows what its state says.
# Decoration (docs/arquitetura.md, section 6): it touches no rule and draws from
# no generator.
# Left out on purpose: the periscope, whose aim is held to the stop's painting
# (StopView.lens_limits) and never turns down to the carriage's side; the
# figures' breath and blink (game/door/portrait.gd does them for the one at the
# door) and the lightning on them; and a model of the step itself, which the
# cabin's blockout does not have.
class_name StepRiders
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
const Portrait := preload("res://game/door/portrait.gd")
## Where each one stands, in the cabin's space (the right wall is at x 1.225):
## at the height the door's portrait stands at, the first at the window's front
## edge, the second further out, smaller and seen past the first. Two, as
## BalanceDef.step_room holds today; a bigger step shows only the first two.
const SPOTS: Array[Vector3] = [Vector3(1.6, 0.45, -0.42), Vector3(2.5, 0.45, -0.6)]
## What they turn their faces to: the right window (Cabin/WindowSpot).
const FACING := Vector3(1.0, 1.2, 0.42)
## The night's light on them, a little under the stop painting's:
## brighter, they stood out of the painting like cut-outs.
const NIGHT := Color(0.5, 0.5, 0.55)

var _shown: Array[StringName] = []
var _figures: Dictionary[StringName, MeshInstance3D] = {}


func _ready() -> void:
	Game.state_changed.connect(_refresh)
	_refresh()


## Who is shown holding the step, in the core's order.
func shown() -> Array[StringName]:
	return _shown.duplicate()


## The figure of one shown on the step, or null.
func figure_of(visitor_id: StringName) -> MeshInstance3D:
	return _figures.get(visitor_id)


func _refresh() -> void:
	# Made for the window's view, cut at the waist: from the refuge's camp they
	# would float beside the carriage (card #97).
	visible = Game.rules == null or Game.rules.current_region() != &""
	var riding: Array[StringName] = []
	if Game.rules != null:
		riding = Game.rules.travellers(VisitorInstance.ON_STEP)
	if riding == _shown:
		return
	for figure: MeshInstance3D in _figures.values():
		figure.queue_free()
	_figures.clear()
	_shown = riding
	for index: int in mini(_shown.size(), SPOTS.size()):
		var figure := _figure(_shown[index], SPOTS[index])
		if figure != null:
			_figures[_shown[index]] = figure
			add_child(figure)


func _figure(visitor_id: StringName, spot: Vector3) -> MeshInstance3D:
	var def := Game.content.visitor(visitor_id) if Game.content != null else null
	if def == null or def.portrait == null or def.portrait.texture == null:
		return null
	var size := Vector2(def.portrait.texture.get_size()) * Portrait.PIXEL_SIZE
	var mesh := QuadMesh.new()
	mesh.size = size
	var figure := MeshInstance3D.new()
	figure.name = String(visitor_id).replace(".", "_")
	figure.mesh = mesh
	figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	figure.material_override = Stage.panel_material(def.portrait.texture, NIGHT, null)
	figure.position = spot + Vector3(0.0, size.y * 0.5, 0.0)
	var toward := FACING - spot
	figure.rotation.y = atan2(toward.x, toward.z)
	return figure
