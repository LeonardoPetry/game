# PROTOTYPE (card #184), not for main: the road outside the windows in 3D, with
# the camp's models (game/refuge/camp.gd), in place of the painted layers near
# the road. Everything stands in a loop of LOOP metres that slides past the
# carriage; the fog hides where the loop closes. The lantern's light goes out
# through the windows and falls on what passes.
# Left out on purpose: the stops, still painted (#142, #151); collisions, since
# nobody walks here; data per region, since the look is not approved yet.
extends Node3D

const LOOP := 72.0
const SEED := 184
const LAYER := RefugeCamp.CAMP_LAYER
const LIT := RefugeCamp.LIT
const FOG := Color("#241914")
const FOG_BEGIN := 5.0
const FOG_END := 55.0
## The lantern's light outside: how much stronger than in the cabin, and how far.
const SPILL_GAIN := 5.0
const SPILL_RANGE := 14.0
const MOON_ENERGY := 1.6
const LAMP_ENERGY := 6.0

## What slides: [node, place along the loop, distance from the road (signed), its meshes].
var _things: Array[Array] = []
var _rng := RandomNumberGenerator.new()
var _ground: ShaderMaterial
var _spill: OmniLight3D
var _moon: DirectionalLight3D
var _lamps: Array[OmniLight3D] = []
var _red_cloth := RefugeCamp._dyed()
var _red_glass := StandardMaterial3D.new()
# The ground the stops keep clear, in the carriage's space: [middle, radius].
var _clear: Array[Array] = []
var _time := 0.0
var _traveled := 0.0


func _ready() -> void:
	_rng.seed = SEED
	_red_glass.albedo_color = RefugeCamp.RED_LIVE
	_red_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_build_ground()
	for side: float in [-1.0, 1.0]:
		_fence(side)
		_stalls(side)
		_clutter(side)
		_posts(side)
		_trees(side)
		_grass(side)
	_lights()
	slide(0.0)


func _process(delta: float) -> void:
	_time += delta
	for index: int in _lamps.size():
		_lamps[index].light_energy = LAMP_ENERGY * (1.0 + 0.12 * sin(_time * 8.3 + index * 2.1) + 0.08 * sin(_time * 14.9 + index))
	var lantern := get_node_or_null("../../Cabin/Lantern/LanternLight") as OmniLight3D
	if lantern != null:
		_spill.global_position = lantern.global_position
		_spill.light_energy = lantern.light_energy * SPILL_GAIN if lantern.is_visible_in_tree() else 0.0


func slide(traveled: float) -> void:
	_traveled = traveled
	_ground.set_shader_parameter(&"traveled", fposmod(traveled, LOOP))
	for thing: Array in _things:
		var node: Node3D = thing[0]
		var z := fposmod(float(thing[1]) - traveled + LOOP * 0.5, LOOP) - LOOP * 0.5
		node.position.z = z
		node.visible = float(thing[2]) <= 0.0 or not _in_a_clearing(Vector2(float(thing[2]), z))


## Nothing of the road stands in these circles, nor between them and the carriage
## beside them. The circles move with their stop, so nothing pops while it is seen.
func keep_clear(circles: Array[Array]) -> void:
	if circles != _clear:
		_clear = circles
		slide(_traveled)


func _in_a_clearing(at: Vector2) -> bool:
	for circle: Array in _clear:
		var from: Vector2 = circle[2]
		var middle: Vector2 = circle[0]
		if at.distance_to(middle) < float(circle[1]):
			return true
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, middle)) < minf(float(circle[1]), 3.0):
			return true
	return false


func light_up(flash: float) -> void:
	_moon.light_energy = MOON_ENERGY + 5.0 * flash


## The same relief as road_ground.gdshader.
static func height_at(x: float, z: float) -> float:
	var k := TAU / LOOP
	var away := absf(x)
	var side := -1.0 if x < 0.0 else 1.0
	var bump := 0.11 * sin(k * 11.0 * z + x * 1.3) * sin(k * 7.0 * z - x * 0.9) * smoothstep(2.2, 4.5, away)
	var bank := smoothstep(11.0, 34.0, away) * (2.2 + 1.3 * sin(k * 3.0 * z + side * 1.7) + 0.7 * sin(k * 5.0 * z + x * 0.2))
	return bump + bank


func _build_ground() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(190.0, 190.0)
	mesh.subdivide_width = 170
	mesh.subdivide_depth = 170
	_ground = ShaderMaterial.new()
	_ground.shader = preload("res://game/stage/road_ground.gdshader")
	_ground.set_shader_parameter(&"earth", preload("res://assets/graphics/stage/feira/ground.png"))
	_ground.set_shader_parameter(&"loop", LOOP)
	var ground := MeshInstance3D.new()
	ground.name = "RoadGround"
	ground.mesh = mesh
	ground.material_override = _ground
	ground.layers = RefugeCamp.LAYERS
	ground.extra_cull_margin = 8.0
	add_child(ground)


func _put(scene: PackedScene, x: float, z: float, turn: float, size := Vector3.ONE, lift := 0.0) -> Node3D:
	var placed: Node3D = scene.instantiate()
	placed.position = Vector3(x, height_at(x, z) + lift, z)
	placed.basis = Basis(Vector3.UP, turn).scaled_local(size)
	add_child(placed)
	var meshes := placed.find_children("*", "MeshInstance3D", true, false)
	if placed is MeshInstance3D:
		meshes.append(placed)
	for node: Node in meshes:
		var mesh := node as MeshInstance3D
		mesh.layers = RefugeCamp.LAYERS
		if mesh.name.begins_with("red_"):
			mesh.material_override = _red_glass if scene == RefugeCamp.LAMP_POST else _red_cloth
			WorldView.mark_accent(mesh)
		else:
			WorldView.cover_accent(mesh)
	_things.append([placed, z, x, meshes])
	return placed


func _fence(side: float) -> void:
	var z := 0.0
	var index := 0
	while z < LOOP - 1.0:
		# Whole stretches are missing: a fence with no gap is a wall that repeats.
		if _rng.randf() < 0.24:
			z += _rng.randf_range(1.5, 4.0)
			continue
		var x := side * (5.6 + 0.5 * sin(z * 0.35) + _rng.randf_range(-0.1, 0.1))
		var lean := _put(RefugeCamp.FENCES[[0, 2, 3, 2, 1, 2, 3][index % 7]], x, z, -PI * 0.5 + _rng.randf_range(-0.12, 0.12), Vector3(1.04, _rng.randf_range(0.8, 1.05), 1.0))
		lean.rotate_object_local(Vector3.RIGHT, _rng.randf_range(-0.14, 0.14))
		z += RefugeCamp.FENCE_SPAN
		index += 1


func _stalls(side: float) -> void:
	var z := 3.0 if side < 0.0 else 7.5
	while z < LOOP - 3.0:
		var x := side * _rng.randf_range(8.6, 12.5)
		_put(RefugeCamp.STALL, x, z, -side * PI * 0.5 + _rng.randf_range(-0.45, 0.45), Vector3.ONE * _rng.randf_range(0.95, 1.12))
		_put([RefugeCamp.BARREL, RefugeCamp.CRATE, RefugeCamp.SACKS][_rng.randi() % 3], x - side * 1.0, z + 2.1, _rng.randf() * TAU)
		z += _rng.randf_range(7.0, 13.0)
	z = 5.0
	while z < LOOP:
		_put(RefugeCamp.STALL, side * _rng.randf_range(16.0, 21.0), z, -side * PI * 0.5 + _rng.randf_range(-0.9, 0.9), Vector3.ONE * 1.15)
		z += _rng.randf_range(9.0, 17.0)


func _clutter(side: float) -> void:
	var kinds: Array[PackedScene] = [RefugeCamp.DEBRIS, RefugeCamp.BARREL, RefugeCamp.CRATE_OPEN, RefugeCamp.STUMP, RefugeCamp.BARREL_BROKEN, RefugeCamp.SACKS, RefugeCamp.DEBRIS, RefugeCamp.CRATE]
	var z := _rng.randf_range(0.0, 3.0)
	while z < LOOP:
		_put(kinds[_rng.randi() % kinds.size()], side * _rng.randf_range(3.7, 7.6), z, _rng.randf() * TAU)
		z += _rng.randf_range(2.0, 6.5)
	_put(RefugeCamp.CART, side * 7.4, 21.0 if side > 0.0 else 48.0, 0.6 * side)
	_put(RefugeCamp.CLOTHESLINE, side * 7.2, 40.0 if side > 0.0 else 12.0, PI * 0.5 + 0.2)


func _posts(side: float) -> void:
	for index: int in 3:
		var z := 24.0 * index + (4.0 if side > 0.0 else 16.0)
		var x := side * 6.3
		var post := _put(RefugeCamp.LAMP_POST, x, z, PI if side > 0.0 else 0.0)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.5, 0.32)
		light.omni_range = 9.0
		light.omni_attenuation = 1.3
		light.light_volumetric_fog_energy = 2.0
		light.light_cull_mask = LIT
		light.shadow_enabled = true
		light.distance_fade_enabled = true
		light.distance_fade_begin = 34.0
		light.distance_fade_shadow = 18.0
		light.position = Vector3(0.55, 2.0, 0.0)
		post.add_child(light)
		_lamps.append(light)


func _trees(side: float) -> void:
	for index: int in 26:
		var x := side * lerpf(9.0, 36.0, pow(_rng.randf(), 0.8))
		var near := absf(x) < 17.0
		var kinds := RefugeCamp.TREES if near else RefugeCamp.FAR_TREES
		var tree := _put(kinds[_rng.randi() % 3], x, _rng.randf() * LOOP, _rng.randf() * TAU, Vector3.ONE * _rng.randf_range(0.8, 1.3), -0.05)
		if not near:
			for mesh: Node in tree.find_children("*", "MeshInstance3D", true, false):
				(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# In stretches, so each one goes round the loop by itself.
func _grass(side: float) -> void:
	var scene := RefugeCamp.GRASS.instantiate()
	var tuft: Mesh = ((scene if scene is MeshInstance3D else scene.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D).mesh
	var length := 6.0
	for stretch: int in int(LOOP / length):
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = tuft
		many.instance_count = 90
		var middle := (stretch + 0.5) * length
		for index: int in many.instance_count:
			var x := side * lerpf(3.0, 17.0, pow(_rng.randf(), 1.2))
			var z := _rng.randf_range(-0.5, 0.5) * length
			var size := _rng.randf_range(0.6, 1.5)
			many.set_instance_transform(index, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(x, height_at(x, middle + z), z)))
		var holder := MultiMeshInstance3D.new()
		holder.multimesh = many
		holder.layers = RefugeCamp.LAYERS
		holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(holder)
		var cover := MultiMeshInstance3D.new()
		cover.multimesh = many
		cover.layers = WorldView.ACCENT_LAYER
		cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cover.material_override = WorldView.cover_material()
		holder.add_child(cover)
		_things.append([holder, middle, 0.0, [holder]])
	scene.free()


func _lights() -> void:
	_spill = OmniLight3D.new()
	_spill.name = "LanternSpill"
	_spill.light_color = Color(1.0, 0.72, 0.45)
	_spill.omni_range = SPILL_RANGE
	_spill.omni_attenuation = 0.9
	_spill.shadow_enabled = true
	_spill.light_cull_mask = LAYER
	add_child(_spill)
	# From the right, where the sky's moon hangs, low and behind the stalls.
	_moon = DirectionalLight3D.new()
	_moon.name = "RoadMoon"
	_moon.light_color = Color(0.8, 0.6, 0.54)
	_moon.light_energy = MOON_ENERGY
	_moon.light_cull_mask = LIT
	_moon.shadow_enabled = true
	_moon.directional_shadow_max_distance = 45.0
	add_child(_moon)
	_moon.look_at_from_position(Vector3.ZERO, Vector3(-1.0, -0.5, 0.35), Vector3.UP)
	var clouds := DirectionalLight3D.new()
	clouds.light_color = Color(0.75, 0.62, 0.56)
	clouds.light_energy = 0.45
	clouds.light_cull_mask = LIT
	add_child(clouds)
	clouds.look_at_from_position(Vector3.ZERO, Vector3(0.7, -1.1, -0.3), Vector3.UP)
