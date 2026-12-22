# The faces pressed on the right window's glass during the Feira's siege (card
# #49; docs/brainstorm.md, "A Feira: o cerco"): the visitors' bodies on a road in
# 3D (card #184), or dark figures cut from their portraits on a painted one, just outside the window, swaying as the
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
## Where each one stands, in the cabin's space (the right wall is at x 1.225,
## the window's middle at z 0.175): close to the glass at its two edges and
## low, so only part of each head shows and the stop stays in sight between
## them, where the player aims at the crowd.
const SPOTS: Array[Vector3] = [Vector3(1.5, 0.3, -0.3), Vector3(1.55, 0.25, 0.62)]
## What they turn their faces to: the right window (Cabin/WindowSpot).
const FACING := Vector3(1.0, 1.2, 0.42)
## Nearly black, against the night outside.
const SHADE := Color(0.08, 0.08, 0.09)
const SWAY := 0.03
## On a road in 3D (card #184) they are the visitors' bodies, held up
## against the wall so the window cuts them at the chest, one at each side: between
## them the player picks a named visitor of the crowd. Where each one's eyes
## are, in the cabin's space, and how much of their paint the dark leaves.
const EYES: Array[Vector3] = [Vector3(1.87, 1.1, 0.17), Vector3(1.45, 0.98, -0.86)]
const BODY_TINT := Color(0.4, 0.38, 0.38)
const EYES_SHARE := 0.92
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
	var region := Game.content.region(Game.rules.current_region())
	if region != null and region.stage != null and region.stage.in_3d and _fill_bodies():
		return
	var textures := Crowd.portraits()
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


func _fill_bodies() -> bool:
	var ids := Game.content.visitors().filter(func(def: VisitorDef) -> bool: return BenchRiders.body_of(def.id) != null)
	for index: int in EYES.size() if not ids.is_empty() else 0:
		var def: VisitorDef = ids[(index + 2) % ids.size()]
		var body := Crowd.body_in(def.body, StandardMaterial3D.new(), BODY_TINT)
		Crowd.pose_arms(body, index, false, true)
		var tall := 0.0
		for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			if mesh.layers == WorldView.ACCENT_LAYER:
				continue
			# Only the cabin's own lantern: the road's, five times it, burns them white.
			mesh.layers = 1
			tall = maxf(tall, mesh.get_aabb().end.y)
		body.name = "Face%d" % index
		body.position = EYES[index] - Vector3(0.0, tall * EYES_SHARE, 0.0)
		body.set_meta(&"rest_z", body.position.z)
		var toward := FACING - EYES[index]
		# The models face -Z.
		body.rotation.y = atan2(-toward.x, -toward.z)
		add_child(body)
	return not ids.is_empty()
