# The ground around the broken cart for a player on foot (card #216, on trial): what
# stops the body, the steps under the door, the four places to rummage, the rope
# around the player's waist and the candle in the carriage's window.
# It stands on what the stop already shows (game/stop/stop_model.gd), whose pieces
# have no bodies, since until now nobody went down there; only the chest at the end
# of the rope, the steps and the candle are its own.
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
const CANDLE := Vector3(1.27, 1.0, -0.2)
## The right window as it opens outside (WIN, in tools/blender/exterior.py): its middle,
## and half its size along the wall and up.
const WINDOW := Vector3(1.28, 1.3, 0.06)
const OPENING := Vector2(0.39, 0.45)
## The cabin's own window is smaller and stands behind that one: from out here it was a
## window within the window. These go while the player is outside, and what of the walls
## is in this box.
const WALLS := ^"Cabin/CabinWalls/Walls"
const WINDOW_CLOTHS: Array[NodePath] = [^"Cabin/WindowCloth", ^"Cabin/RightRope"]
const IN_THE_WINDOW := AABB(Vector3(0.95, 0.88, -0.45), Vector3(0.4, 0.95, 1.0))
## What flies out of each kind of place, and how much a dig moves it.
const BITS: Dictionary[String, String] = {"crate": "wood", "cart": "wood", "straw": "straw", "chest": "cloth"}
const JOLTS: Dictionary[String, float] = {"crate": 1.0, "cart": 0.3, "straw": 0.8, "chest": 1.0}


## A place to rummage: each pull takes the same time, and gives a find (a
## translation key) or nothing.
class Place:
	var pulls: Array[String]
	var taken := 0
	var progress := 0.0
	var pick: Area3D
	## What it looks and sounds like: crate, cart, straw or chest.
	var kind: String
	var piece: Node3D
	var rest: Transform3D
	var jolt := 0.0

	func _init(holds: Array[String], of_kind: String) -> void:
		pulls = holds
		kind = of_kind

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
var _halo := Sprite3D.new()
var _bits: Dictionary[String, CPUParticles3D] = {}
var _time := 0.0
var minder: MinderFigure
var _walls_were: Mesh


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
	_place(_nearest(pieces, "crate", TIED), ["ui.trial.find.candles", "ui.trial.find.food", ""], "crate", rng)
	_place(_nearest(pieces, "cart", TIED), ["ui.trial.find.oil", "ui.trial.find.food", ""], "cart", rng)
	_place(_nearest(pieces, "crate_open", TIED), ["ui.trial.find.medicine", "ui.trial.find.candles", ""], "straw", rng)
	_place(chest, ["ui.trial.find.page", "ui.trial.find.rope", "ui.trial.find.medicine"], "chest", rng)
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


## The candle on the sill and whoever minds the door behind it, in the light of it.
func light_candle(of: VisitorDef) -> void:
	add_child(_candle)
	var wax := MeshInstance3D.new()
	var stick := CylinderMesh.new()
	stick.top_radius = 0.022
	stick.bottom_radius = 0.028
	stick.height = 0.13
	stick.radial_segments = 7
	wax.mesh = stick
	var tallow := StandardMaterial3D.new()
	tallow.albedo_color = Color(0.72, 0.6, 0.45)
	tallow.emission_enabled = true
	tallow.emission = Color(0.4, 0.2, 0.08)
	wax.material_override = tallow
	wax.position = CANDLE - Vector3(0.0, 0.1, 0.0)
	_candle.add_child(wax)
	WorldView.cover_accent(wax)
	var flame := MeshInstance3D.new()
	var drop := SphereMesh.new()
	drop.radius = 0.014
	drop.height = 0.065
	flame.mesh = drop
	flame.material_override = _glow(Color(1.0, 0.86, 0.62))
	flame.position = CANDLE
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_candle.add_child(flame)
	# From the cart a flame alone is a pixel, and it going out is the only warning.
	var fade := GradientTexture2D.new()
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color(1.0, 0.6, 0.28, 0.6))
	fade.gradient.set_color(1, Color(1.0, 0.45, 0.15, 0.0))
	_halo.texture = fade
	_halo.pixel_size = 0.013
	_halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_halo.position = CANDLE + Vector3(0.12, 0.0, 0.0)
	_candle.add_child(_halo)
	_candle_light.light_color = Color(1.0, 0.62, 0.34)
	_candle_light.omni_range = 8.0
	_candle_light.position = CANDLE + Vector3(0.55, 0.0, -0.1)
	_candle.add_child(_candle_light)
	if of.body == null:
		return
	# The face is lit from under, by a light that falls on nobody else.
	var window := Node3D.new()
	window.position = WINDOW
	window.rotation.y = -PI * 0.5
	_candle.add_child(window)
	minder = MinderFigure.standing(window, OPENING, of.body)
	var under := OmniLight3D.new()
	under.light_color = Color(1.0, 0.7, 0.42)
	under.light_energy = 0.5
	under.omni_range = 1.3
	under.light_cull_mask = SpyFigure.LIT_BY
	under.position = CANDLE + Vector3(0.14, 0.02, -0.06)
	_candle.add_child(under)


## Opens the window for whoever is outside, or gives the cabin its wall back.
func open_window(carriage: Node3D, wide: bool) -> void:
	var walls := carriage.get_node(WALLS) as MeshInstance3D
	if wide and _walls_were == null:
		_walls_were = walls.mesh
		walls.mesh = RummageHand.without(_walls_were, func(box: AABB) -> bool: return box.intersects(IN_THE_WINDOW))
	elif not wide and _walls_were != null:
		walls.mesh = _walls_were
		_walls_were = null
	for path: NodePath in WINDOW_CLOTHS:
		(carriage.get_node(path) as Node3D).visible = not wide


func put_candle_out() -> void:
	_candle.hide()


func candle_burns() -> bool:
	return _candle.is_inside_tree() and _candle.visible


## A dig in this place, at this point of it: it jolts and throws what it holds.
func dig(place: Place, at: Vector3, strength: float) -> void:
	place.jolt = strength
	var bits := _bits_of(BITS[place.kind])
	bits.position = at
	bits.restart()


## What a search leaves around: the place shows it was gone through.
func leave_scraps(place: Place, rng: RandomNumberGenerator) -> void:
	var middle := to_local(place.piece.global_position)
	for index: int in 6:
		var scrap := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(rng.randf_range(0.03, 0.07), 0.012, rng.randf_range(0.12, 0.34))
		scrap.mesh = box
		scrap.material_override = _stuff(BITS[place.kind])
		var way := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.55, 1.15)
		scrap.position = Vector3(middle.x + way.x, GROUND + 0.02, middle.z + way.y)
		scrap.rotation = Vector3(rng.randf_range(-0.1, 0.1), rng.randf() * TAU, 0.0)
		scrap.layers = RefugeCamp.LAYERS
		add_child(scrap)


func _bits_of(stuff: String) -> CPUParticles3D:
	if _bits.has(stuff):
		return _bits[stuff]
	var bits := CPUParticles3D.new()
	var piece := BoxMesh.new()
	piece.size = {"wood": Vector3(0.016, 0.008, 0.07), "straw": Vector3(0.006, 0.006, 0.13), "cloth": Vector3(0.04, 0.004, 0.05)}[stuff]
	piece.material = _stuff(stuff)
	bits.mesh = piece
	bits.amount = 14 if stuff == "straw" else 8
	bits.one_shot = true
	bits.explosiveness = 0.9
	bits.lifetime = 0.8
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bits.emission_sphere_radius = 0.12
	bits.direction = Vector3.UP
	bits.spread = 50.0
	bits.initial_velocity_min = 0.8
	bits.initial_velocity_max = 2.0
	bits.gravity = Vector3(0.0, -6.0, 0.0)
	bits.angle_min = -180.0
	bits.angle_max = 180.0
	bits.particle_flag_rotate_y = true
	bits.layers = RefugeCamp.LAYERS
	bits.emitting = false
	add_child(bits)
	_bits[stuff] = bits
	return bits


static func _stuff(stuff: String) -> StandardMaterial3D:
	if stuff == "wood":
		return _wood(1.6)
	var material := StandardMaterial3D.new()
	material.albedo_texture = load("res://assets/graphics/refuge/surface_%s.png" % stuff)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.roughness = 1.0
	return material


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
	var flicker := 1.0 + 0.1 * sin(_time * 8.1) + 0.07 * sin(_time * 14.7)
	_candle_light.light_energy = 3.0 * flicker
	# Near, the face is what counts, and the glow would wash it out.
	var camera := get_viewport().get_camera_3d()
	var away := camera.global_position.distance_to(to_global(CANDLE)) if camera != null else 0.0
	_halo.modulate.a = 0.9 * flicker * smoothstep(3.5, 8.0, away)
	for place: Place in places:
		if place.jolt <= 0.0:
			continue
		place.jolt = maxf(place.jolt - delta * 3.0, 0.0)
		var far := place.jolt * JOLTS[place.kind]
		var turn := Basis.from_euler(Vector3(sin(_time * 47.0), sin(_time * 31.0) * 0.5, sin(_time * 39.0)) * 0.03 * far)
		place.piece.transform = place.rest * Transform3D(turn, Vector3(0.0, 0.012 * far, 0.0))


func _lay_rope() -> void:
	_rope.mesh = _rope_mesh
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = Color("#A98269")
	hemp.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rope.material_override = hemp
	_rope.layers = RefugeCamp.LAYERS
	_rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rope)
	WorldView.cover_accent(_rope)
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
	# The same for who walks by circles: no farther out than the player's body stops.
	for along: float in [1.0, 2.2, 3.4]:
		solids.append(Vector3(0.0, along, 1.95))
	for along: float in [5.0, 6.2]:
		solids.append(Vector3(0.0, along, 1.4))


func _stop_at(piece: Node3D) -> void:
	var box := _box_of(piece)
	if box.end.y < LOW:
		return
	var placed := global_transform.affine_inverse() * piece.global_transform
	_block(box.size, placed * Transform3D(Basis.IDENTITY, box.get_center()))
	var middle := placed * box.get_center()
	solids.append(Vector3(middle.x, middle.z, maxf(box.size.x, box.size.z) * 0.5 * placed.basis.get_scale().x + 0.25))


func _place(piece: Node3D, holds: Array[String], kind: String, rng: RandomNumberGenerator) -> void:
	for index: int in range(holds.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var kept := holds[index]
		holds[index] = holds[other]
		holds[other] = kept
	var place := Place.new(holds, kind)
	place.piece = piece
	place.rest = piece.transform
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
