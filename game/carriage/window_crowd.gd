# The people pressed on both windows during the Feira's siege (cards #49 and #229;
# docs/brainstorm.md, "A Feira: o cerco"): bodies on a road in 3D (card #184), or
# dark figures cut from the portraits on a painted one, just outside the glass,
# swaying as the crowd pushes. The cloths (game/carriage/window_cloth.gd) hide them
# simply by standing in front of them, as they hide the stop.
# The two windows do not say the same. The right one has the post, where the player
# aims at the crowd and calls somebody by name: there they keep to the edges. Nobody
# is called through the left one, so its glass is full from side to side, and
# nothing behind it is lit or answers.
# They are nobody: a dark shape with the hands lit (window_crowd.gdshader). They wear
# the visitors' bodies, a different one at each place of the two windows, and only of
# who is out there: on board, at the door or at the glass already, they would be one
# person in two places. With few left out there, a place stays empty.
# It reconciles with the core on every state change (RunRules.siege_active),
# like the step's riders (step_riders.gd), so a run loaded mid-siege shows them.
# Decoration (docs/arquitetura.md, section 6): it touches no rule, and the sway
# draws from no generator.
# Left out on purpose: whose bodies these are (the named visitors stand in the
# crowd at the stop, game/stop/crowd.gd, where the player calls them); the ones
# farther off on the left, who ride in with that crowd; and the cloth stirring as
# they push.
class_name WindowCrowd
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
const Portrait := preload("res://game/door/portrait.gd")
const Exterior := preload("res://game/carriage/carriage_exterior.gd")
const SHADER := preload("res://game/carriage/window_crowd.gdshader")
## Where each portrait stands, in the cabin's space (the right wall is at x 1.225, the
## left one at -1.225, the windows' middle at z 0.175): close to the glass at the
## right one's two edges and low, so only part of each head shows and the stop stays
## in sight between them, where the player aims at the crowd; and across the left one.
const SPOTS: Array[Vector3] = [Vector3(1.5, 0.3, -0.3), Vector3(1.55, 0.25, 0.62), Vector3(-1.5, 0.35, -0.12), Vector3(-1.6, 0.4, 0.45)]
## What they turn their faces to: the seat at the right window (Cabin/WindowSpot),
## and the middle of the cabin from the left one.
const FACING := Vector3(1.0, 1.2, 0.42)
const FACING_LEFT := Vector3(-0.2, 1.2, 0.2)
## Nearly black, against the night outside.
const SHADE := Color(0.08, 0.08, 0.09)
const SWAY := 0.03
## Bodies held up against the wall, so the window cuts them at the chest. Where each
## one's eyes are, in the cabin's space. At the right window, one at each
## side: between them the player picks a named visitor of the crowd.
const EYES: Array[Vector3] = [Vector3(1.87, 1.1, 0.17), Vector3(1.45, 0.98, -0.86)]
## This one of them stands where the step's riders do, and leaves it to them.
const ON_THE_STEP := 1
## At the left window: two at the glass and one looking over them.
const EYES_LEFT: Array[Vector3] = [Vector3(-1.8, 1.16, -0.1), Vector3(-1.84, 1.05, 0.48), Vector3(-2.15, 1.42, 0.2)]
const DARK := Color(0.16, 0.14, 0.14)
const HANDS := Color(1.0, 0.92, 0.86)
## How far ahead of a body the light begins to reach, and has all of it, in metres:
## between the farthest face and the nearest wrist.
const AHEAD := Vector2(0.14, 0.2)
const EYES_SHARE := 0.92
const SWAY_RATE := 0.9

## Who rides on the step, where one of these would stand.
@export var riders: StepRiders

var _time := 0.0
# Someone was on the step in this siege: the place by it stays empty.
var _step_taken := false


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
		# Called to the door, or let in: their shape goes once nobody looks.
		if figure.has_meta(&"of") and not _is_out_there(figure.get_meta(&"of")) and not _in_view(figure):
			figure.queue_free()


func _refresh() -> void:
	var besieged := Game.rules != null and Game.rules.siege_active()
	if besieged and not visible:
		_fill()
		_step_taken = false
	visible = besieged
	var by_the_step := get_node_or_null("Right%d" % ON_THE_STEP) as Node3D
	if by_the_step != null and besieged:
		# One the road has just lost may still be there, in sight.
		_step_taken = _step_taken or not Game.rules.travellers(VisitorInstance.ON_STEP).is_empty() or (riders != null and riders.anyone())
		by_the_step.visible = not _step_taken


# Anew at each siege: who is in the crowd, whose bodies these avoid, changes.
func _fill() -> void:
	for figure: Node in get_children():
		remove_child(figure)
		figure.queue_free()
	var region := Game.content.region(Game.rules.current_region())
	if region != null and region.stage != null and region.stage.in_3d and _fill_bodies():
		return
	var textures := Crowd.portraits()
	# With fewer portraits than places, a place stays empty: never the same one twice.
	for index: int in mini(SPOTS.size(), textures.size()):
		# One at each window before the second at either.
		var spot := SPOTS[[0, 2, 1, 3][index]]
		var size := Vector2(textures[index].get_size()) * Portrait.PIXEL_SIZE
		var mesh := QuadMesh.new()
		mesh.size = size
		var figure := MeshInstance3D.new()
		figure.mesh = mesh
		figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		figure.material_override = Stage.panel_material(textures[index], SHADE, null)
		var toward := _looks_at(spot) - spot
		figure.rotation.y = atan2(toward.x, toward.z)
		_put(figure, "Left" if spot.x < 0.0 else "Right", spot + Vector3(0.0, size.y * 0.5, 0.0))


func _fill_bodies() -> bool:
	var defs := _out_there()
	var places := EYES + EYES_LEFT
	for index: int in mini(places.size(), defs.size()):
		# One at each window first; the one by the step, often not there, last.
		var at := places[[0, 2, 3, 4, 1][index]]
		var body := Crowd.body_in(defs[index].body, StandardMaterial3D.new(), Color.WHITE)
		Crowd.pose_arms(body, index, false, true)
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter(&"paint", defs[index].body.albedo)
		material.set_shader_parameter(&"dark", DARK)
		material.set_shader_parameter(&"hands", HANDS)
		material.set_shader_parameter(&"ahead", AHEAD)
		var tall := 0.0
		for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			if mesh.layers == WorldView.ACCENT_LAYER:
				continue
			mesh.material_override = material
			# As the carriage's outside: the moon, the lightning and the cabin's own lantern.
			# The lantern on the road, five times that one, burns them white.
			mesh.layers = Exterior.SHELL_LAYER
			tall = maxf(tall, mesh.get_aabb().end.y)
		var toward := _looks_at(at) - at
		# The models face -Z.
		body.rotation.y = atan2(-toward.x, -toward.z)
		body.set_meta(&"of", defs[index].id)
		_put(body, "Left" if at.x < 0.0 else "Right", at - Vector3(0.0, tall * EYES_SHARE, 0.0))
	return Game.content.visitors().any(func(def: VisitorDef) -> bool: return BenchRiders.body_of(def.id) != null)


# Everyone out there with a model, those the player can call by name last.
func _out_there() -> Array[VisitorDef]:
	var named := Game.rules.crowd_in_view()
	var strangers: Array[VisitorDef] = []
	var others: Array[VisitorDef] = []
	for def: VisitorDef in Game.content.visitors():
		if BenchRiders.body_of(def.id) != null and _is_out_there(def.id):
			(others if def.id in named else strangers).append(def)
	return strangers + others


func _is_out_there(visitor_id: StringName) -> bool:
	var visitor: VisitorInstance = Game.rules.state.visitors.get(visitor_id) if Game.rules != null else null
	return visitor != null and visitor.place == VisitorInstance.AWAY and visitor_id != Game.rules.face_at_window()


func _in_view(figure: Node3D) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	for up: float in [0.6, 1.0, 1.4]:
		for aside: float in [-0.35, 0.0, 0.35]:
			if camera.is_position_in_frustum(figure.global_transform * Vector3(aside, up, 0.0)):
				return true
	return false


func _put(figure: Node3D, side: String, at: Vector3) -> void:
	figure.name = "%s%d" % [side, find_children(side + "*", "", false, false).size()]
	figure.position = at
	figure.set_meta(&"rest_z", at.z)
	add_child(figure)


func _looks_at(from: Vector3) -> Vector3:
	return FACING if from.x > 0.0 else FACING_LEFT
