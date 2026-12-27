# The search as the player sees it (card #216, on trial): the right hand digs in the
# place, the place jolts, what is in it flies out, and the find comes up held in it.
# The glove has no bones: its fingers are bent here, point by point, round what it
# takes, each find by where a hand would (Matheus, 27/12: they floated, or went through).
# It hangs from the eyes. Before this the search was a bar and a rustle of cloth
# (Matheus, 26/12: "ta bem ruim").
class_name RummageHand
extends Node3D

const HAND := preload("res://assets/graphics/player/open_hand.glb")
const GLOVE := preload("res://assets/graphics/player/open_glove.tres")
## Seconds of each dig: in, a sweep, and out.
const DIG := 0.85
## Where the hand is before digging, at the bottom of a dig, and showing a find.
const AWAY := Vector3(0.3, -0.62, -0.34)
const OVER := Vector3(0.15, -0.17, -0.5)
const DEEP := Vector3(0.04, -0.16, -0.78)
const SHOWS := Vector3(0.13, -0.2, -0.44)
const HOLDS := Vector3(0.1, -0.13, -0.42)
const SHOW_SECONDS := 1.9
## How each find is held: its longest side in the hand; where the hand takes it (in the
## model's space); half as thick as it is there; the radius the fingers bend to, wider than
## the find, or they end inside it; how far along them it lies; the hand's turn round it,
## 0 from the player's side and 90 from behind it, where the fingertips and the thumb come
## out before it; how far the thumb comes round; and whether it lies on the open palm.
const GRIPS: Dictionary[StringName, Dictionary] = {
	&"find.medicine": {"size": 0.155, "at": Vector3(0.0, -0.1, 0.0), "thick": 0.025, "bend": 0.036, "along": -0.008, "turn": 75.0, "thumb": 1.5},
	&"find.lamp_oil": {"size": 0.2, "at": Vector3(0.245, 0.03, 0.0), "thick": 0.013, "bend": 0.016, "along": 0.0, "turn": 40.0, "thumb": 1.1},
	&"find.rope": {"size": 0.24, "at": Vector3(0.156, 0.1, 0.0), "thick": 0.012, "bend": 0.016, "along": 0.0, "turn": 40.0, "thumb": 1.1},
	&"find.page": {"size": 0.2, "at": Vector3(0.12, -0.12, -0.03), "thick": 0.004, "bend": 0.12, "along": 0.03, "turn": 80.0, "thumb": 1.1},
	&"find.candles": {"size": 0.14, "at": Vector3(0.0, -0.236, 0.0), "thick": 0.002, "bend": 0.11, "along": 0.01, "turn": 50.0, "thumb": 0.35, "under": true},
	&"find.food": {"size": 0.13, "at": Vector3(-0.13, 0.0, 0.0), "thick": 0.036, "bend": 0.043, "along": -0.004, "turn": 75.0, "thumb": 1.5},
}
## Of the food only the bread fits a hand: the tin and the crumb lie past this x.
const BREAD_ENDS := 0.07
## In the glove's space: where the fingers begin, on the palm; the way they point; and
## the way the palm looks.
const KNUCKLES := Vector3(0.0, 0.012, -0.028)
const FINGERS := Vector3(0.0, 0.9135, -0.4067)
const PALM := Vector3(0.0, -0.4067, -0.9135)
## The thumb is what is past this x (the forefinger never is), whole at the second.
const THUMB := Vector2(-0.040, -0.054)
## The sleeve of the hand that shows, from inside the cuff back to where the player's body is: without it the arm
## ended in the air.
const CUFF := Vector3(0.0, -0.082, 0.07)
const ARM := Vector3(0.0, -0.42, 0.907)
const SLEEVE := 0.5
const WRIST_BENDS := 0.6
## The player's shoulder, from the eyes.
const SHOULDER := Vector3(0.3, -0.5, 0.05)
const CLOTH := preload("res://assets/graphics/refuge/surface_cloth.png")
const GIVES_BACK := 0.4
const RATE := 11.0

## Told at the bottom of each dig, how hard from 0 to 1.
signal dug(strength: float)

var _hand := HAND.instantiate() as Node3D
var _held := Node3D.new()
var _time := 0.0
var _digs := -1
var _sweep := 0.0
var _showing := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	for mesh: MeshInstance3D in _hand.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = GLOVE
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		WorldView.cover_accent(mesh, GLOVE.z_clip_scale)
	add_child(_hand)
	add_child(_held)
	_hand.position = AWAY
	_hand.hide()


## The find in the hand, or null for the empty palm.
func show_find(find: FindDef) -> void:
	_showing = SHOW_SECONDS
	for old: Node in _held.get_children():
		_held.remove_child(old)
		old.queue_free()
	if find == null:
		return
	var grip := GRIPS[find.id]
	var model := find.model.instantiate() as Node3D
	model.name = "Find"
	_held.add_child(model)
	for mesh: MeshInstance3D in RefugeCamp.meshes_of(model):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if find.id == &"find.food":
			var to_model := model.global_transform.affine_inverse() * mesh.global_transform
			mesh.mesh = without(mesh.mesh, func(box: AABB) -> bool: return (to_model * box).end.x > BREAD_ENDS)
		_draw_near(mesh)
	model.scale *= float(grip["size"]) / find_box().get_longest_axis_size()
	model.position = -(model.basis * (grip["at"] as Vector3))
	var glove := _closed(grip)
	glove.name = "Glove"
	_held.add_child(glove)
	# It comes up from where it dug.
	_held.position = _hand.position


# As near as the glove is drawn, or the fingers behind a page would come out before it.
func _draw_near(mesh: MeshInstance3D) -> void:
	StopModel.dress(mesh)
	for surface: int in mesh.mesh.get_surface_count():
		var material := mesh.get_active_material(surface).duplicate() as BaseMaterial3D
		material.use_z_clip_scale = true
		material.z_clip_scale = GLOVE.z_clip_scale
		_light_a_little(material)
		mesh.set_surface_override_material(surface, material)
	mesh.material_override = null
	WorldView.cover_accent(mesh, GLOVE.z_clip_scale)


## What the hand holds, as it holds it.
func find_box() -> AABB:
	var box := AABB()
	for mesh: MeshInstance3D in RefugeCamp.meshes_of(_held.get_node(^"Find")):
		var part := _held.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		box = part if box.size == Vector3.ZERO else box.merge(part)
	return box


## This mesh without the triangles whose box this says to drop.
static func without(mesh: Mesh, drops: Callable) -> ArrayMesh:
	var left := ArrayMesh.new()
	for surface: int in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var points := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var indices := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
		var kept := PackedInt32Array()
		for at: int in range(0, indices.size(), 3):
			var box := AABB(points[indices[at]], Vector3.ZERO).expand(points[indices[at + 1]]).expand(points[indices[at + 2]])
			if not drops.call(box):
				kept.append_array(indices.slice(at, at + 3))
		if kept.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = kept
		left.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		left.surface_set_material(left.get_surface_count() - 1, mesh.surface_get_material(surface))
	return left


# From the cuff to the shoulder, which is there in the space the glove hangs in.
static func _sleeve(glove: Transform3D, shoulder: Vector3) -> MeshInstance3D:
	var sleeve := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.bottom_radius = 0.041
	tube.top_radius = 0.075
	tube.height = SLEEVE
	tube.radial_segments = 14
	tube.cap_bottom = false
	tube.cap_top = false
	sleeve.mesh = tube
	var cloth := StandardMaterial3D.new()
	cloth.albedo_texture = CLOTH
	cloth.albedo_color = Color(0.3, 0.27, 0.26)
	cloth.uv1_scale = Vector3(3.0, 4.0, 1.0)
	cloth.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	cloth.roughness = 1.0
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	_light_a_little(cloth)
	cloth.use_z_clip_scale = true
	cloth.z_clip_scale = GLOVE.z_clip_scale
	sleeve.material_override = cloth
	sleeve.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	WorldView.cover_accent(sleeve, GLOVE.z_clip_scale)
	# The wrist bends only so far.
	var way := ARM.normalized().slerp((glove.affine_inverse() * shoulder - CUFF).normalized(), WRIST_BENDS)
	sleeve.transform = Transform3D(Basis(Quaternion(Vector3.UP, way)), CUFF + way * SLEEVE * 0.5)
	return sleeve


# The lantern is behind what the hand shows: as the glove, it gives back some light.
static func _light_a_little(material: BaseMaterial3D) -> void:
	material.emission_enabled = true
	material.emission = material.albedo_color
	material.emission_texture = material.albedo_texture
	material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY if material.albedo_texture != null else BaseMaterial3D.EMISSION_OP_ADD
	material.emission_energy_multiplier = GIVES_BACK


# The glove bent round the grip, whose middle is at the origin and whose length is up.
func _closed(grip: Dictionary) -> MeshInstance3D:
	var open := _hand.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var bend := float(grip["bend"])
	var thumb_round := float(grip["thumb"])
	var arrays := open.mesh.surface_get_arrays(0)
	var points := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var normals := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
	var round_at := KNUCKLES + PALM * bend
	for index: int in points.size():
		var from := points[index] - KNUCKLES
		var along := maxf(from.dot(FINGERS), 0.0)
		var thumb := smoothstep(THUMB.x, THUMB.y, points[index].x) * smoothstep(-0.06, -0.02, from.dot(FINGERS))
		var turn := along / bend
		var finger := points[index]
		if along > 0.0:
			var out := bend - from.dot(PALM)
			finger = round_at + Vector3(from.x, 0.0, 0.0) + (FINGERS * sin(turn) - PALM * cos(turn)) * out
		points[index] = finger.lerp(round_at + (points[index] - round_at).rotated(Vector3.LEFT, thumb * thumb_round), thumb)
		normals[index] = normals[index].rotated(Vector3.LEFT, lerpf(-turn, thumb * thumb_round, thumb))
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	var bent := ArrayMesh.new()
	bent.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var glove := MeshInstance3D.new()
	glove.mesh = bent
	glove.material_override = GLOVE
	glove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	WorldView.cover_accent(glove, GLOVE.z_clip_scale)
	var turned := deg_to_rad(grip["turn"])
	var fingers := Vector3(-sin(turned), 0.0, -cos(turned))
	var palm := Vector3.UP if grip.has("under") else Vector3(-cos(turned), 0.0, sin(turned))
	var to := Basis(palm.cross(fingers), fingers, palm) * Basis(Vector3.RIGHT, FINGERS, PALM).inverse()
	var middle := KNUCKLES + PALM * float(grip["thick"]) + FINGERS * float(grip["along"])
	glove.transform = Transform3D(to, -(to * middle))
	glove.add_child(_sleeve(glove.transform, SHOULDER - HOLDS))
	return glove


func shows() -> bool:
	return _showing > 0.0


func advance(delta: float, digging: bool) -> void:
	_showing = maxf(_showing - delta, 0.0)
	var to := AWAY
	var turn := Vector3(-1.9, 0.25, 0.0)
	if _showing > 0.35:
		to = SHOWS
		turn = Vector3(-0.75, 0.5, 0.35)
	elif digging and _showing <= 0.0:
		_time += delta
		var dig := int(_time / DIG)
		var share := fmod(_time, DIG) / DIG
		var down := sin(share * PI)
		if dig != _digs and share > 0.35:
			_digs = dig
			_sweep = _rng.randf_range(-0.16, 0.12)
			dug.emit(_rng.randf_range(0.5, 1.0))
		to = OVER.lerp(DEEP, down) + Vector3(_sweep * down + 0.025 * sin(_time * 21.0) * down, 0.0, 0.0)
		turn = Vector3(-1.0 - 0.45 * down, 0.3 + _sweep * 2.0, 0.3 * sin(_time * 9.0) * down)
	var share_now := 1.0 - exp(-RATE * delta)
	_hand.position = _hand.position.lerp(to, share_now)
	_hand.quaternion = _hand.quaternion.slerp(Quaternion.from_euler(turn), share_now)
	var holds := _held.get_child_count() > 0
	_held.position = _held.position.lerp(HOLDS if _showing > 0.35 else AWAY, share_now)
	# Turning past the eyes: from the side a page is only a line.
	_held.rotation = Vector3(0.15, (_showing - SHOW_SECONDS * 0.5) * 0.35, -0.3)
	_held.visible = holds and (_showing > 0.0 or _held.position.distance_to(AWAY) > 0.05)
	_hand.visible = not _held.visible and _hand.position.distance_to(AWAY) > 0.03
