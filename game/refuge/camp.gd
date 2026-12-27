# The refuge's camp (card #97; docs/brainstorm.md, "O acampamento em 3D";
# docs/arquitetura.md, section 7): the 3D clearing built around the carriage
# where it stands at the refuge, which the player walks down into through the
# door. It shows only at the refuge and is gone, bodies and all, the moment
# the carriage sets out, as the stage swaps there without a ride.
# Everything the player reaches or sees around is 3D (decided by Matheus on
# 21/12): the ground with relief, the fence with rope and red rags, the broken
# cart, the barrels and crates, the tarp, the clothesline, the dead trees, and
# the Feira on its hill far off. Distance fades in the fog and the dark, never
# into a painting; only the sky is the stage's painting, all round (card #188),
# its red moon over the Feira. The inventory follows the refuge's near layer of card
# #127, which drew this same camp flat.
# The fire is the light of the camp: it flickers, casts the shadows and leaves
# the night dark past the fence. It and the moon light only what stands in the
# camp and the carriage's outside (LIT), so the cabin's walls, single sided,
# never let them in.
# The camp's root stands on the ground under the door's sill: the carriage's
# scene places it there, so a carriage with its door elsewhere moves one
# transform.
# The models come from tools/blender/camp.py; this script places them, lights
# them and gives them their collisions. Decoration only (docs/arquitetura.md,
# section 6): the scenery draws from its own fixed seed and touches no rule.
# A free log is a seat (game/carriage/posts.gd), used as the cabin's bench is.
# Whoever was recruited sits on another (card #133, game/refuge/fire_circle.gd).
# Left out on purpose: the choice of who goes, which is asked as the carriage
# sets out (game/map/who_goes.gd), the fire's sound, which needs a recording the two
# approve, and the lightning on the camp.
class_name RefugeCamp
extends Node3D

const Exterior := preload("res://game/carriage/carriage_exterior.gd")
const Stage := preload("res://game/stage/stage.gd")

## The render layer of what stands in the camp (layer 3): the fire and the moon
## light only it.
const CAMP_LAYER := 1 << 2
## What the camp's lights light: the camp and the carriage's outside, on its own
## layer (Exterior.SHELL_LAYER), never the cabin's inside.
const LIT := CAMP_LAYER | Exterior.SHELL_LAYER
## What the camp's meshes draw on: the world's layer, which the lantern lights,
## and the camp's.
const LAYERS := 1 | CAMP_LAYER
## The fixed seed of the scenery, so the camp looks the same in every run.
const SCENERY_SEED := 97
## Where the fire burns, from the foot of the door: five metres out, a little to
## the right, so the door frames it.
const FIRE := Vector3(0.5, 0.0, -5.5)
## The fire's crackle (card #138): its volume (3 dB is as loud as the engine lets a
## placed sound be), and within how many metres it is whole; from there it fades, so it is louder by the fire than from the cabin.
const FIRE_SOUND := preload("res://assets/audio/refuge/fire.wav")
const FIRE_VOLUME := 3.0
const FIRE_NEAR := 2.8
## How far the clearing reaches from the fire, flat, before the ground rises
## into the bank that closes it, and where the fence stands.
const CLEARING := 9.0
const FENCE := 10.5
## How wide the unseen wall across the road is.
const ROAD_WALL := 9.0
## The fence opens toward the road the carriage came in by, behind its front:
## this half angle, in radians, around the line from the fire through the
## carriage.
const GAP_HALF := deg_to_rad(16.0)
## The ground: this many one-metre cells a side, centred on the fire.
const GROUND_CELLS := 120
## The cabin's floor over the ground, the height of the door's sill: where the
## steps climb to.
const SILL := 0.9
## The steps down from the door: how many, and how deep each tread is.
const STEPS := 4
const TREAD := 0.32
## How far before the door the ramp under the treads reaches the cabin's floor.
## The floor's box goes 0.025 m past the door: a ramp that met it any farther in
## left its edge standing out, and it caught the body at some strides (card #224).
const SILL_GAP := 0.05
## Where the Feira stands on its hill, past the fog, off the carriage's right.
const FEIRA := Vector3(95.0, 6.0, -32.0)
## How far the sky hangs, and how far to the left of the Feira's hill the middle
## of its painting is, so the red moon stands by the tower.
const SKY_RADIUS := 150.0
const SKY_TURN := deg_to_rad(25.0)
## The camp's models (tools/blender/camp.py).
const FIRE_PIT := preload("res://assets/graphics/refuge/fire_pit.glb")
const LOGS: Array[PackedScene] = [preload("res://assets/graphics/refuge/log_seat_0.glb"), preload("res://assets/graphics/refuge/log_seat_1.glb")]
const FENCES: Array[PackedScene] = [preload("res://assets/graphics/refuge/fence_0.glb"), preload("res://assets/graphics/refuge/fence_1.glb"), preload("res://assets/graphics/refuge/fence_2.glb"), preload("res://assets/graphics/refuge/fence_3.glb")]
const CART := preload("res://assets/graphics/refuge/cart.glb")
const STALL := preload("res://assets/graphics/refuge/stall.glb")
const BARREL := preload("res://assets/graphics/refuge/barrel.glb")
const BARREL_BROKEN := preload("res://assets/graphics/refuge/barrel_broken.glb")
const CRATE := preload("res://assets/graphics/refuge/crate.glb")
const CRATE_OPEN := preload("res://assets/graphics/refuge/crate_open.glb")
const SACKS := preload("res://assets/graphics/refuge/sacks.glb")
const STUMP := preload("res://assets/graphics/refuge/stump.glb")
const DEBRIS := preload("res://assets/graphics/refuge/debris.glb")
const LAMP_POST := preload("res://assets/graphics/refuge/lamp_post.glb")
const BUNTING := preload("res://assets/graphics/refuge/bunting.glb")
const CLOTHESLINE := preload("res://assets/graphics/refuge/clothesline.glb")
const GRASS := preload("res://assets/graphics/refuge/grass.glb")
const STEPS_MODEL := preload("res://assets/graphics/refuge/steps.glb")
const FEIRA_MODEL := preload("res://assets/graphics/refuge/feira.glb")
const TREES: Array[PackedScene] = [preload("res://assets/graphics/refuge/tree_0.glb"), preload("res://assets/graphics/refuge/tree_1.glb"), preload("res://assets/graphics/refuge/tree_2.glb")]
const FAR_TREES: Array[PackedScene] = [preload("res://assets/graphics/refuge/tree_far_0.glb"), preload("res://assets/graphics/refuge/tree_far_1.glb"), preload("res://assets/graphics/refuge/tree_far_2.glb")]
## The lengths the fence and the string of flags are modelled at, which the
## camp stretches to where they end.
const FENCE_SPAN := 1.5
const FLAGS_SPAN := 6.0
## How far from the fire the logs lie, and where the eyes of whoever sits on one
## are: over the log, a little ahead of its middle, so the body gets up clear of
## it.
const SEAT_REACH := 2.3
# The logs share the far side of the fire: with more visitors each is cut shorter,
# down to a seat for one, and then they stand farther out.
const SEATS_FROM := -165.0
const SEATS_TO := -15.0
const LOG_LENGTH := 1.36
const LOG_DEPTH := 0.5
const LOG_SHORTEST := 0.72
const LOG_GAP := 0.06
const SEAT_EYES := Vector3(0.0, 0.9, -0.12)
const FEIRA_SIZE := 1.35
const GRASS_TUFTS := 1400
## Where the lamp posts stand: by the carriage's right, and at both ends of the
## clearing past the fire.
const LAMPS: Array[Vector3] = [Vector3(4.4, 0.0, -1.0), Vector3(-6.3, 0.0, -10.4), Vector3(5.2, 0.0, -11.2)]
## Palette tones (docs/guia-prompts-arte.md, "Paleta medida nas pranchas").
const WOOD_DARK := Color("#211511")
const PARCHMENT := Color("#A98269")
const RED := Color("#913326")
const RED_LIVE := Color("#BC4F3D")
const SKY_NIGHT := Color("#180F0C")
## The fire's light: its colour, reach and strength, and how much it wavers.
const FIRE_COLOR := Color(1.0, 0.56, 0.3)
const FIRE_RANGE := 18.0
const FIRE_ENERGY := 3.2
const FIRE_WAVER := 0.18

@export var stage: Node3D
@export var environment: WorldEnvironment
## What the player may see in front of the camp's reds: the cabin's walls, its
## door, what stands and hangs in it, and the hands and the lantern.
@export var cabin_walls: Array[Node3D] = []

var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _body: StaticBody3D
var _fire_light: OmniLight3D
var _time := 0.0
var _covers: Array[MeshInstance3D] = []
var _red_cloth := dyed()
var _at_refuge := false

## Who sits round the fire.
var circle := FireCircle.new()


func _ready() -> void:
	_noise.seed = SCENERY_SEED
	_noise.frequency = 0.06
	_rng.seed = SCENERY_SEED
	_body = StaticBody3D.new()
	_body.name = "Bodies"
	_body.collision_mask = 0
	add_child(_body)
	_build()
	_dress_environment()
	for part: Node3D in cabin_walls:
		for node: Node in meshes_of(part):
			_covers.append(WorldView.cover_accent(node as MeshInstance3D))
	Game.state_changed.connect(_refresh)
	if stage != null:
		stage.dressed.connect(_cover)
	_refresh()


func _process(delta: float) -> void:
	_time += delta
	# A steady waver of sums of sines: decoration that needs no generator.
	var waver := 0.5 * sin(_time * 9.1) + 0.3 * sin(_time * 15.7 + 1.3) + 0.2 * sin(_time * 4.3 + 0.7)
	_fire_light.light_energy = FIRE_ENERGY * (1.0 + FIRE_WAVER * waver)
	_fire_light.position = FIRE + Vector3(0.05 * sin(_time * 7.0), 0.9 + 0.04 * waver, 0.05 * cos(_time * 5.3))


## The height of the ground at this point of the camp, over the foot of the
## door: flat round the fire and under the carriage, rising into a bank past
## the clearing, and low along the road out through the fence's gap.
func height_at(x: float, z: float) -> float:
	var from_fire := Vector2(x - FIRE.x, z - FIRE.z).length()
	var lumpy := _noise.get_noise_2d(x, z)
	var bump := 0.05 * lumpy * smoothstep(2.0, 5.0, from_fire)
	# Under the carriage and the steps the ground stays level.
	if absf(x) < 2.4 and z > -2.0 and z < 9.0:
		bump = 0.0
	var rise := smoothstep(CLEARING + 1.5, CLEARING + 16.0, from_fire)
	var road := 1.0 - smoothstep(2.0, 4.5, absf(x)) if z > 0.0 else 0.0
	# The bank dips toward the Feira, so its hill shows over the rim.
	var toward := Vector2(FEIRA.x - FIRE.x, FEIRA.z - FIRE.z).normalized()
	var facing := Vector2(x - FIRE.x, z - FIRE.z).normalized().dot(toward)
	var dip := 1.0 - 0.85 * smoothstep(0.7, 0.95, facing)
	var bank := rise * (3.2 + 2.2 * _noise.get_noise_2d(x * 0.4, z * 0.4)) * (1.0 - 0.85 * road) * dip
	return bump + bank


# The camp's fog lives in the cabin's environment, turned on only at the refuge
# (_refresh): a depth fog that begins past the cabin's walls, and the
# volumetric fog of the volumes in _fog, which the fire lights.
func _dress_environment() -> void:
	if environment == null or environment.environment == null:
		return
	var env := environment.environment
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("#211511")
	env.fog_depth_begin = 18.0
	env.fog_depth_end = 130.0
	env.fog_depth_curve = 1.6
	env.fog_sky_affect = 0.0
	env.volumetric_fog_density = 0.0
	env.volumetric_fog_albedo = Color("#46322A")
	env.volumetric_fog_length = 70.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 0.3
	env.ssao_radius = 0.6
	env.ssao_intensity = 2.5
	env.ssr_max_steps = 48


func _refresh() -> void:
	var at := Game.rules != null and Game.rules.current_region() == &""
	if at == _at_refuge and is_node_ready() and visible == at:
		return
	_at_refuge = at
	visible = at
	# Disabled, the bodies leave the physics too, so nothing of the camp stands
	# in the way on the road.
	process_mode = Node.PROCESS_MODE_INHERIT if at else Node.PROCESS_MODE_DISABLED
	if stage != null:
		stage.visible = not at
	_cover()
	if environment != null and environment.environment != null:
		var env := environment.environment
		env.volumetric_fog_enabled = at
		env.fog_enabled = at
		# Contact shadows between the ground and what stands on it, and the fire
		# on the water: only the camp needs them.
		env.ssao_enabled = at
		env.ssr_enabled = at


# The covers stand only where there are reds outside,
# at the camp and on a road in 3D (card #184).
func _cover() -> void:
	var road_in_3d: bool = stage != null and stage.in_3d()
	for cover: MeshInstance3D in _covers:
		cover.visible = _at_refuge or road_in_3d


func _build() -> void:
	_ground()
	_steps()
	_fire()
	_seats()
	_fence()
	_things()
	_trees()
	_grass()
	_feira()
	_sky()
	_moon()
	_fog()
	_carriage_body()


func _ground() -> void:
	var half := GROUND_CELLS >> 1
	var side := GROUND_CELLS + 1
	var heights := PackedFloat32Array()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for row: int in range(-half, half + 1):
		for col: int in range(-half, half + 1):
			var x := FIRE.x + col
			var z := FIRE.z + row
			var height := height_at(x, z)
			heights.append(height)
			points.append(Vector3(x, height, z))
			normals.append(Vector3.UP)
	var corners := PackedInt32Array()
	for row: int in GROUND_CELLS:
		for col: int in GROUND_CELLS:
			var at := row * side + col
			corners.append_array([at, at + 1, at + side + 1, at, at + side + 1, at + side])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/refuge/camp_ground.gdshader")
	material.set_shader_parameter(&"earth", preload("res://assets/graphics/stage/feira/ground.png"))
	material.set_shader_parameter(&"noise", _soft_noise(3))
	material.set_shader_parameter(&"fire", Vector2(FIRE.x, FIRE.z))
	material.set_shader_parameter(&"clearing", CLEARING)
	var ground := _put(mesh, material, Vector3.ZERO)
	ground.name = "Ground"
	WorldView.cover_accent(ground)
	var shape := HeightMapShape3D.new()
	shape.map_width = side
	shape.map_depth = side
	shape.map_data = heights
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.position = Vector3(FIRE.x, 0.0, FIRE.z)
	_body.add_child(holder)


# A repeating cloud of noise for the shaders, from its own seed.
func _soft_noise(more: int) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = SCENERY_SEED + more
	noise.frequency = 0.035
	return ImageTexture.create_from_image(noise.get_seamless_image(128, 128))


func _steps() -> void:
	_model(STEPS_MODEL, Vector3.ZERO)
	# One ramp under the treads: a body climbs a slope, not a step.
	var run := TREAD * STEPS + 0.15
	var length := Vector2(run, SILL).length()
	_block(Vector3(0.8, 0.1, length), Vector3(0.0, SILL * 0.5 - 0.05, -run * 0.5 - SILL_GAP), Vector3(-atan2(SILL, run), 0.0, 0.0))


func _fire() -> void:
	_model(FIRE_PIT, FIRE)
	_block(Vector3(1.5, 0.5, 1.5), FIRE + Vector3(0.0, 0.25, 0.0))
	var noise := _soft_noise(5)
	# Three cards, the ones behind taller and slower: one alone is a picture of
	# a fire, and does not hide the logs it burns on.
	var cards: Array[Array] = [
		[Vector3(0.0, 0.0, -0.1), Vector2(0.8, 1.15), 0.85],
		[Vector3(-0.14, 0.0, 0.05), Vector2(0.55, 0.8), 1.15],
		[Vector3(0.15, 0.0, 0.1), Vector2(0.5, 0.66), 1.3],
	]
	for index: int in cards.size():
		var size: Vector2 = cards[index][1]
		var quad := QuadMesh.new()
		quad.size = size
		var material := ShaderMaterial.new()
		material.shader = preload("res://game/refuge/flames.gdshader")
		material.set_shader_parameter(&"noise", noise)
		material.set_shader_parameter(&"shift", 0.37 * index)
		material.set_shader_parameter(&"speed", cards[index][2])
		material.set_shader_parameter(&"blocks", size * 42.0)
		var at: Vector3 = cards[index][0]
		var flame := _put(quad, material, FIRE + at + Vector3(0.0, 0.12 + size.y * 0.5, 0.0))
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		WorldView.mark_accent(flame)
	_embers()
	_fire_light = OmniLight3D.new()
	_fire_light.name = "FireLight"
	_fire_light.light_color = FIRE_COLOR
	_fire_light.light_energy = FIRE_ENERGY
	_fire_light.omni_range = FIRE_RANGE
	_fire_light.omni_attenuation = 1.1
	_fire_light.shadow_enabled = true
	_fire_light.shadow_bias = 0.04
	_fire_light.light_volumetric_fog_energy = 2.0
	_fire_light.light_cull_mask = LIT
	_fire_light.position = FIRE + Vector3(0.0, 0.8, 0.0)
	add_child(_fire_light)
	# With the camp's process off on the road, the sound stops with it.
	var sound := AudioStreamPlayer3D.new()
	sound.name = "FireSound"
	sound.stream = FIRE_SOUND
	sound.bus = &"Exterior"
	sound.volume_db = FIRE_VOLUME
	sound.unit_size = FIRE_NEAR
	sound.autoplay = true
	sound.position = FIRE + Vector3(0.0, 0.4, 0.0)
	add_child(sound)


func _embers() -> void:
	var embers := CPUParticles3D.new()
	embers.name = "Embers"
	embers.amount = 34
	embers.lifetime = 3.0
	embers.position = FIRE + Vector3(0.0, 0.5, 0.0)
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 0.22
	embers.direction = Vector3.UP
	embers.spread = 18.0
	embers.gravity = Vector3(0.18, 0.35, 0.06)
	embers.initial_velocity_min = 0.4
	embers.initial_velocity_max = 1.1
	var spark := BoxMesh.new()
	spark.size = Vector3.ONE * 0.016
	spark.material = _glow(RED_LIVE)
	embers.mesh = spark
	embers.layers = LAYERS
	add_child(embers)
	WorldView.mark_accent(embers)


# A log to sit on for each one who may sit at the fire, on the far side from
# the carriage, so the door frames them behind the flames, and the player's
# own on the near side.
func _seats() -> void:
	var count := maxi(Game.content.visitors().size() if Game.content != null else 4, 1)
	var step := deg_to_rad(SEATS_TO - SEATS_FROM) / count
	# Each log's share of the ring at its inner edge, where the neighbours meet,
	# for each metre from the fire. One alone has it all.
	var share := 2.0 * tan(minf(step, PI * 0.5) * 0.5)
	var inner := maxf(SEAT_REACH - LOG_DEPTH * 0.5, (LOG_LENGTH * LOG_SHORTEST + LOG_GAP) / share)
	var length := minf(1.0, (share * inner - LOG_GAP) / LOG_LENGTH)
	var reach := inner + LOG_DEPTH * 0.5
	for index: int in count:
		_seat_log(deg_to_rad(SEATS_FROM) + step * (index + 0.5), index, reach, length)
	_seat_log(deg_to_rad(125.0), count)
	# The log at 125 degrees stays the player's. The others go from the one that
	# faces the door out to the sides, so whoever is alone is seen from it.
	circle.name = "FireCircle"
	circle.seats.assign(find_children("LogSeat*", "Area3D", true, false).slice(0, count))
	circle.seats.sort_custom(func(a: Area3D, b: Area3D) -> bool: return a.position.z < b.position.z)
	add_child(circle)


func _seat_log(angle: float, index: int, reach := SEAT_REACH, length := 1.0) -> void:
	var at := FIRE + Vector3(cos(angle), 0.0, sin(angle)) * reach
	var turn := -angle + PI * 0.5
	_model(LOGS[index % LOGS.size()], at, turn).scale.x = length
	_block(Vector3(1.3 * length, 0.4, 0.42), at + Vector3(0.0, 0.2, 0.0), Vector3(0.0, turn, 0.0))
	var seat := Area3D.new()
	seat.name = "LogSeat%d" % index
	seat.position = at
	seat.rotation.y = turn
	seat.collision_layer = CabinWalker.USABLE
	seat.collision_mask = 0
	seat.monitoring = false
	seat.monitorable = false
	seat.set_meta(&"use", CabinPosts.LOG_SEAT)
	var box := BoxShape3D.new()
	# Over the log all round: the sight meets the seat before the log's body.
	box.size = Vector3(LOG_LENGTH * length, 0.5, LOG_DEPTH)
	var pick := CollisionShape3D.new()
	pick.name = "Pick"
	pick.shape = box
	pick.position.y = 0.25
	seat.add_child(pick)
	var spot := Marker3D.new()
	spot.name = "Spot"
	spot.position = SEAT_EYES
	seat.add_child(spot)
	add_child(seat)


func _fence() -> void:
	var gap_angle := atan2(6.0 - FIRE.z, 0.0 - FIRE.x)
	var posts: Array[Vector3] = []
	var steps := 44
	for index: int in steps:
		var angle := TAU * index / steps
		if absf(angle_difference(angle, gap_angle)) < GAP_HALF:
			posts.append(Vector3.INF)
			continue
		var radius := FENCE + 0.9 * _noise.get_noise_1d(index * 7.0)
		var x := FIRE.x + cos(angle) * radius
		var z := FIRE.z + sin(angle) * radius
		posts.append(Vector3(x, height_at(x, z), z))
	var ends: Array[Vector3] = []
	for index: int in posts.size():
		var post := posts[index]
		var next := posts[(index + 1) % posts.size()]
		if (post == Vector3.INF) != (next == Vector3.INF):
			ends.append(post if next == Vector3.INF else next)
		if post == Vector3.INF or next == Vector3.INF:
			continue
		var span := next - post
		var yaw := atan2(-span.z, span.x)
		# Whole, broken and with rags by a fixed round, never two broken in a row.
		var stretch := _model(FENCES[[0, 2, 3, 2, 1, 2, 3, 2][index % 8]], post, yaw)
		stretch.scale = Vector3(span.length() / FENCE_SPAN, _rng.randf_range(0.92, 1.1), 1.0)
		_block(Vector3(span.length(), 1.6, 0.15), (post + next) * 0.5 + Vector3(0.0, 0.7, 0.0), Vector3(0.0, yaw, 0.0))
	# Past the gap the road runs on into the fog: a wall there, out of the
	# fire's reach, holds the player in the camp.
	var road_end := Vector3(0.0, 0.0, FIRE.z + FENCE + 4.0)
	_block(Vector3(ROAD_WALL, 4.0, 0.3), road_end + Vector3(0.0, height_at(road_end.x, road_end.z) + 1.5, 0.0))
	# And one on each side, from the fence's end to it: past them the player would
	# walk off the ground's edge.
	for end: Vector3 in ends:
		var corner := road_end + Vector3(signf(end.x) * ROAD_WALL * 0.5, 0.0, 0.0)
		var side := corner - Vector3(end.x, 0.0, end.z)
		_block(Vector3(side.length() + 0.4, 5.0, 0.3), (corner + Vector3(end.x, 0.0, end.z)) * 0.5 + Vector3(0.0, 1.5, 0.0), Vector3(0.0, atan2(-side.z, side.x), 0.0))


# What stands and lies in the clearing: the broken cart by the steps, the
# merchant's stall behind the fire, on the left of the door's view, and the
# clothesline on its right. Toward the Feira nothing tall stands.
func _things() -> void:
	_solid(CART, Vector3(-4.9, 0.0, -2.4), 0.5, Vector3(1.9, 1.3, 2.4))
	_solid(STALL, Vector3(-4.3, 0.0, -9.0), atan2(FIRE.x + 4.3, FIRE.z + 9.0), Vector3(2.7, 2.2, 1.7))
	_solid(BARREL, Vector3(-2.35, 0.0, -10.0), 0.4, Vector3(0.66, 0.9, 0.66))
	_solid(BARREL, Vector3(3.1, 0.0, -1.9), 2.0, Vector3(0.66, 0.9, 0.66))
	_solid(BARREL_BROKEN, Vector3(4.1, 0.0, -2.6), -2.2, Vector3(0.7, 0.66, 0.9))
	_solid(CRATE, Vector3(-6.4, 0.0, -7.0), 0.5, Vector3(0.62, 0.6, 0.62))
	_solid(CRATE, Vector3(-6.8, 0.0, -6.2), 1.3, Vector3(0.62, 0.6, 0.62))
	_model(CRATE, Vector3(-6.55, 0.6, -6.65), 0.15)
	_solid(CRATE_OPEN, Vector3(2.75, 0.0, -10.6), -0.5, Vector3(0.8, 0.45, 0.55))
	_solid(SACKS, Vector3(3.8, 0.0, -10.2), 0.8, Vector3(1.0, 0.6, 0.8))
	_solid(STUMP, Vector3(5.6, 0.0, -5.9), 0.7, Vector3(0.55, 0.42, 0.55))
	_model(DEBRIS, Vector3(-2.3, 0.0, -2.9), 0.4)
	_model(DEBRIS, Vector3(6.6, 0.0, -8.3), 2.6)
	var line := Vector3(4.0, 0.0, -13.1)
	_model(CLOTHESLINE, line + Vector3(0.0, height_at(line.x, line.z), 0.0), -0.55)
	var hung: Array[Vector3] = []
	# None across the view of the Feira.
	for lamp: Vector3 in LAMPS:
		hung.append(_lamp(lamp))
	_flags(hung[1], hung[2])


# A lamp post, its arm turned to the fire: the second light of the camp, on its
# edges, so the fence and the clutter are made out where the dark begins.
# Answers where a string of flags is tied to it.
func _lamp(at: Vector3) -> Vector3:
	var ground := Vector3(at.x, height_at(at.x, at.z), at.z)
	var turn := atan2(-(FIRE.z - at.z), FIRE.x - at.x)
	_solid(LAMP_POST, ground, turn, Vector3(0.2, 2.6, 0.2))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.32)
	light.light_energy = 3.0
	light.omni_range = 8.5
	light.omni_attenuation = 1.3
	light.light_volumetric_fog_energy = 2.0
	light.light_cull_mask = LIT
	light.position = ground + Vector3(0.55, 2.0, 0.0).rotated(Vector3.UP, turn)
	add_child(light)
	return ground + Vector3(0.0, 2.5, 0.0)


func _flags(from: Vector3, to: Vector3) -> void:
	var string := _model(BUNTING, from)
	var ahead := to - from
	string.basis = Basis.looking_at(ahead, Vector3.UP) * Basis(Vector3.UP, PI * 0.5)
	string.scale = Vector3(ahead.length() / FLAGS_SPAN, 1.0, 1.0)


func _trees() -> void:
	for at: Vector3 in [Vector3(-7.4, 0.0, -10.6), Vector3(8.4, 0.0, -1.6), Vector3(-8.4, 0.0, -4.6)]:
		_tree(at, 1.0, true)
	var toward := atan2(FEIRA.z - FIRE.z, FEIRA.x - FIRE.x)
	var placed := 0
	while placed < 80:
		var angle := _rng.randf_range(0.0, TAU)
		# More of them near: they close the clearing in.
		var radius := lerpf(FENCE + 1.8, 50.0, pow(_rng.randf(), 1.5))
		var at := FIRE + Vector3(cos(angle), 0.0, sin(angle)) * radius
		# The road stays open, and so does the view to the Feira.
		if at.z > 0.0 and absf(at.x) < 4.0:
			continue
		if absf(angle_difference(angle, toward)) < deg_to_rad(17.0):
			continue
		_tree(at, _rng.randf_range(0.8, 1.35), radius < FENCE + 7.0)
		placed += 1


func _tree(at: Vector3, size: float, near: bool) -> void:
	var ground := Vector3(at.x, height_at(at.x, at.z) - 0.05, at.z)
	var kinds := TREES if near else FAR_TREES
	var tree := _model(kinds[_rng.randi() % kinds.size()], ground, _rng.randf_range(0.0, TAU))
	tree.scale = Vector3.ONE * size
	if near:
		_block(Vector3(0.45, 3.0, 0.45), ground + Vector3(0.0, 1.5, 0.0))
	else:
		_no_shadow(tree)


# Dead grass, thick along the fence and past it, thin where people walk.
func _grass() -> void:
	var scene := GRASS.instantiate()
	var tuft := meshes_of(scene)[0] as MeshInstance3D
	var spots: Array[Transform3D] = []
	while spots.size() < GRASS_TUFTS:
		var angle := _rng.randf_range(0.0, TAU)
		var radius := 4.5 + 16.0 * sqrt(_rng.randf())
		if radius < FENCE - 1.5 and _rng.randf() > pow(radius / FENCE, 5.0):
			continue
		var x := FIRE.x + cos(angle) * radius
		var z := FIRE.z + sin(angle) * radius
		if absf(x) < 2.1 and z > -2.0:
			continue
		var size := _rng.randf_range(0.6, 1.5)
		var turned := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(size, size * _rng.randf_range(0.7, 1.2), size))
		spots.append(Transform3D(turned, Vector3(x, height_at(x, z), z)))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = tuft.mesh
	many.instance_count = spots.size()
	for index: int in spots.size():
		many.set_instance_transform(index, spots[index])
	var holder := MultiMeshInstance3D.new()
	holder.name = "Grass"
	holder.multimesh = many
	holder.layers = LAYERS
	holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(holder)
	# The same tufts again for the accent mask, as WorldView.cover_accent does a
	# single mesh.
	var cover := MultiMeshInstance3D.new()
	cover.name = "GrassAccentCover"
	cover.multimesh = many
	cover.layers = WorldView.ACCENT_LAYER
	cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cover.material_override = WorldView.cover_material()
	add_child(cover)
	scene.free()


# The Feira on its hill, as the refuge's far layer drew it, with a few lights
# still burning. It faces the camp.
func _feira() -> void:
	var holder := Node3D.new()
	holder.name = "Feira"
	holder.position = FEIRA
	holder.rotation.y = atan2(FIRE.x - FEIRA.x, FIRE.z - FEIRA.z)
	add_child(holder)
	var hill := SphereMesh.new()
	hill.radius = 40.0
	hill.height = 28.0
	hill.radial_segments = 32
	hill.rings = 12
	# Narrower than its distance: wider, the hill swallowed the camp.
	var mound := _put(hill, _plain(WOOD_DARK), Vector3(0.0, -4.0, -6.0), Vector3.ZERO, holder)
	mound.scale = Vector3(1.5, 1.0, 0.8)
	WorldView.cover_accent(mound)
	# On the crest, and larger than life: at its true size, 90 m off, the wheel
	# was thirty pixels.
	var top := 9.6
	var fair := _model(FEIRA_MODEL, Vector3(0.0, top, -4.0), 0.0, holder)
	fair.scale = Vector3.ONE * FEIRA_SIZE
	_no_shadow(fair)
	var lights: Array[Vector3] = [Vector3(-21.5, 1.2, 2.5), Vector3(-12.0, 1.6, 2.5), Vector3(-2.6, 0.9, 4.6), Vector3(9.5, 1.4, 1.0), Vector3(17.8, 1.4, 2.4), Vector3(24.5, 2.9, 3.2), Vector3(-29.0, 2.4, 3.8), Vector3(5.0, 7.4, 1.2)]
	# The middle of what each one lights, along the fair: it goes down the round
	# hill as that does (tools/blender/camp.py, feira: crest and settle).
	var lit: Array[float] = [-22.0, -13.0, -2.6, 9.5, 17.5, 24.0, -32.5, 5.0]
	for index: int in lights.size():
		var glass := BoxMesh.new()
		glass.size = Vector3(0.55, 0.7, 0.2)
		var red := index % 3 != 0
		var at := Vector3(0.0, top, -4.0) + lights[index] * FEIRA_SIZE
		at.y += minf(14.0 * sqrt(1.0 - pow(lit[index] * FEIRA_SIZE / 60.0, 2.0)) - 13.6, 0.0)
		var placed := _put(glass, _glow(RED_LIVE if red else PARCHMENT), at, Vector3.ZERO, holder)
		if red:
			WorldView.mark_accent(placed)


# The same sky as the road's (game/stage/stage.gd), turned so its red moon rises
# over the Feira. With no stage in the catalog, the night alone.
func _sky() -> void:
	var def: StageDef = Game.content.refuge_stage() if Game.content != null else null
	if def == null or def.sky == null:
		var dome := SphereMesh.new()
		dome.radius = SKY_RADIUS
		dome.height = SKY_RADIUS * 2.0
		dome.flip_faces = true
		var night := _glow(SKY_NIGHT)
		night.disable_fog = true
		_put(dome, night, FIRE).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	var sky := Stage.sky_dome(def, SKY_RADIUS, SKY_NIGHT)
	sky.name = "Sky"
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# No fog on the road's end to go into here: only its lowest edge darkens.
	(sky.material_override as ShaderMaterial).set_shader_parameter(&"haze", Vector2(0.0, 0.08))
	sky.position = FIRE
	sky.rotation.y = SKY_TURN - atan2(FEIRA.z - FIRE.z, FEIRA.x - FIRE.x)
	add_child(sky)
	WorldView.mark_accent(sky)


# The moon's own light, faint and reddish, from where the painting puts it: it
# only outlines what stands in the camp.
func _moon() -> void:
	var moon := DirectionalLight3D.new()
	moon.name = "Moonlight"
	moon.light_color = Color(0.8, 0.55, 0.5)
	moon.light_energy = 0.8
	moon.light_cull_mask = LIT
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 40.0
	var facing := atan2(FEIRA.z - FIRE.z, FEIRA.x - FIRE.x)
	moon.position = FIRE
	add_child(moon)
	moon.look_at(FIRE - Vector3(cos(facing), 0.35, sin(facing)), Vector3.UP)
	# What the clouds give back, from the other side: without it, whoever looks
	# away from the moon sees only black past the fire.
	var clouds := DirectionalLight3D.new()
	clouds.name = "CloudLight"
	clouds.light_color = Color(0.75, 0.62, 0.56)
	clouds.light_energy = 0.22
	clouds.light_cull_mask = LIT
	clouds.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	clouds.position = FIRE
	add_child(clouds)
	clouds.look_at(FIRE + Vector3(cos(facing), -1.1, sin(facing) + 0.4), Vector3.UP)


# A fog over the camp that thickens away from the fire, and none in the cabin.
func _fog() -> void:
	var outside := FogVolume.new()
	outside.name = "Fog"
	outside.size = Vector3(160.0, 120.0, 160.0)
	outside.position = FIRE + Vector3(0.0, 50.0, 0.0)
	var fog := FogMaterial.new()
	fog.density = 0.045
	fog.albedo = Color("#46322A")
	# The fog thins with height, so the box has no top to show.
	fog.height_falloff = 0.15
	outside.material = fog
	add_child(outside)
	var near_fire := FogVolume.new()
	near_fire.name = "ClearAtFire"
	near_fire.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	near_fire.size = Vector3(12.0, 6.0, 12.0)
	near_fire.position = FIRE + Vector3(0.0, 1.0, 0.0)
	var clear := FogMaterial.new()
	clear.density = -0.02
	near_fire.material = clear
	add_child(near_fire)
	var cabin := FogVolume.new()
	cabin.name = "NoFogInCabin"
	cabin.size = Vector3(2.6, 2.2, 5.0)
	cabin.position = Vector3(0.0, SILL + 1.0, 2.425)
	var none := FogMaterial.new()
	none.density = -1.0
	cabin.material = none
	add_child(cabin)


# The carriage itself is the cabin's (game/carriage/carriage_exterior.gd, card
# #128); here is only what stops the player at its wheels and its shafts.
func _carriage_body() -> void:
	# What the lit ground gives back to the carriage: alone, the fire's own light
	# leaves the largest thing in the camp as dark as the trees.
	for at: Vector3 in [Vector3(-2.6, 1.6, -2.6), Vector3(3.6, 1.6, 0.6)]:
		var bounce := OmniLight3D.new()
		bounce.light_color = FIRE_COLOR
		bounce.light_energy = 1.5
		bounce.omni_range = 7.0
		bounce.light_specular = 0.0
		bounce.light_volumetric_fog_energy = 0.0
		bounce.light_cull_mask = Exterior.SHELL_LAYER
		bounce.position = at
		add_child(bounce)
	# Behind the sill and under the floor: past either, it is a kerb at the top
	# of the steps, and the player could go down but never back up.
	_block(Vector3(3.5, 0.8, 5.9), Vector3(0.0, 0.4, 3.02))
	_block(Vector3(2.4, 1.2, 2.7), Vector3(0.0, 0.6, 7.3))


# A model of the camp in its place. What it names red_ (tools/blender/camp.py)
# gets its red here, with the mark that lets it through the final shader.
func _model(scene: PackedScene, at: Vector3, turn: float = 0.0, parent: Node3D = null) -> Node3D:
	var placed: Node3D = scene.instantiate()
	placed.position = at
	placed.rotation.y = turn
	for node: Node in meshes_of(placed):
		var mesh := node as MeshInstance3D
		mesh.layers = LAYERS
		if mesh.name.begins_with("red_"):
			mesh.material_override = _glow(RED_LIVE) if scene == LAMP_POST else _red_cloth
	(parent if parent != null else self).add_child(placed)
	for node: Node in meshes_of(placed):
		if node.name.begins_with("red_"):
			WorldView.mark_accent(node)
		else:
			# Everything plain, thin or not: what does not cover, the red behind it
			# shows through like an x-ray.
			WorldView.cover_accent(node as MeshInstance3D)
	return placed


# A model the player cannot walk through: a box of this size round it.
func _solid(scene: PackedScene, at: Vector3, turn: float, size: Vector3) -> void:
	_model(scene, at, turn)
	_block(size, at + Vector3(0.0, size.y * 0.5, 0.0), Vector3(0.0, turn, 0.0))


## Every mesh of a model, itself included when it is one.
static func meshes_of(of: Node) -> Array[Node]:
	var found := of.find_children("*", "MeshInstance3D", true, false)
	if of is MeshInstance3D:
		found.append(of)
	return found


func _no_shadow(of: Node3D) -> void:
	for node: Node in meshes_of(of):
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _plain(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return material


# A colour that shines by itself.
func _glow(color: Color) -> StandardMaterial3D:
	var material := _plain(color)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


static func dyed() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = preload("res://assets/graphics/refuge/surface_cloth.png")
	# The surface darkens to 0.4 on average (tools/art_pipeline/surface.py).
	material.albedo_color = Color(RED.r * 1.5, RED.g * 1.4, RED.b * 1.4)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	return material


func _put(mesh: Mesh, material: Material, at: Vector3, angles: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var placed := MeshInstance3D.new()
	placed.mesh = mesh
	if material != null:
		placed.material_override = material
	placed.position = at
	placed.rotation = angles
	placed.layers = LAYERS
	(parent if parent != null else self).add_child(placed)
	return placed


func _block(size: Vector3, at: Vector3, angles: Vector3 = Vector3.ZERO) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.position = at
	holder.rotation = angles
	_body.add_child(holder)
