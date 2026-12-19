# The faces pressed on the right window's glass during the Feira's siege (card
# #49; docs/brainstorm.md, "A Feira: o cerco"): dark figures cut from the
# portraits the visitors already have, just outside the window, swaying as the
# crowd pushes. The cloth (game/carriage/window_cloth.gd) hides them simply by
# standing in front of them, as it hides the stop.
# It reconciles with the core on every state change (RunRules.siege_active),
# like the step's riders (step_riders.gd), so a run loaded mid-siege shows them.
# Decoration (docs/arquitetura.md, section 6): it touches no rule, and the sway
# draws from no generator.
# Left out on purpose: whose faces these are (the named visitors stand in the
# crowd on the stop's painting, game/stop/crowd.gd, where the player calls
# them), and the cloth stirring as they push.
class_name WindowCrowd
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
const Portrait := preload("res://game/door/portrait.gd")
## Where each one stands, in the cabin's space (the right wall is at x 1.025,
## the window's middle at z 0.175): close to the glass, across its width, at the
## height the door's portrait stands at.
const SPOTS: Array[Vector3] = [Vector3(1.25, 0.5, -0.05), Vector3(1.3, 0.45, 0.2), Vector3(1.22, 0.55, 0.42)]
## What they turn their faces to: the right window (Cabin/WindowSpot).
const FACING := Vector3(0.7, 1.2, 0.2)
## Nearly black, against the night outside.
const SHADE := Color(0.08, 0.08, 0.09)
const SWAY := 0.03
const SWAY_RATE := 0.9

var _time := 0.0


func _ready() -> void:
	visible = false
	Game.state_changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	for index: int in get_child_count():
		var figure := get_child(index) as Node3D
		figure.position.z = figure.get_meta(&"rest_z", figure.position.z) + sin(_time * SWAY_RATE * TAU + index * 2.1) * SWAY


func _refresh() -> void:
	var besieged := Game.rules != null and Game.rules.siege_active()
	if besieged and get_child_count() == 0:
		_fill()
	visible = besieged


func _fill() -> void:
	var textures: Array[Texture2D] = []
	for def: VisitorDef in Game.content.visitors():
		if def.portrait != null and def.portrait.texture != null:
			textures.append(def.portrait.texture)
	if textures.is_empty():
		return
	for index: int in SPOTS.size():
		var texture := textures[index % textures.size()]
		var size := Vector2(texture.get_size()) * Portrait.PIXEL_SIZE
		var mesh := QuadMesh.new()
		mesh.size = size
		var figure := MeshInstance3D.new()
		figure.name = "Face%d" % index
		figure.mesh = mesh
		figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		figure.material_override = Stage.panel_material(texture, SHADE, null)
		figure.position = SPOTS[index] + Vector3(0.0, size.y * 0.5, 0.0)
		figure.set_meta(&"rest_z", figure.position.z)
		var toward := FACING - SPOTS[index]
		figure.rotation.y = atan2(toward.x, toward.z)
		add_child(figure)
