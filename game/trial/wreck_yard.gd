# The ground around the broken cart for a player on foot (card #216, on trial): what
# stops the body, the steps under the door, the four places to rummage, the rope
# around the player's waist and the candle in the carriage's window.
# It stands on what the stop already shows (game/stop/stop_model.gd), whose pieces
# have no bodies, since until now nobody went down there; only the chest at the end
# of the rope is its own.
# In the carriage's space, as the camp is (game/refuge/camp.gd).
class_name WreckYard
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
const Exterior := preload("res://game/carriage/carriage_exterior.gd")
const SEARCH := &"trial_search"
const KNOCK := &"trial_knock"
const GROUND := Stage.GROUND_HEIGHT
## The foot of the door, on the ground.
const DOOR := Vector3(0.0, GROUND, -1.025)
## Where the rope is tied, and how far from there the player goes.
const TIED := Vector3(0.42, -0.05, -1.15)
const ROPE := 13.2
## The chest down the road, where the rope ends and the Apresentador comes from.
const CHEST := Vector3(1.3, GROUND, -13.9)
## Lower than this nothing stops the body.
const LOW := 0.35
## How far over a piece the sight finds it.
const MARGIN := 0.25
const SILL_GAP := 0.05
const ROPE_POINTS := 24
const CANDLE := Vector3(1.12, 1.2, 0.2)
## Whoever minds the door, seen in the window behind the candle.
const MINDER := Vector3(1.0, 0.45, 0.42)


## A place to rummage: each pull takes the same time, and gives a find (a
## translation key) or nothing.
class Place:
	var pulls: Array[String]
	var taken := 0
	var progress := 0.0
	var pick: Area3D

	func _init(holds: Array[String]) -> void:
		pulls = holds

	func empty() -> bool:
		return taken >= pulls.size()


var places: Array[Place] = []
## What the Apresentador goes round: x, z and radius.
var solids: Array[Vector3] = []
var knock_pick: Area3D

var _body := StaticBody3D.new()
var _rope := MeshInstance3D.new()
var _rope_mesh := ImmediateMesh.new()
var _candle := Node3D.new()
var _candle_light := OmniLight3D.new()
var _time := 0.0


## `pieces` are the stop's, standing where the player will see them.
func build(pieces: Array[Node3D], rng: RandomNumberGenerator) -> void:
	_body.collision_mask = 0
	add_child(_body)
	_block(Vector3(80.0, 0.4, 80.0), Transform3D(Basis.IDENTITY, Vector3(0.0, GROUND - 0.2, 0.0)))
	_steps()
	_carriage()
	for piece: Node3D in pieces:
		_stop_at(piece)
	var chest := RefugeCamp.CRATE.instantiate() as Node3D
	add_child(chest)
	chest.position = CHEST
	chest.rotation.y = 0.4
	chest.scale = Vector3.ONE * 1.15
	_dress(chest)
	_stop_at(chest)
	_ember(CHEST + Vector3(0.1, 1.0, 0.7))
	# Each place's pulls come in any order, so the player never knows if the next
	# one is worth staying for.
	_place(_nearest(pieces, "crate", TIED), ["ui.trial.find.candles", "ui.trial.find.food", ""], rng)
	_place(_nearest(pieces, "cart", TIED), ["ui.trial.find.oil", "ui.trial.find.food", ""], rng)
	_place(_nearest(pieces, "crate_open", TIED), ["ui.trial.find.medicine", "ui.trial.find.candles", ""], rng)
	_place(chest, ["ui.trial.find.page", "ui.trial.find.rope", "ui.trial.find.medicine"], rng)
	knock_pick = _pick(KNOCK, AABB(Vector3(-0.4, 0.0, -0.08), Vector3(0.8, 1.8, 0.16)), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -1.22)))
	knock_pick.collision_layer = 0
	_lay_rope()


## The door as seen from outside, where its model has no face: until now nobody saw
## it shut from there. It hangs from the hinge, so it swings with the door.
func board_the_door(hinge: Node3D) -> void:
	for index: int in 5:
		var plank := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.136, 1.64, 0.03)
		plank.mesh = box
		plank.material_override = _wood(1.5 - 0.22 * (index % 3))
		plank.position = Vector3(0.07 + 0.14 * index, 0.825, -0.05 - 0.006 * (index % 2))
		_hang(plank, hinge)
	for height: float in [0.35, 1.3]:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.7, 0.11, 0.03)
		bar.mesh = box
		bar.material_override = _wood(1.0)
		bar.position = Vector3(0.35, height, -0.08)
		_hang(bar, hinge)


func _hang(part: MeshInstance3D, hinge: Node3D) -> void:
	part.layers = RefugeCamp.LAYERS
	hinge.add_child(part)
	WorldView.cover_accent(part)


static func _wood(tone: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = preload("res://assets/graphics/cabin/surface_wood.png")
	material.albedo_color = Color(0.36, 0.25, 0.19) * tone
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.uv1_scale = Vector3(1.0, 2.0, 1.0)
	material.roughness = 1.0
	return material


## The candle in the window and whoever minds the door behind it.
func light_candle(minder: VisitorDef) -> void:
	add_child(_candle)
	var flame := MeshInstance3D.new()
	var drop := SphereMesh.new()
	drop.radius = 0.035
	drop.height = 0.16
	flame.mesh = drop
	flame.material_override = _glow(Color(1.0, 0.82, 0.62))
	flame.position = CANDLE
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_candle.add_child(flame)
	_candle_light.light_color = Color(1.0, 0.62, 0.34)
	_candle_light.omni_range = 11.0
	_candle_light.position = CANDLE + Vector3(0.45, 0.0, 0.2)
	_candle.add_child(_candle_light)
	# The whole opening glows: from the cart a flame alone is two pixels, and it going
	# out is the only warning the player gets.
	var glow := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = Vector2(0.95, 0.8)
	glow.mesh = pane
	glow.material_override = _glow(Color(0.62, 0.36, 0.19))
	glow.position = Vector3(0.9, 1.25, 0.42)
	glow.rotation.y = PI * 0.5
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_candle.add_child(glow)
	if minder.portrait != null and minder.portrait.texture != null:
		var figure := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(minder.portrait.texture.get_size()) * preload("res://game/door/portrait.gd").PIXEL_SIZE
		figure.mesh = quad
		figure.material_override = Stage.panel_material(minder.portrait.texture, Color(0.8, 0.62, 0.5), null)
		figure.position = MINDER + Vector3(0.0, quad.size.y * 0.5, 0.0)
		figure.rotation.y = PI * 0.5
		figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_candle.add_child(figure)


func put_candle_out() -> void:
	_candle.hide()


func candle_burns() -> bool:
	return _candle.is_inside_tree() and _candle.visible


func place_of(pick: Area3D) -> Place:
	for place: Place in places:
		if place.pick == pick:
			return place
	return null


## Where the rope lets the player be: this point, or the nearest it reaches.
static func held(at: Vector3) -> Vector3:
	var off := Vector2(at.x - TIED.x, at.z - TIED.z).limit_length(ROPE)
	return Vector3(TIED.x + off.x, at.y, TIED.z + off.y)


## How much of the rope is out, from 0 to 1.
static func stretch(at: Vector3) -> float:
	return clampf(Vector2(at.x - TIED.x, at.z - TIED.z).length() / ROPE, 0.0, 1.0)


## Draws the rope to the player's waist: on the ground while there is slack, up as
## it tightens.
func pull_rope(waist: Vector3) -> void:
	_rope.show()
	var tight := pow(stretch(waist), 6.0)
	var points := PackedVector3Array()
	for index: int in ROPE_POINTS + 1:
		var share := float(index) / ROPE_POINTS
		var at := TIED.lerp(waist, share)
		var slack := 1.0 - tight
		var fall := smoothstep(0.0, 0.18, share) * (1.0 - smoothstep(0.86, 1.0, share)) * slack
		at.y = lerpf(at.y - 0.25 * sin(share * PI), GROUND + 0.03, fall)
		at.x += sin(share * 17.0) * 0.16 * fall
		points.append(at)
	_rope_mesh.clear_surfaces()
	_rope_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in ROPE_POINTS:
		var ahead := (points[index + 1] - points[index]).normalized()
		var side := ahead.cross(Vector3.UP).normalized() * 0.018
		var up := side.cross(ahead)
		for across: Vector3 in [side, up]:
			for corner: Vector3 in [points[index] - across, points[index + 1] - across, points[index + 1] + across, points[index] - across, points[index + 1] + across, points[index] + across]:
				_rope_mesh.surface_set_normal(Vector3.UP)
				_rope_mesh.surface_add_vertex(corner)
	_rope_mesh.surface_end()


func drop_rope() -> void:
	_rope.hide()


func _process(delta: float) -> void:
	_time += delta
	_candle_light.light_energy = 5.0 * (1.0 + 0.1 * sin(_time * 8.1) + 0.07 * sin(_time * 14.7))


func _lay_rope() -> void:
	_rope.mesh = _rope_mesh
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = Color("#A98269")
	hemp.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rope.material_override = hemp
	_rope.layers = RefugeCamp.LAYERS
	_rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rope)
	_rope.hide()


# As the camp's, one ramp under the treads, but it meets the floor SILL_GAP before the
# floor's edge: meeting past it, the edge caught the body at some strides.
func _steps() -> void:
	var steps := RefugeCamp.STEPS_MODEL.instantiate() as Node3D
	steps.position = DOOR
	add_child(steps)
	_dress(steps)
	var sill := RefugeCamp.SILL
	var run := RefugeCamp.TREAD * RefugeCamp.STEPS + 0.15
	_block(Vector3(0.8, 0.1, Vector2(run, sill).length()), Transform3D(Basis.from_euler(Vector3(-atan2(sill, run), 0.0, 0.0)), DOOR + Vector3(0.0, sill * 0.5 - 0.05, -run * 0.5 - SILL_GAP)))


func _carriage() -> void:
	_block(Vector3(3.5, 0.8, 5.9), Transform3D(Basis.IDENTITY, DOOR + Vector3(0.0, 0.4, 3.02)))
	_block(Vector3(2.4, 1.2, 2.7), Transform3D(Basis.IDENTITY, DOOR + Vector3(0.0, 0.6, 7.3)))


func _stop_at(piece: Node3D) -> void:
	var box := _box_of(piece)
	if box.end.y < LOW:
		return
	var placed := global_transform.affine_inverse() * piece.global_transform
	_block(box.size, placed * Transform3D(Basis.IDENTITY, box.get_center()))
	var middle := placed * box.get_center()
	solids.append(Vector3(middle.x, middle.z, maxf(box.size.x, box.size.z) * 0.5 * placed.basis.get_scale().x + 0.25))


func _place(piece: Node3D, holds: Array[String], rng: RandomNumberGenerator) -> void:
	for index: int in range(holds.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var kept := holds[index]
		holds[index] = holds[other]
		holds[other] = kept
	var place := Place.new(holds)
	place.pick = _pick(SEARCH, _box_of(piece).grow(MARGIN), global_transform.affine_inverse() * piece.global_transform)
	places.append(place)


# The stop's piece of this model nearest to here. By the file of the model: an
# instanced scene keeps it.
func _nearest(pieces: Array[Node3D], model: String, to: Vector3) -> Node3D:
	var found: Node3D = null
	for piece: Node3D in pieces:
		if piece.scene_file_path.get_file() != model + ".glb":
			continue
		if found == null or to_local(piece.global_position).distance_to(to) < to_local(found.global_position).distance_to(to):
			found = piece
	return found


func _pick(use: StringName, box: AABB, at: Transform3D) -> Area3D:
	var pick := Area3D.new()
	pick.collision_layer = CabinWalker.USABLE
	pick.collision_mask = 0
	pick.monitoring = false
	pick.monitorable = false
	pick.set_meta(&"use", use)
	pick.transform = at
	var shape := BoxShape3D.new()
	shape.size = box.size
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.position = box.get_center()
	pick.add_child(holder)
	add_child(pick)
	return pick


func _block(size: Vector3, at: Transform3D) -> void:
	var shape := BoxShape3D.new()
	shape.size = size * at.basis.get_scale()
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.transform = at.orthonormalized()
	_body.add_child(holder)


func _box_of(piece: Node3D) -> AABB:
	var box := AABB()
	var into := piece.global_transform.affine_inverse()
	for mesh: MeshInstance3D in RefugeCamp.meshes_of(piece):
		if mesh.layers == WorldView.ACCENT_LAYER:
			continue
		var part := (into * mesh.global_transform) * mesh.get_aabb()
		box = part if box.size == Vector3.ZERO else box.merge(part)
	return box


func _dress(model: Node3D) -> void:
	for mesh: MeshInstance3D in RefugeCamp.meshes_of(model):
		mesh.layers = RefugeCamp.LAYERS
		StopModel.dress(mesh)
		WorldView.cover_accent(mesh)


# Barely enough for the chest to be made out from the cart.
func _ember(at: Vector3) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.32)
	light.light_energy = 0.9
	light.omni_range = 3.2
	light.light_cull_mask = RefugeCamp.LIT
	light.position = at
	add_child(light)


static func _glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
