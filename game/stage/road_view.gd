# The road outside the windows in 3D (card #184), with the camp's models
# (game/refuge/camp.gd), in place of the painted layers near the road. Everything
# stands in a loop of LOOP metres that slides past the carriage; the fog hides
# where the loop closes. The lantern's light goes out through the windows and
# falls on what passes.
# Decoration (docs/arquitetura.md, section 6): it touches no rule, and where each
# thing stands comes from a generator of the screen's own.
# Left out on purpose: the stops, which are StopView's (game/stop/stop_model.gd);
# collisions, since nobody walks here; what stands by the road as data of its
# region, since the Feira's is the only road in 3D.
extends Node3D

const LOOP := 72.0
const SEED := 184
const LAYER := RefugeCamp.CAMP_LAYER
const LIT := RefugeCamp.LIT
const FOG := Color("#241914")
const FOG_BEGIN := 5.0
const FOG_END := 55.0
## The lantern's light outside: how much stronger than in the cabin, and how far.
const SPILL_GAIN := 3.3
const SPILL_RANGE := 14.0
const MOON_ENERGY := 1.6
const LAMP_ENERGY := 6.0
## How many clearings the ground's shader takes, and how long what stands in one
## takes to go, in seconds.
const LEVELS := 16
const FADE_SECONDS := 2.0
## Where a crossroads that is not there is.
const NO_FORK := 100000.0
const LOST_MASK := preload("res://assets/graphics/stop/models/lost_mask.glb")
const BANNER_POLE := preload("res://assets/graphics/stop/models/banner_pole.glb")
## Between which distances two stalls get a string of flags.
const FLAGS_REACH := Vector2(5.0, 13.5)
## Someone far off: [place along the loop, distance from the road, on which laps
## (even or odd), the visitor whose shape it borrows]. Scenery: it touches no
## rule, and draws from no generator of the run.
const FIGURES := [[26.6, -12.5, 0, &"visitor.bride"], [56.5, 13.5, 1, &"visitor.lamplighter"]]
const FIGURE_TINT := Color(0.07, 0.065, 0.065)
## Seen through a window this long, a figure is gone once the player looks away.
const FIGURE_SEEN := 0.6

## The earth of the ground, and the cabin's lantern, whose light falls outside.
var earth: Texture2D
var lantern: OmniLight3D

# What slides: [node, place along the loop, distance from the road (signed),
# whether it stands now].
var _things: Array[Array] = []
var _rng := RandomNumberGenerator.new()
var _ground: ShaderMaterial
var _spill: OmniLight3D
var _moon: DirectionalLight3D
var _lamps: Array[OmniLight3D] = []
var _red_cloth := RefugeCamp.dyed()
var _red_glass := StandardMaterial3D.new()
# The ground the stops keep clear, in the carriage's space: [middle, radius, where
# it is looked at from, how much of the stop is there].
var _clear: Array[Array] = []
# The strings of flags, which the wind swings: [node, its rest].
var _strings: Array[Array] = []
# Who stands far off: [node, place, side, laps, seconds seen, the lap it left].
var _figures: Array[Array] = []
var _mist: ShaderMaterial
# What a stop's clearing takes away or gives back: how much of it is there.
var _shares: Dictionary[Node3D, float] = {}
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
		_banners(side)
		_masks(side)
	_lights()
	_low_mist()
	_far_figures()
	slide(0.0)


func _process(delta: float) -> void:
	_time += delta
	for index: int in _lamps.size():
		_lamps[index].light_energy = _shares.get(_lamps[index].get_parent(), 1.0) * LAMP_ENERGY * (1.0 + 0.12 * sin(_time * 8.3 + index * 2.1) + 0.08 * sin(_time * 14.9 + index))
	for index: int in _strings.size():
		var rest: Basis = _strings[index][1]
		(_strings[index][0] as Node3D).basis = rest * Basis(Vector3.RIGHT, 0.16 + 0.2 * sin(_time * 1.9 + index * 1.3) * (0.6 + 0.4 * sin(_time * 0.5 + index)))
	_fade_things(delta)
	_watch_figures(delta)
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
		# The strips of grass, along the whole road, have no distance from it and stay.
		var stands := is_zero_approx(float(thing[2])) or not _in_a_clearing(Vector2(float(thing[2]), z))
		# A string of flags hangs only while both its ends stand.
		if thing.size() > 4 and stands:
			var end: Vector2 = thing[4]
			stands = not _in_a_clearing(Vector2(float(thing[2]), z) + end) and not _in_a_clearing(Vector2(float(thing[2]), z) + end * 0.5)
		thing[3] = stands
		if not stands and not _shares.has(node):
			_shares[node] = 1.0
	if _mist != null:
		_mist.set_shader_parameter(&"traveled", fposmod(traveled, LOOP))
	for figure: Array in _figures:
		(figure[0] as Node3D).position.z = fposmod(float(figure[1]) - traveled + LOOP * 0.5, LOOP) - LOOP * 0.5


## Nothing of the road stands in these circles, nor between them and the carriage
## beside them, and the ground in them is level, so what a stop holds stays on it.
## The circles move with their stop, and what they take away goes as the stop comes
## in, so nothing pops while it is seen.
func keep_clear(circles: Array[Array]) -> void:
	if circles != _clear:
		_clear = circles
		var level := PackedVector4Array()
		for circle: Array in circles.slice(0, LEVELS):
			var middle: Vector2 = circle[0]
			level.append(Vector4(middle.x, middle.y, circle[1], circle[3]))
		_ground.set_shader_parameter(&"level_count", level.size())
		level.resize(LEVELS)
		_ground.set_shader_parameter(&"levels", level)
		slide(_traveled)


## The ruts that go off both sides of the road, this far along from the carriage (card
## #168): two crossroads at most, the one ahead and the one behind.
func cross(forks: PackedFloat32Array) -> void:
	_ground.set_shader_parameter(&"forks", Vector2(forks[0] if forks.size() > 0 else NO_FORK, forks[1] if forks.size() > 1 else NO_FORK))


## Shows this much of everything under `root`, from 0 to 1, but the covers of the
## accent, which are not seen.
static func fade(root: Node3D, share: float) -> void:
	for node: Node in root.find_children("*", "GeometryInstance3D", true, false) + ([root] if root is GeometryInstance3D else []):
		var part := node as GeometryInstance3D
		if part.layers != WorldView.ACCENT_LAYER:
			part.transparency = 1.0 - share


func _fade_things(delta: float) -> void:
	if _shares.is_empty():
		return
	for thing: Array in _things:
		var node: Node3D = thing[0]
		if not _shares.has(node):
			continue
		var share := move_toward(_shares[node], 1.0 if thing[3] else 0.0, delta / FADE_SECONDS)
		if share == _shares[node]:
			continue
		_shares[node] = share
		node.visible = share > 0.0
		fade(node, share)
		if share == 1.0:
			_shares.erase(node)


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
	var bump := 0.11 * sin(k * 11.0 * z + x * 1.3) * sin(k * 7.0 * z - x * 0.9) * smoothstep(2.2, 4.5, away) * (1.0 - smoothstep(9.0, 15.0, away))
	return bump + hill_at(x, z)


## The hills alone, without the bumps by the road: what is left under a stop.
static func hill_at(x: float, z: float) -> float:
	var k := TAU / LOOP
	var side := -1.0 if x < 0.0 else 1.0
	return smoothstep(11.0, 34.0, absf(x)) * (2.2 + 1.3 * sin(k * 3.0 * z + side * 1.7) + 0.7 * sin(k * 5.0 * z + x * 0.2))


func _build_ground() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(190.0, 190.0)
	mesh.subdivide_width = 170
	mesh.subdivide_depth = 170
	_ground = ShaderMaterial.new()
	_ground.shader = preload("res://game/stage/road_ground.gdshader")
	_ground.set_shader_parameter(&"earth", earth)
	_ground.set_shader_parameter(&"loop", LOOP)
	var ground := MeshInstance3D.new()
	ground.name = "RoadGround"
	ground.mesh = mesh
	ground.material_override = _ground
	ground.layers = RefugeCamp.LAYERS
	ground.extra_cull_margin = 8.0
	# Nothing of it casts on anything but itself.
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)


func _put(scene: PackedScene, x: float, z: float, turn: float, size := Vector3.ONE, lift := 0.0) -> Node3D:
	var placed: Node3D = scene.instantiate()
	placed.position = Vector3(x, height_at(x, z) + lift, z)
	placed.basis = Basis(Vector3.UP, turn).scaled_local(size)
	add_child(placed)
	var meshes := RefugeCamp.meshes_of(placed)
	for mesh: MeshInstance3D in meshes:
		mesh.layers = RefugeCamp.LAYERS
		if mesh.name.begins_with("red_"):
			mesh.material_override = _red_glass if scene == RefugeCamp.LAMP_POST else _red_cloth
			WorldView.mark_accent(mesh)
		else:
			StopModel.dress(mesh)
			WorldView.cover_accent(mesh)
	_things.append([placed, z, x, true])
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
	var last := Vector3.INF
	while z < LOOP - 3.0:
		var x := side * _rng.randf_range(8.6, 12.5)
		var here := Vector3(x - side * 0.6, height_at(x, z) + 2.25, z)
		if last != Vector3.INF:
			_flags(last + Vector3(0.0, 0.0, 1.1), here - Vector3(0.0, 0.0, 1.1))
		last = here
		_put(RefugeCamp.STALL, x, z, -side * PI * 0.5 + _rng.randf_range(-0.45, 0.45), Vector3.ONE * _rng.randf_range(0.95, 1.12))
		_put([RefugeCamp.BARREL, RefugeCamp.CRATE, RefugeCamp.SACKS][_rng.randi() % 3], x - side * 1.0, z + 2.1, _rng.randf() * TAU)
		z += _rng.randf_range(7.0, 13.0)
	z = 5.0
	while z < LOOP:
		_put(RefugeCamp.STALL, side * _rng.randf_range(16.0, 21.0), z, -side * PI * 0.5 + _rng.randf_range(-0.9, 0.9), Vector3.ONE * 1.15)
		z += _rng.randf_range(9.0, 17.0)


func _flags(from: Vector3, to: Vector3) -> void:
	var ahead := to - from
	if ahead.length() < FLAGS_REACH.x or ahead.length() > FLAGS_REACH.y:
		return
	var string := _put(RefugeCamp.BUNTING, from.x, from.z, 0.0)
	string.position.y = from.y
	string.basis = (Basis.looking_at(ahead, Vector3.UP) * Basis(Vector3.UP, PI * 0.5)).scaled_local(Vector3(ahead.length() / RefugeCamp.FLAGS_SPAN, 1.0, 1.0))
	_strings.append([string, string.basis])
	_things[-1].append(Vector2(ahead.x, ahead.z))


func _banners(side: float) -> void:
	for index: int in 5:
		var z := LOOP / 5.0 * index + (9.0 if side > 0.0 else 2.0) + _rng.randf_range(-2.0, 2.0)
		var pole := _put(BANNER_POLE, side * _rng.randf_range(5.0, 7.0), fposmod(z, LOOP), PI * 0.5 + _rng.randf_range(-0.5, 0.5), Vector3.ONE * _rng.randf_range(0.85, 1.05))
		pole.rotate_object_local(Vector3.BACK, _rng.randf_range(-0.07, 0.07))
		var plane := PlaneMesh.new()
		plane.orientation = PlaneMesh.FACE_Z
		plane.size = Vector2(0.78, 1.9)
		plane.subdivide_width = 6
		plane.subdivide_depth = 14
		var cloth := MeshInstance3D.new()
		cloth.mesh = plane
		cloth.position = Vector3(0.52, 3.22 - plane.size.y * 0.5, 0.0)
		cloth.layers = RefugeCamp.LAYERS
		var material := ShaderMaterial.new()
		material.shader = preload("res://game/stage/road_cloth.gdshader")
		material.set_shader_parameter(&"weave", preload("res://assets/graphics/refuge/surface_cloth.png"))
		material.set_shader_parameter(&"phase", z)
		material.set_shader_parameter(&"tone", Color("#8C6954") if index % 2 == 0 else Color("#563C31"))
		if index == 3:
			material.set_shader_parameter(&"tone", RefugeCamp.RED)
			WorldView.mark_accent(cloth)
		else:
			WorldView.cover_accent(cloth)
		cloth.material_override = material
		pole.add_child(cloth)


# One lies by the ruts, looking up; the other was nailed to a lamp post.
func _masks(side: float) -> void:
	for z: float in [13.0, 45.0] if side > 0.0 else [6.0, 33.0]:
		var lying := _put(LOST_MASK, side * _rng.randf_range(3.3, 3.9), z, 0.0)
		lying.position.y += 0.05
		lying.basis = Basis(Vector3.UP, -side * PI * 0.5 + _rng.randf_range(-0.7, 0.7)) * Basis(Vector3.RIGHT, -1.05) * Basis(Vector3.BACK, _rng.randf_range(-0.6, 0.6))
	var nailed := _put(LOST_MASK, side * 6.19, 24.0 + (4.0 if side > 0.0 else 16.0), -side * PI * 0.5)
	nailed.position.y += 1.55
	nailed.rotate_object_local(Vector3.BACK, 0.2 * side)


func _low_mist() -> void:
	var mist := FogVolume.new()
	mist.name = "Mist"
	mist.size = Vector3(80.0, 5.0, LOOP)
	mist.position.y = 2.0
	_mist = ShaderMaterial.new()
	_mist.shader = preload("res://game/stage/road_mist.gdshader")
	_mist.set_shader_parameter(&"loop", LOOP)
	mist.material = _mist
	add_child(mist)


func _far_figures() -> void:
	for entry: Array in FIGURES:
		var def := BenchRiders.body_of(entry[3])
		if def == null:
			continue
		var body := Crowd.body_in(def, StandardMaterial3D.new(), FIGURE_TINT)
		Crowd.pose_arms(body, _figures.size())
		body.position = Vector3(entry[1], height_at(entry[1], entry[0]) - 0.03, entry[0])
		body.scale = Vector3.ONE * 1.2
		body.visible = false
		add_child(body)
		_figures.append([body, entry[0], entry[1], entry[2], 0.0, -1])


# It turns to keep facing the carriage. Whoever sees it and looks away does not
# find it again until the loop comes round.
func _watch_figures(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	for figure: Array in _figures:
		var body: Node3D = figure[0]
		var lap := floori((_traveled - float(figure[1]) + LOOP * 0.5) / LOOP)
		var side: float = figure[2]
		body.visible = posmod(lap, 2) == int(figure[3]) and lap != int(figure[5]) and (side <= 0.0 or not _in_a_clearing(Vector2(side, body.position.z)))
		if not body.visible or camera == null:
			figure[4] = 0.0
			continue
		body.rotation.y = atan2(body.position.x, body.position.z)
		if _through_a_window(camera, body.global_position + Vector3(0.0, 1.2, 0.0)):
			figure[4] += delta
		elif figure[4] >= FIGURE_SEEN:
			figure[5] = lap


# Both windows are the same opening on either wall (WindowSpot, carriage.tscn).
func _through_a_window(camera: Camera3D, at: Vector3) -> bool:
	if not camera.is_position_in_frustum(at):
		return false
	var eye := camera.global_position
	var way := at - eye
	var wall := 1.225 * signf(at.x)
	if absf(eye.x) >= 1.225:
		return true
	var cross := eye + way * ((wall - eye.x) / way.x)
	return absf(cross.z - 0.175) < 0.6 and cross.y > 0.6 and cross.y < 1.9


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
	# The camp's straw, darker: by the lantern it shone brighter than the masks.
	var straw := tuft.surface_get_material(0).duplicate() as StandardMaterial3D
	straw.albedo_color = straw.albedo_color.darkened(0.45)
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
		holder.material_override = straw
		holder.layers = RefugeCamp.LAYERS
		holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(holder)
		var cover := MultiMeshInstance3D.new()
		cover.multimesh = many
		cover.layers = WorldView.ACCENT_LAYER
		cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cover.material_override = WorldView.cover_material()
		holder.add_child(cover)
		_things.append([holder, middle, 0.0, true])
	scene.free()


func _lights() -> void:
	_spill = OmniLight3D.new()
	_spill.name = "LanternSpill"
	_spill.light_color = Color(1.0, 0.72, 0.45)
	_spill.omni_range = SPILL_RANGE
	# Nearly even: with the natural fall-off, the ground under the window burned
	# white before the light reached the fence.
	_spill.omni_attenuation = 0.45
	_spill.light_volumetric_fog_energy = 0.5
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
