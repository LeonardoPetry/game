# Who holds the step (card #96; docs/brainstorm.md, "Dentro e fora"): one figure
# for each one the core says travels on the step, clinging to the carriage's
# right side ahead of the window, so the right window sees them at the left edge
# of the stop's view, half behind the window's post, and the stop stays in
# sight. Each is the portrait of the door, cut at the waist, turned toward the
# window, dim as the night outside. A road loses them as the carriage arrives
# (card #156), when the player may be at the window: the human falls out of
# sight, and the impostor, who lets go without a sound, is gone once nobody
# looks, so the player notices only by looking again.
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
## edge, the second further out and ahead, smaller and seen past the first, clear
## of the page the wind leaves at the camp (card #212). Two, as
## BalanceDef.step_room holds today; a bigger step shows only the first two.
const SPOTS: Array[Vector3] = [Vector3(1.6, 0.45, -0.42), Vector3(2.5, 0.45, -1.2)]
## What they turn their faces to: the right window (Cabin/WindowSpot).
const FACING := Vector3(1.0, 1.2, 0.42)
## The night's light on them, a little under the stop painting's:
## brighter, they stood out of the painting like cut-outs.
const NIGHT := Color(0.5, 0.5, 0.55)
## How long whoever falls takes to be gone from the window, in seconds.
const FALL_SECONDS := 0.7
## Metres per second, each second.
const FALL_SPEED_UP := 9.8
const LETS_GO := -1.0
## The Apresentador has them (card #160): gone with the light, looked at or not.
const TAKEN := -2.0

var _shown: Array[StringName] = []
var _figures: Dictionary[StringName, MeshInstance3D] = {}
# Those lost in sight: the figure to the seconds it has been falling, or to
# LETS_GO for one who waits for the player to look away, or to TAKEN.
var _lost: Dictionary[MeshInstance3D, float] = {}
var _run: RunRules


func _ready() -> void:
	Game.state_changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	for figure: MeshInstance3D in _lost.keys():
		if _lost[figure] >= 0.0:
			var before := _lost[figure]
			_lost[figure] += delta
			figure.position.y -= FALL_SPEED_UP * 0.5 * (pow(_lost[figure], 2.0) - pow(before, 2.0))
		var in_the_dark := _lost[figure] == TAKEN and owner != null and bool(owner.get(&"blackout"))
		if _lost[figure] >= FALL_SECONDS or in_the_dark or not _in_view(figure):
			_lost.erase(figure)
			figure.queue_free()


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
	var same_run := _run == Game.rules
	_run = Game.rules
	if riding == _shown and same_run:
		return
	# Whoever stays does not move to the place of the one who was lost.
	var stay := same_run and visible and riding.all(func(id: StringName) -> bool: return id in _shown)
	if not stay:
		_clear()
	for visitor_id: StringName in _figures.keys():
		if visitor_id in riding:
			continue
		var figure := _figures[visitor_id]
		_figures.erase(visitor_id)
		var visitor: VisitorInstance = Game.rules.state.visitors.get(visitor_id)
		if visitor != null and visitor.place == VisitorInstance.LOST and _in_view(figure):
			var fell := Game.rules.state.facts.count(FactTypes.VISITOR_FELL, {"visitor": visitor_id}) > 0
			var taken := Game.rules.state.facts.count(FactTypes.RINGMASTER_TOOK, {"visitor": visitor_id}) > 0
			_lost[figure] = TAKEN if taken else 0.0 if fell else LETS_GO
		else:
			figure.queue_free()
	_shown = riding
	if stay:
		return
	for index: int in mini(_shown.size(), SPOTS.size()):
		var figure := _figure(_shown[index], SPOTS[index])
		if figure != null:
			_figures[_shown[index]] = figure
			add_child(figure)


func _clear() -> void:
	for figure: MeshInstance3D in _figures.values() + _lost.keys():
		figure.queue_free()
	_figures.clear()
	_lost.clear()


func _in_view(figure: MeshInstance3D) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var half := (figure.mesh as QuadMesh).size * 0.5
	for corner: Vector2 in [Vector2.ZERO, Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		if camera.is_position_in_frustum(figure.global_transform * Vector3(corner.x * half.x, corner.y * half.y, 0.0)):
			return true
	return false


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
