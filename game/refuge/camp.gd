# The refuge's camp (card #97; docs/brainstorm.md, "O acampamento em 3D";
# docs/arquitetura.md, section 7): the 3D clearing built around the carriage
# where it stands at the refuge, which the player walks down into through the
# door. It shows only at the refuge and is gone, bodies and all, the moment
# the carriage sets out, as the stage swaps there without a ride.
# Everything the player reaches or sees around is 3D (decided by Matheus on
# 21/12): the ground with relief, the fence with rope and red rags, the broken
# cart, the barrels and crates, the tarp, the clothesline, the dead trees, and
# the Feira on its hill far off. Distance fades in the fog and the dark, never
# into a painting; only the sky is the stage's painting, hung over the Feira
# with its red moon. The inventory follows the refuge's near layer of card
# #127, which drew this same camp flat.
# The fire is the light of the camp: it flickers, casts the shadows and leaves
# the night dark past the fence. It and the moon light only what stands in the
# camp (CAMP_LAYER), so the cabin's walls, single sided, never let them in.
# The camp's root stands on the ground under the door's sill: the carriage's
# scene places it there, so a carriage with its door elsewhere moves one
# transform (Leonardo is modelling a new carriage, 21/12).
# This is the blockout (docs/brainstorm.md, "Como a arte chega"): plain
# shapes in palette tones, to approve the composition in screenshots before
# the final models. Decoration only (docs/arquitetura.md, section 6): the
# scenery draws from its own fixed seed and touches no rule.
# Left out on purpose: the recruits at the fire and the choice of who goes
# (a later commit of the card), the fire's sound, the lightning on the camp,
# and the carriage's real outside, which is a provisional shell until the new
# model arrives.
class_name RefugeCamp
extends Node3D

## The render layer of what stands in the camp (layer 3): the fire and the moon
## light only it.
const CAMP_LAYER := 1 << 2
## What the camp's meshes draw on: the world's layer, which the lantern lights,
## and the camp's.
const LAYERS := 1 | CAMP_LAYER
## The fixed seed of the scenery, so the camp looks the same in every run.
const SCENERY_SEED := 97
## Where the fire burns, from the foot of the door: five metres out, a little to
## the right, so the door frames it.
const FIRE := Vector3(0.5, 0.0, -5.5)
## How far the clearing reaches from the fire, flat, before the ground rises
## into the bank that closes it, and where the fence stands.
const CLEARING := 9.0
const FENCE := 10.5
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
## Where the Feira stands on its hill, past the fog, off the carriage's right.
const FEIRA := Vector3(95.0, 4.0, -32.0)
## How far the sky hangs, and how wide an arc of it the painting covers.
const SKY_RADIUS := 150.0
const SKY_ARC := deg_to_rad(150.0)
## Palette tones (docs/guia-prompts-arte.md, "Paleta medida nas pranchas").
const BLACK := Color("#110B08")
const WOOD_DARK := Color("#211511")
const WOOD := Color("#2D1914")
const WOOD_LIGHT := Color("#46322A")
const EARTH := Color("#362720")
const CLOTH := Color("#6F5244")
const PARCHMENT := Color("#A98269")
const RED := Color("#913326")
const RED_LIVE := Color("#BC4F3D")
const FLAME := Color("#BC4F3D")
const EMBER := Color("#8C6954")
const SKY_NIGHT := Color("#180F0C")
## The fire's light: its colour, reach and strength, and how much it wavers.
const FIRE_COLOR := Color(1.0, 0.56, 0.3)
const FIRE_RANGE := 15.0
const FIRE_ENERGY := 3.2
const FIRE_WAVER := 0.18

@export var stage: Node3D
@export var environment: WorldEnvironment

var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _body: StaticBody3D
var _fire_light: OmniLight3D
var _flames: Array[MeshInstance3D] = []
var _time := 0.0
var _at_refuge := false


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
	Game.state_changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	_time += delta
	# A steady waver of sums of sines: decoration that needs no generator.
	var waver := 0.5 * sin(_time * 9.1) + 0.3 * sin(_time * 15.7 + 1.3) + 0.2 * sin(_time * 4.3 + 0.7)
	_fire_light.light_energy = FIRE_ENERGY * (1.0 + FIRE_WAVER * waver)
	_fire_light.position = FIRE + Vector3(0.05 * sin(_time * 7.0), 0.9 + 0.04 * waver, 0.05 * cos(_time * 5.3))
	for index: int in _flames.size():
		var flame := _flames[index]
		var beat := sin(_time * (8.0 + index * 2.3) + index)
		flame.scale = Vector3(1.0 + 0.08 * beat, 1.0 + 0.22 * beat, 1.0 + 0.08 * beat)


## Whether the camp stands now: at the refuge, and only there.
func standing() -> bool:
	return _at_refuge


## The height of the ground at this point of the camp, over the foot of the
## door: flat round the fire and under the carriage, rising into a bank past
## the clearing, and low along the road out through the fence's gap.
func height_at(x: float, z: float) -> float:
	var from_fire := Vector2(x - FIRE.x, z - FIRE.z).length()
	var lumpy := _noise.get_noise_2d(x, z)
	var bump := 0.05 * lumpy * smoothstep(2.0, 5.0, from_fire)
	# Under the carriage and the steps the ground stays level.
	if absf(x) < 1.8 and z > -2.0 and z < 4.0:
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
	if environment != null and environment.environment != null:
		var env := environment.environment
		env.volumetric_fog_enabled = at
		env.fog_enabled = at


func _build() -> void:
	_ground()
	_steps()
	_fire()
	_seats()
	_fence()
	_cart()
	_clutter()
	_tarp()
	_clothesline()
	_lanterns()
	_trees()
	_feira()
	_sky()
	_moon()
	_fog()
	_carriage_shell()


func _ground() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := GROUND_CELLS >> 1
	var heights := PackedFloat32Array()
	for row: int in range(-half, half + 1):
		for col: int in range(-half, half + 1):
			heights.append(height_at(FIRE.x + col, FIRE.z + row))
	var side := GROUND_CELLS + 1
	for row: int in GROUND_CELLS:
		for col: int in GROUND_CELLS:
			var corners: Array[Vector2i] = [Vector2i(col, row), Vector2i(col + 1, row), Vector2i(col + 1, row + 1), Vector2i(col, row + 1)]
			var points: Array[Vector3] = []
			for corner: Vector2i in corners:
				var x := FIRE.x + corner.x - half
				var z := FIRE.z + corner.y - half
				points.append(Vector3(x, heights[corner.y * side + corner.x], z))
			for index: int in [0, 1, 2, 0, 2, 3]:
				var point := points[index]
				tool.set_color(_earth_tone(point.x, point.z))
				tool.set_uv(Vector2(point.x, point.z) * 0.12)
				tool.add_vertex(point)
	tool.generate_normals()
	var mesh := tool.commit()
	var material := _material(Color.WHITE, 1.0)
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = load("res://assets/graphics/stage/feira/ground.png")
	material.uv1_scale = Vector3.ONE
	var ground := _put(mesh, material, Vector3.ZERO)
	ground.name = "Ground"
	var shape := HeightMapShape3D.new()
	shape.map_width = side
	shape.map_depth = side
	shape.map_data = heights
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.position = Vector3(FIRE.x, 0.0, FIRE.z)
	_body.add_child(holder)


# Packed earth round the fire, mud along the road and under the carriage's
# wheels, and darker, grown ground past the clearing.
func _earth_tone(x: float, z: float) -> Color:
	var from_fire := Vector2(x - FIRE.x, z - FIRE.z).length()
	var packed := EARTH.lerp(WOOD_LIGHT, 0.35)
	var grown := WOOD_DARK
	var tone := packed.lerp(grown, smoothstep(CLEARING - 2.0, CLEARING + 4.0, from_fire))
	if z > -1.5 and absf(x) < 2.6:
		tone = tone.lerp(BLACK, 0.45 * (1.0 - smoothstep(1.6, 2.6, absf(x))))
	var ash := 1.0 - smoothstep(0.6, 1.6, from_fire)
	return tone.lerp(BLACK, ash * 0.7) * 2.2


func _steps() -> void:
	var rise := SILL / STEPS
	for index: int in STEPS:
		var top := SILL - rise * (index + 1)
		if top <= 0.01:
			top = 0.04
		var tread := BoxMesh.new()
		tread.size = Vector3(0.8, 0.06, TREAD + 0.04)
		_put(tread, _material(WOOD_LIGHT), Vector3(0.0, top, -TREAD * (index + 0.5)))
	for x: float in [-0.42, 0.42]:
		var stringer := BoxMesh.new()
		stringer.size = Vector3(0.06, 0.18, TREAD * STEPS * 1.45)
		_put(stringer, _material(WOOD_DARK), Vector3(x, SILL * 0.5, -TREAD * STEPS * 0.5), Vector3(-atan2(SILL, TREAD * STEPS), 0.0, 0.0))
	# One ramp under the treads: a body climbs a slope, not a step.
	var run := TREAD * STEPS + 0.15
	var length := Vector2(run, SILL).length()
	_block(Vector3(0.8, 0.1, length), Vector3(0.0, SILL * 0.5 - 0.05, -run * 0.5), Vector3(-atan2(SILL, run), 0.0, 0.0))


func _fire() -> void:
	for index: int in 10:
		var angle := TAU * index / 10.0 + _rng.randf_range(-0.1, 0.1)
		var stone := SphereMesh.new()
		var size := _rng.randf_range(0.14, 0.22)
		stone.radius = size
		stone.height = size * 1.3
		stone.radial_segments = 6
		stone.rings = 3
		_put(stone, _material(Color("#563C31")), FIRE + Vector3(cos(angle), 0.06, sin(angle)) * Vector3(0.62, 1.0, 0.62))
	_block(Vector3(1.4, 0.3, 1.4), FIRE + Vector3(0.0, 0.15, 0.0))
	for index: int in 4:
		var wood := CylinderMesh.new()
		wood.top_radius = 0.06
		wood.bottom_radius = 0.07
		wood.height = 0.9
		wood.radial_segments = 6
		var yaw := PI * index / 4.0
		_put(wood, _material(BLACK), FIRE + Vector3(0.0, 0.18, 0.0), Vector3(deg_to_rad(68.0), yaw, 0.0))
	for index: int in 4:
		var flame := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.22 - index * 0.035
		cone.height = 0.75 - index * 0.1
		cone.radial_segments = 7
		flame.mesh = cone
		var material := _material(FLAME if index % 2 == 0 else Color("#8C6954"), 1.0)
		material.emission_enabled = true
		material.emission = FLAME if index % 2 == 0 else EMBER
		material.emission_energy_multiplier = 2.0
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flame.material_override = material
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.layers = LAYERS
		var off := Vector3(cos(index * 2.1), 0.0, sin(index * 2.1)) * 0.12 * float(index > 0)
		flame.position = FIRE + off + Vector3(0.0, 0.2 + cone.height * 0.5, 0.0)
		add_child(flame)
		if index % 2 == 0:
			WorldView.mark_accent(flame)
		_flames.append(flame)
	var embers := CPUParticles3D.new()
	embers.name = "Embers"
	embers.amount = 24
	embers.lifetime = 2.2
	embers.position = FIRE + Vector3(0.0, 0.4, 0.0)
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 0.25
	embers.direction = Vector3.UP
	embers.spread = 20.0
	embers.gravity = Vector3(0.15, 0.6, 0.0)
	embers.initial_velocity_min = 0.4
	embers.initial_velocity_max = 0.9
	var spark := SphereMesh.new()
	spark.radius = 0.012
	spark.height = 0.024
	spark.radial_segments = 4
	spark.rings = 2
	var spark_material := _material(RED_LIVE, 1.0)
	spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.material = spark_material
	embers.mesh = spark
	embers.layers = LAYERS
	add_child(embers)
	WorldView.mark_accent(embers)
	_fire_light = OmniLight3D.new()
	_fire_light.name = "FireLight"
	_fire_light.light_color = FIRE_COLOR
	_fire_light.light_energy = FIRE_ENERGY
	_fire_light.omni_range = FIRE_RANGE
	_fire_light.omni_attenuation = 1.4
	_fire_light.shadow_enabled = true
	_fire_light.light_volumetric_fog_energy = 2.5
	_fire_light.light_cull_mask = CAMP_LAYER
	_fire_light.position = FIRE + Vector3(0.0, 0.9, 0.0)
	add_child(_fire_light)


# A log to sit on for each one who may sit at the fire, on the far side from
# the carriage, so the door frames them behind the flames, and the player's
# own on the near side.
func _seats() -> void:
	var count := maxi(Game.content.visitors().size() if Game.content != null else 4, 1)
	for index: int in count:
		var angle := lerpf(deg_to_rad(-160.0), deg_to_rad(-20.0), (index + 0.5) / count)
		_seat_log(angle, "Seat%d" % index)
	_seat_log(deg_to_rad(80.0), "PlayerSeat")


func _seat_log(angle: float, seat_name: String) -> void:
	var at := FIRE + Vector3(cos(angle), 0.0, sin(angle)) * 2.0
	var wood := CylinderMesh.new()
	wood.top_radius = 0.17
	wood.bottom_radius = 0.19
	wood.height = 1.1
	wood.radial_segments = 8
	var placed := _put(wood, _material(WOOD), at + Vector3(0.0, 0.17, 0.0), Vector3(0.0, -angle + PI * 0.5, PI * 0.5))
	placed.name = seat_name
	_block(Vector3(1.1, 0.34, 0.36), at + Vector3(0.0, 0.17, 0.0), Vector3(0.0, -angle + PI * 0.5, 0.0))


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
	for index: int in posts.size():
		var post := posts[index]
		if post == Vector3.INF:
			continue
		var height := _rng.randf_range(1.0, 1.35)
		var box := BoxMesh.new()
		box.size = Vector3(0.1, height, 0.1)
		var lean := Vector3(_rng.randf_range(-0.14, 0.14), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.14, 0.14))
		_put(box, _material(WOOD), post + Vector3(0.0, height * 0.5 - 0.1, 0.0), lean)
		var next := posts[(index + 1) % posts.size()]
		if next == Vector3.INF:
			continue
		var span := next - post
		var yaw := atan2(-span.z, span.x)
		var middle := (post + next) * 0.5
		_block(Vector3(span.length(), 1.6, 0.15), middle + Vector3(0.0, 0.7, 0.0), Vector3(0.0, yaw, 0.0))
		for rail_height: float in [0.45, 0.9]:
			if _rng.randf() < 0.3:
				continue
			var rail := BoxMesh.new()
			rail.size = Vector3(span.length() + 0.1, 0.06, 0.05)
			var droop := _rng.randf_range(-0.12, 0.12)
			_put(rail, _material(WOOD_LIGHT if _rng.randf() < 0.5 else WOOD), middle + Vector3(0.0, rail_height, 0.0), Vector3(droop * 0.4, yaw, droop))
		if index % 5 == 2:
			_rope_with_rags(post + Vector3(0.0, 1.05, 0.0), next + Vector3(0.0, 1.0, 0.0))
	# Past the gap the road runs on into the fog: a wall there, out of the
	# fire's reach, holds the player in the camp.
	var road_end := Vector3(0.0, 0.0, FIRE.z + FENCE + 4.0)
	_block(Vector3(9.0, 4.0, 0.3), road_end + Vector3(0.0, height_at(road_end.x, road_end.z) + 1.5, 0.0))


func _rope_with_rags(from: Vector3, to: Vector3) -> void:
	var sag := (from + to) * 0.5 - Vector3(0.0, 0.25, 0.0)
	for pair: Array in [[from, sag], [sag, to]]:
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		var rope := CylinderMesh.new()
		rope.top_radius = 0.012
		rope.bottom_radius = 0.012
		rope.height = a.distance_to(b)
		rope.radial_segments = 4
		var piece := _put(rope, _material(CLOTH), (a + b) * 0.5)
		piece.look_at_from_position(piece.position, b, Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
		piece.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	for share: float in [0.3, 0.55, 0.8]:
		var at := from.lerp(to, share) - Vector3(0.0, 0.25 * sin(share * PI) + 0.12, 0.0)
		var rag := QuadMesh.new()
		rag.size = Vector2(0.14, 0.26)
		var material := _material(RED, 1.0)
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		var placed := _put(rag, material, at, Vector3(0.0, atan2(-(to - from).z, (to - from).x), _rng.randf_range(-0.2, 0.2)))
		WorldView.mark_accent(placed)


func _cart() -> void:
	var at := Vector3(-4.6, 0.0, -2.6)
	var cart := Node3D.new()
	cart.name = "BrokenCart"
	cart.position = at
	cart.rotation = Vector3(0.0, deg_to_rad(28.0), deg_to_rad(-11.0))
	add_child(cart)
	var bed := BoxMesh.new()
	bed.size = Vector3(1.3, 0.5, 2.2)
	_put(bed, _material(WOOD), Vector3(0.0, 0.55, 0.0), Vector3.ZERO, cart)
	for side: float in [-1.0, 1.0]:
		var board := BoxMesh.new()
		board.size = Vector3(0.05, 0.35, 2.2)
		_put(board, _material(WOOD_LIGHT), Vector3(side * 0.66, 0.95, 0.0), Vector3(0.0, 0.0, side * 0.15), cart)
	var wheel := CylinderMesh.new()
	wheel.top_radius = 0.48
	wheel.bottom_radius = 0.48
	wheel.height = 0.08
	wheel.radial_segments = 12
	_put(wheel, _material(WOOD_DARK), Vector3(0.72, 0.48, 0.3), Vector3(0.0, 0.0, PI * 0.5), cart)
	var shaft := BoxMesh.new()
	shaft.size = Vector3(0.07, 0.07, 1.8)
	_put(shaft, _material(WOOD), Vector3(-0.3, 0.12, -1.8), Vector3(0.05, 0.2, 0.0), cart)
	# The wheel that came off lies flat beside the cart.
	_put(wheel, _material(WOOD_DARK), at + Vector3(-1.4, 0.05, 0.8), Vector3(0.0, 0.4, 0.0))
	_block(Vector3(1.5, 1.2, 2.4), at + Vector3(0.0, 0.6, 0.0), Vector3(0.0, deg_to_rad(28.0), 0.0))


func _clutter() -> void:
	var barrels: Array[Vector3] = [Vector3(3.3, 0.0, -2.0), Vector3(3.9, 0.0, -2.6)]
	for index: int in barrels.size():
		var barrel := CylinderMesh.new()
		barrel.top_radius = 0.28
		barrel.bottom_radius = 0.28
		barrel.height = 0.8
		barrel.radial_segments = 10
		if index == 0:
			_put(barrel, _material(WOOD), barrels[index] + Vector3(0.0, 0.4, 0.0))
			_block(Vector3(0.56, 0.8, 0.56), barrels[index] + Vector3(0.0, 0.4, 0.0))
		else:
			_put(barrel, _material(WOOD_LIGHT), barrels[index] + Vector3(0.0, 0.28, 0.0), Vector3(PI * 0.5, 0.6, 0.0))
	var crates: Array[Vector3] = [Vector3(-3.6, 0.0, -8.8), Vector3(-3.1, 0.0, -9.5), Vector3(-3.4, 0.6, -9.1)]
	for at: Vector3 in crates:
		var crate := BoxMesh.new()
		crate.size = Vector3(0.6, 0.6, 0.6)
		_put(crate, _material(WOOD_LIGHT if at.y > 0.0 else WOOD), at + Vector3(0.0, 0.3, 0.0), Vector3(0.0, _rng.randf_range(0.0, 1.5), 0.0))
	_block(Vector3(1.4, 1.2, 1.4), Vector3(-3.4, 0.6, -9.1))
	for at: Vector3 in [Vector3(2.6, 0.0, -9.2), Vector3(3.0, 0.0, -9.6), Vector3(-1.2, 0.0, -1.9)]:
		var sack := SphereMesh.new()
		sack.radius = 0.28
		sack.height = 0.4
		sack.radial_segments = 8
		sack.rings = 4
		_put(sack, _material(CLOTH), at + Vector3(0.0, 0.16, 0.0), Vector3(0.0, _rng.randf_range(0.0, TAU), 0.2))
	for at: Vector3 in [Vector3(-2.2, 0.0, -3.6), Vector3(1.6, 0.0, 1.2), Vector3(-0.8, 0.0, 3.2)]:
		var puddle := CylinderMesh.new()
		puddle.top_radius = _rng.randf_range(0.5, 0.9)
		puddle.bottom_radius = puddle.top_radius
		puddle.height = 0.01
		puddle.radial_segments = 10
		var material := _material(BLACK, 0.05)
		material.metallic_specular = 1.0
		var pool := _put(puddle, material, at + Vector3(0.0, 0.015, 0.0))
		pool.scale = Vector3(1.0, 1.0, 0.6)
	var mask := SphereMesh.new()
	mask.radius = 0.1
	mask.height = 0.08
	_put(mask, _material(PARCHMENT), Vector3(-1.9, 0.03, -2.5))


func _tarp() -> void:
	var at := Vector3(5.2, 0.0, -7.4)
	var poles: Array[Vector3] = [at + Vector3(-1.0, 0.0, -0.8), at + Vector3(1.0, 0.0, -0.8)]
	for pole_at: Vector3 in poles:
		var pole := CylinderMesh.new()
		pole.top_radius = 0.04
		pole.bottom_radius = 0.05
		pole.height = 1.9
		pole.radial_segments = 5
		_put(pole, _material(WOOD), pole_at + Vector3(0.0, 0.95, 0.0))
		_block(Vector3(0.12, 1.9, 0.12), pole_at + Vector3(0.0, 0.95, 0.0))
	var tarp := QuadMesh.new()
	tarp.size = Vector2(2.2, 1.9)
	var material := _material(CLOTH)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_put(tarp, material, at + Vector3(0.0, 1.15, -0.05), Vector3(deg_to_rad(-38.0), PI, 0.0))
	var bedroll := CylinderMesh.new()
	bedroll.top_radius = 0.18
	bedroll.bottom_radius = 0.18
	bedroll.height = 1.6
	bedroll.radial_segments = 8
	_put(bedroll, _material(EARTH), at + Vector3(0.0, 0.15, 0.3), Vector3(0.0, 0.0, PI * 0.5))


# Lanterns on poles, as the Feira's layers hang them, with the red glass of the
# accent: the second light of the camp, on its edges, so the fence and the
# clutter are made out at the edge of the dark.
func _lanterns() -> void:
	var spots: Array[Vector3] = [Vector3(6.2, 0.0, -2.8), Vector3(-6.0, 0.0, -9.5), Vector3(2.4, 0.0, 3.6)]
	for at: Vector3 in spots:
		var ground := Vector3(at.x, height_at(at.x, at.z), at.z)
		var pole := CylinderMesh.new()
		pole.top_radius = 0.04
		pole.bottom_radius = 0.06
		pole.height = 2.4
		pole.radial_segments = 5
		_put(pole, _material(WOOD), ground + Vector3(0.0, 1.2, 0.0), Vector3(0.0, 0.0, 0.05))
		var arm := BoxMesh.new()
		arm.size = Vector3(0.5, 0.05, 0.05)
		_put(arm, _material(WOOD), ground + Vector3(0.22, 2.3, 0.0))
		var glass := CylinderMesh.new()
		glass.top_radius = 0.07
		glass.bottom_radius = 0.08
		glass.height = 0.2
		glass.radial_segments = 6
		var material := _material(RED_LIVE, 1.0)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var lamp := _put(glass, material, ground + Vector3(0.42, 2.05, 0.0))
		WorldView.mark_accent(lamp)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.5, 0.32)
		light.light_energy = 0.9
		light.omni_range = 6.5
		light.omni_attenuation = 1.6
		light.light_volumetric_fog_energy = 3.0
		light.light_cull_mask = CAMP_LAYER
		light.position = ground + Vector3(0.42, 1.95, 0.0)
		add_child(light)
		_block(Vector3(0.15, 2.4, 0.15), ground + Vector3(0.0, 1.2, 0.0))


func _clothesline() -> void:
	var a := Vector3(-2.8, 0.0, -11.0)
	var b := Vector3(1.6, 0.0, -11.9)
	for end: Vector3 in [a, b]:
		var pole := CylinderMesh.new()
		pole.top_radius = 0.04
		pole.bottom_radius = 0.05
		pole.height = 1.8
		pole.radial_segments = 5
		var ground := Vector3(end.x, height_at(end.x, end.z), end.z)
		_put(pole, _material(WOOD), ground + Vector3(0.0, 0.9, 0.0))
	var top_a := Vector3(a.x, height_at(a.x, a.z) + 1.7, a.z)
	var top_b := Vector3(b.x, height_at(b.x, b.z) + 1.7, b.z)
	var line := CylinderMesh.new()
	line.top_radius = 0.01
	line.bottom_radius = 0.01
	line.height = top_a.distance_to(top_b)
	line.radial_segments = 4
	var placed := _put(line, _material(CLOTH), (top_a + top_b) * 0.5)
	placed.look_at_from_position(placed.position, top_b, Vector3.UP)
	placed.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	for share: float in [0.25, 0.5, 0.72]:
		var cloth := QuadMesh.new()
		cloth.size = Vector2(0.5, 0.7)
		var material := _material(PARCHMENT if share == 0.5 else CLOTH)
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_put(cloth, material, top_a.lerp(top_b, share) - Vector3(0.0, 0.38, 0.0), Vector3(0.0, atan2(-(top_b - top_a).z, (top_b - top_a).x), 0.0))


func _trees() -> void:
	for at: Vector3 in [Vector3(-7.2, 0.0, -11.5), Vector3(7.8, 0.0, -1.2), Vector3(-8.5, 0.0, -4.0)]:
		_tree(at, _rng.randf_range(4.5, 6.5), true)
	var placed := 0
	while placed < 46:
		var angle := _rng.randf_range(0.0, TAU)
		var radius := _rng.randf_range(FENCE + 2.5, 48.0)
		var at := FIRE + Vector3(cos(angle), 0.0, sin(angle)) * radius
		# The road stays open, and so does the view to the Feira.
		if at.z > 0.0 and absf(at.x) < 4.0:
			continue
		if absf(angle_difference(angle, atan2(FEIRA.z - FIRE.z, FEIRA.x - FIRE.x))) < deg_to_rad(9.0) and radius > 20.0:
			continue
		_tree(at, _rng.randf_range(4.0, 9.0), radius < FENCE + 8.0)
		placed += 1


func _tree(at: Vector3, height: float, solid: bool) -> void:
	var ground := Vector3(at.x, height_at(at.x, at.z) - 0.2, at.z)
	var tree := Node3D.new()
	tree.position = ground
	tree.rotation = Vector3(_rng.randf_range(-0.12, 0.12), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.12, 0.12))
	add_child(tree)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.05
	trunk.bottom_radius = 0.16 + height * 0.015
	trunk.height = height
	trunk.radial_segments = 6
	_put(trunk, _material(WOOD_DARK), Vector3(0.0, height * 0.5, 0.0), Vector3.ZERO, tree)
	for index: int in _rng.randi_range(3, 6):
		var branch := CylinderMesh.new()
		var length := _rng.randf_range(0.8, 2.2) * height / 6.0
		branch.top_radius = 0.015
		branch.bottom_radius = 0.05
		branch.height = length
		branch.radial_segments = 4
		var up := _rng.randf_range(0.45, 0.9) * height
		var turn := _rng.randf_range(0.0, TAU)
		var tilt := _rng.randf_range(0.6, 1.1)
		var holder := Node3D.new()
		holder.position = Vector3(0.0, up, 0.0)
		holder.rotation = Vector3(0.0, turn, tilt)
		tree.add_child(holder)
		_put(branch, _material(WOOD_DARK), Vector3(0.0, length * 0.5, 0.0), Vector3.ZERO, holder)
	if solid:
		_block(Vector3(0.4, 3.0, 0.4), ground + Vector3(0.0, 1.5, 0.0))


# The Feira on its hill, as the refuge's far layer drew it: tents, a carousel,
# a church's spire, the Ferris wheel and a few houses, in silhouette, with a
# few lights still burning.
func _feira() -> void:
	var feira := Node3D.new()
	feira.name = "Feira"
	feira.position = FEIRA
	feira.rotation.y = atan2(-(FIRE.z - FEIRA.z), FIRE.x - FEIRA.x) + PI * 0.5
	add_child(feira)
	var hill := SphereMesh.new()
	hill.radius = 38.0
	hill.height = 28.0
	hill.radial_segments = 16
	hill.rings = 6
	var mound := _put(hill, _material(BLACK), Vector3(0.0, -4.0, 0.0), Vector3.ZERO, feira)
	# Narrower than its distance: wider, the hill swallowed the camp.
	mound.scale = Vector3(1.4, 1.0, 0.8)
	var top := 9.5
	# The wheel stands across the line of sight, facing the camp.
	var wheel := Node3D.new()
	wheel.position = Vector3(6.0, top + 6.5, 0.0)
	feira.add_child(wheel)
	var rim := TorusMesh.new()
	rim.inner_radius = 5.6
	rim.outer_radius = 6.0
	rim.rings = 20
	rim.ring_segments = 4
	_put(rim, _material(BLACK), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), wheel)
	for index: int in 8:
		var spoke := BoxMesh.new()
		spoke.size = Vector3(0.15, 11.6, 0.15)
		_put(spoke, _material(BLACK), Vector3.ZERO, Vector3(0.0, 0.0, PI * index / 8.0), wheel)
	for side: float in [-1.0, 1.0]:
		var leg := BoxMesh.new()
		leg.size = Vector3(0.3, 8.0, 0.3)
		_put(leg, _material(BLACK), Vector3(6.0 + side * 2.0, top + 3.0, 0.0), Vector3(0.0, 0.0, -side * 0.25), feira)
	var church := BoxMesh.new()
	church.size = Vector3(5.0, 6.0, 4.0)
	_put(church, _material(BLACK), Vector3(-8.0, top + 2.0, -2.0), Vector3.ZERO, feira)
	var spire := CylinderMesh.new()
	spire.top_radius = 0.0
	spire.bottom_radius = 1.2
	spire.height = 8.0
	spire.radial_segments = 4
	_put(spire, _material(BLACK), Vector3(-9.5, top + 9.0, -2.0), Vector3.ZERO, feira)
	for index: int in 4:
		var tent := CylinderMesh.new()
		tent.top_radius = 0.0
		tent.bottom_radius = 2.4
		tent.height = 3.4
		tent.radial_segments = 8
		_put(tent, _material(BLACK), Vector3(-20.0 + index * 3.8, top + 0.4, 1.0 + (index % 2) * 2.0), Vector3.ZERO, feira)
	var carousel := CylinderMesh.new()
	carousel.top_radius = 0.0
	carousel.bottom_radius = 3.2
	carousel.height = 2.0
	carousel.radial_segments = 10
	_put(carousel, _material(BLACK), Vector3(-28.0, top + 3.2, 0.0), Vector3.ZERO, feira)
	for index: int in 3:
		var house := BoxMesh.new()
		house.size = Vector3(4.0, 3.5, 3.0)
		_put(house, _material(BLACK), Vector3(16.0 + index * 5.5, top - 0.5 - index * 0.8, 2.0), Vector3(0.0, 0.2 * index, 0.0), feira)
	var lights: Array[Vector3] = [Vector3(-18.0, top + 1.0, 3.0), Vector3(-7.0, top + 2.5, 0.2), Vector3(3.0, top + 0.8, 2.0), Vector3(17.0, top + 0.6, 3.6), Vector3(22.0, top, 3.6), Vector3(-26.0, top + 2.0, 3.0)]
	for index: int in lights.size():
		var light := SphereMesh.new()
		light.radius = 0.35
		light.height = 0.7
		light.radial_segments = 6
		light.rings = 3
		var red := index % 3 == 1
		var material := _material(RED_LIVE if red else PARCHMENT, 1.0)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var placed := _put(light, material, lights[index], Vector3.ZERO, feira)
		if red:
			WorldView.mark_accent(placed)


# The stage's painted sky over the Feira, its red moon above the hill, fading
# at its edges into the night; the rest of the sky is that night.
func _sky() -> void:
	var dome := SphereMesh.new()
	# Past the top corners of the painted arc, which cut through a closer dome.
	dome.radius = SKY_RADIUS * 2.0
	dome.height = SKY_RADIUS * 4.0
	dome.flip_faces = true
	dome.radial_segments = 16
	dome.rings = 8
	var night := _material(SKY_NIGHT, 1.0)
	night.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	night.disable_fog = true
	var vault := _put(dome, night, Vector3.ZERO)
	vault.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sky_def: StageDef = Game.content.refuge_stage() if Game.content != null else null
	if sky_def == null or sky_def.sky == null:
		return
	var image := sky_def.sky
	var arc_length := SKY_ARC * SKY_RADIUS
	var height := arc_length * image.get_height() / float(image.get_width())
	var facing := atan2(FEIRA.z - FIRE.z, FEIRA.x - FIRE.x)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns := 24
	var bottom := -30.0
	for column: int in columns:
		var shares: Array[float] = [float(column) / columns, float(column + 1) / columns]
		var corners: Array[Vector3] = []
		var uvs: Array[Vector2] = []
		for share: float in shares:
			var angle := facing + SKY_ARC * (share - 0.5)
			var out := Vector3(cos(angle), 0.0, sin(angle)) * SKY_RADIUS
			corners.append(FIRE + out + Vector3(0.0, bottom + height, 0.0))
			corners.append(FIRE + out + Vector3(0.0, bottom, 0.0))
			uvs.append(Vector2(1.0 - share, 0.0))
			uvs.append(Vector2(1.0 - share, 1.0))
		for index: int in [0, 1, 2, 2, 1, 3]:
			tool.set_uv(uvs[index])
			tool.add_vertex(corners[index])
	var mesh := tool.commit()
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/refuge/sky_arc.gdshader")
	material.set_shader_parameter(&"sky", image)
	material.set_shader_parameter(&"night", SKY_NIGHT)
	var arc := _put(mesh, null, Vector3.ZERO)
	arc.material_override = material
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arc.name = "SkyArc"


# The moon's own light, faint and reddish, from where the painting puts it: it
# only outlines what stands in the camp.
func _moon() -> void:
	var moon := DirectionalLight3D.new()
	moon.name = "Moonlight"
	moon.light_color = Color(0.8, 0.55, 0.5)
	moon.light_energy = 0.12
	moon.light_cull_mask = CAMP_LAYER
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 40.0
	var facing := atan2(FEIRA.z - FIRE.z, FEIRA.x - FIRE.x)
	moon.position = FIRE
	add_child(moon)
	moon.look_at(FIRE - Vector3(cos(facing), 0.35, sin(facing)), Vector3.UP)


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
	cabin.size = Vector3(2.2, 2.2, 2.2)
	cabin.position = Vector3(0.0, SILL + 1.0, 1.025)
	var none := FogMaterial.new()
	none.density = -1.0
	cabin.material = none
	add_child(cabin)


# The carriage seen from the camp, until the new model arrives: a box round
# the cabin, open at the door and the windows, on four wheels.
func _carriage_shell() -> void:
	var shell := CSGCombiner3D.new()
	shell.name = "CarriageShell"
	shell.position = Vector3(0.0, SILL, 1.025)
	add_child(shell)
	var body := CSGBox3D.new()
	body.size = Vector3(2.3, 2.15, 2.3)
	body.position = Vector3(0.0, 1.0, 0.0)
	body.material = _material(WOOD_DARK)
	shell.add_child(body)
	var cuts: Array[Array] = [
		[Vector3(2.07, 1.95, 2.07), Vector3(0.0, 0.95, 0.0)],
		[Vector3(0.7, 1.6, 0.4), Vector3(0.0, 0.8, -1.1)],
		[Vector3(0.4, 0.72, 0.68), Vector3(1.1, 1.15, 0.175)],
		[Vector3(0.4, 0.72, 0.68), Vector3(-1.1, 1.15, 0.175)],
	]
	for cut: Array in cuts:
		var hole := CSGBox3D.new()
		hole.operation = CSGShape3D.OPERATION_SUBTRACTION
		hole.size = cut[0]
		hole.position = cut[1]
		shell.add_child(hole)
	shell.layers = LAYERS
	var under := BoxMesh.new()
	under.size = Vector3(1.8, 0.3, 2.0)
	_put(under, _material(BLACK), Vector3(0.0, SILL - 0.2, 1.025))
	for x: float in [-1.22, 1.22]:
		for z: float in [0.35, 1.75]:
			var wheel := CylinderMesh.new()
			wheel.top_radius = 0.55
			wheel.bottom_radius = 0.55
			wheel.height = 0.09
			wheel.radial_segments = 12
			_put(wheel, _material(WOOD), Vector3(x, 0.55, z), Vector3(0.0, 0.0, PI * 0.5))
	# Behind the sill and under the floor: past either, it is a kerb at the top
	# of the steps, and the player could go down but never back up.
	_block(Vector3(2.4, 0.8, 2.1), Vector3(0.0, 0.4, 1.12))


func _material(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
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
