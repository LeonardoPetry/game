# A stop in 3D (StopModelDef, card #184), in the place of its painting: its pieces
# (tools/blender/stops.py), its small lights and flames. It lives in the
# painting's space (StopView.Painting): x along it, -z away from the carriage. What
# the hook and the periscope aim at stays the painting's plane, so the rules of the
# search do not change: the finds hang on it, where the model has something to
# hold them (StopFindDef.model_at), but for one tied to the piece that turns (card
# #175), which goes round with it.
class_name StopModel
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
const RoadView := preload("res://game/stage/road_view.gd")
## The paint of a model generated in Tripo, by its name.
const COATS := "res://assets/graphics/stop/models/%s.png"
## How a light carried round its place goes (StopLightDef.Burn.ORBIT).
const ORBIT_REACH := 1.9
const ORBIT_SECONDS := 18.0
const CREAK := preload("res://assets/audio/ambience/creak.wav")
## What rides on the piece that turns (its generated models: the horses) rises and
## falls this far, in metres, this many times a turn.
const RIDERS := "tripo_"
const RISE := 0.09
const RISES := 3.0
## What the wind takes (FindDef.blown, card #211): how it beats, how far it is
## dragged from, in metres along the stop, in how many seconds, and what it does
## on the way.
const WIND := preload("res://game/stop/wind.gdshader")
const BLOWN_FROM := -4.5
const BLOWN_SECONDS := 2.6
const BLOWN_HOPS := 3.0
const BLOWN_HEIGHT := 0.45

# The materials of the generated models, by the name of their texture.
static var _coats: Dictionary[String, StandardMaterial3D] = {}

## How much of it is there, from 0 to 1, as it comes in (StopView.Painting).
var presence := 1.0

var _lights: Array[OmniLight3D] = []
var _energies: Array[float] = []
var _burns: Array[StopLightDef.Burn] = []
var _middles: Array[Vector3] = []
var _flames: Array[MeshInstance3D] = []
# The glass of the window someone passes behind, or null.
var _window: StandardMaterial3D
var _time := 0.0
# The piece that turns, or null; what turns of it, as [node, where it rests, its
# phase in the rise or NAN]; the lights that hang on it; its creak and its music.
var _ring: Node3D
var _turning: Array[Array] = []
var _hung: Array[int] = []
var _creak: AudioStreamPlayer3D
var _music: CarouselMusic


func _init(def: StopModelDef) -> void:
	name = "Model"
	for piece: StopPieceDef in def.pieces:
		_stand(piece)
	for light: StopLightDef in def.lights:
		_light(light)
	for at: Vector3 in def.flames:
		_burn(at)


## A find in 3D, its middle where its picture's is.
static func find_model(find: FindDef) -> Node3D:
	var model := find.model.instantiate() as Node3D
	model.name = "Solid"
	for mesh: MeshInstance3D in RefugeCamp.meshes_of(model):
		mesh.layers = RefugeCamp.LAYERS
		dress(mesh)
		if find.blown:
			_give_to_the_wind(mesh)
		WorldView.cover_accent(mesh)
	return model


## Where what the wind drags in is, from its place, at this share of the way: in
## hops along the ground, tumbling, and slower as it comes up against something.
static func blown_at(share: float) -> Transform3D:
	var way := 1.0 - pow(1.0 - share, 1.6)
	var left := 1.0 - way
	var hop := absf(sin(way * PI * BLOWN_HOPS)) * BLOWN_HEIGHT * left
	return Transform3D(Basis(Vector3.BACK, left * TAU * 1.5), Vector3(BLOWN_FROM * left, hop, 0.0))


## The piece the others stand about: at the theater, its booth.
func first_piece() -> Node3D:
	for node: Node in get_children():
		if node.has_meta(&"piece"):
			return node as Node3D
	return null


## Whether a piece of it goes round.
func turns() -> bool:
	return _ring != null


## Turns it this share of a turn from where it rests; speed, from 0 to 1 of the
## full one, is how loud it creaks, and seconds, how long it took to get there: none when
## it is only put there. Its music keeps to it.
func turn(share: float, speed: float, seconds := 0.0) -> void:
	if _ring == null:
		return
	var angle := TAU * share
	var spin := Transform3D(Basis(Vector3.UP, angle))
	for entry: Array in _turning:
		var node: Node3D = entry[0]
		node.transform = spin * (entry[1] as Transform3D)
		var phase: float = entry[2]
		if not is_nan(phase):
			node.position.y += RISE * (sin(angle * RISES + phase) - sin(phase))
	for index: int in _hung:
		_lights[index].position = _ring.position + (_middles[index] - _ring.position).rotated(Vector3.UP, angle)
	_creak.volume_db = linear_to_db(maxf(speed, 0.001)) - 4.0
	if _creak.is_inside_tree() and _creak.playing != (speed > 0.02):
		_creak.playing = speed > 0.02
	_music.follow(share, seconds)


## Whether its music is on: from when it sets off until it comes to rest.
func plays() -> bool:
	return _music != null and _music.playing


## Where a find tied to the piece that turns is now, in the painting's space.
func tied(entry: StopFindDef) -> Vector3:
	var carrier := _ring.get_node(NodePath(entry.tied_to)) as Node3D
	return _ring.transform * (carrier.transform * entry.tied_at)


## Stands every piece on the road's hills (the ground is level under a stop, see
## RoadView.keep_clear); `along` is where the carriage will
## stand on the loop, and `view` turns the painting's space into the carriage's.
func settle(view: Transform3D, along: float) -> void:
	for piece: Node in get_children():
		if piece.has_meta(&"piece"):
			var at := view * (piece as Node3D).position
			(piece as Node3D).position.y = Stage.GROUND_HEIGHT + RoadView.hill_at(at.x, at.z + along) - 0.03


func _process(delta: float) -> void:
	_time += delta
	for index: int in _lights.size():
		var strength := 1.0 + 0.14 * sin(_time * 9.3 + index * 1.7) + 0.09 * sin(_time * 16.1 + index)
		match _burns[index]:
			StopLightDef.Burn.ORBIT:
				strength = 1.0 + 0.06 * sin(_time * 7.1)
				var turn := _time / ORBIT_SECONDS * TAU
				_lights[index].position = _middles[index] + Vector3(cos(turn), 0.0, sin(turn)) * ORBIT_REACH
			StopLightDef.Burn.DYING:
				strength *= failing(_time)
			StopLightDef.Burn.EMBER:
				strength = 1.0 + 0.22 * sin(_time * 0.9 + index) + 0.05 * sin(_time * 6.7)
			StopLightDef.Burn.PASSED:
				strength *= 1.0 - 0.8 * passing(_time)
				if _window != null:
					_window.albedo_color = RefugeCamp.RED_LIVE.darkened(0.65 * passing(_time))
		_lights[index].light_energy = _energies[index] * strength * presence
	for flame: MeshInstance3D in _flames:
		flame.visible = presence > 0.0
		flame.scale = Vector3.ONE * maxf(presence, 0.01)


## How much of a dying lamp is left now. Never out: a find may lie by it.
static func failing(time: float) -> float:
	var weak := smoothstep(0.35, 0.9, sin(time * 0.53) * sin(time * 0.29 + 1.0) + 0.35 * sin(time * 1.7))
	var sputter := 0.5 + 0.5 * signf(sin(time * 23.0) + sin(time * 37.0) - 0.3)
	return lerpf(1.0, 0.18 + 0.3 * sputter, weak)


## How much whoever is in the lit wagon stands before its window now.
static func passing(time: float) -> float:
	var at := fposmod(time, 13.0)
	return smoothstep(7.0, 7.5, at) * (1.0 - smoothstep(8.6, 9.3, at))


func _stand(def: StopPieceDef) -> void:
	var piece := def.model.instantiate() as Node3D
	piece.position = Vector3(def.at.x, Stage.GROUND_HEIGHT, def.at.y)
	piece.rotation.y = def.turn
	piece.scale = Vector3.ONE * def.size
	piece.set_meta(&"piece", true)
	add_child(piece)
	if def.turns:
		_set_turning(piece, def.stays)
	for mesh: MeshInstance3D in RefugeCamp.meshes_of(piece):
		mesh.layers = RefugeCamp.LAYERS
		if mesh.name.begins_with("red_"):
			var red := _curtain() if def.red == StopPieceDef.Red.CLOTH else _shining(RefugeCamp.RED_LIVE)
			mesh.material_override = red
			if def.red == StopPieceDef.Red.WINDOW:
				_window = red
			WorldView.mark_accent(mesh)
		else:
			dress(mesh)
			WorldView.cover_accent(mesh)


func _set_turning(piece: Node3D, stays: Array[StringName]) -> void:
	_ring = piece
	for node: Node in piece.get_children():
		if node is Node3D and not stays.has(StringName(node.name)):
			var phase := node.get_index() * 2.1 if String(node.name).begins_with(RIDERS) else NAN
			_turning.append([node, (node as Node3D).transform, phase])
	_creak = AudioStreamPlayer3D.new()
	_creak.name = "Creak"
	_creak.stream = CREAK
	_creak.bus = &"Exterior"
	_creak.pitch_scale = 0.62
	_creak.unit_size = 14.0
	# Never louder than its own volume, however near.
	_creak.max_db = 0.0
	piece.add_child(_creak)
	_music = CarouselMusic.new()
	piece.add_child(_music)


func _light(def: StopLightDef) -> void:
	var light := OmniLight3D.new()
	light.light_color = def.color
	light.light_energy = def.energy
	light.omni_range = def.reach
	light.position = def.at + Vector3(0.0, Stage.GROUND_HEIGHT, 0.0)
	light.omni_attenuation = 1.2
	# The mist by the lights would hide the stop from the window.
	light.light_volumetric_fog_energy = 0.6
	light.light_cull_mask = RefugeCamp.CAMP_LAYER
	light.shadow_enabled = _lights.is_empty()
	add_child(light)
	_lights.append(light)
	_energies.append(def.energy)
	_burns.append(def.burn)
	_middles.append(light.position)
	if def.turns:
		_hung.append(_lights.size() - 1)


func _burn(at: Vector3) -> void:
	var flame := MeshInstance3D.new()
	var drop := SphereMesh.new()
	drop.radius = 0.028
	drop.height = 0.13
	flame.mesh = drop
	flame.material_override = _shining(Color(1.0, 0.82, 0.62))
	flame.position = at + Vector3(0.0, Stage.GROUND_HEIGHT, 0.0)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flame)
	_flames.append(flame)


static func _give_to_the_wind(mesh: MeshInstance3D) -> void:
	for surface: int in mesh.mesh.get_surface_count():
		var worn := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
		var material := ShaderMaterial.new()
		material.shader = WIND
		material.set_shader_parameter(&"tone", worn.albedo_color)
		mesh.set_surface_override_material(surface, material)


# A model generated in Tripo (tools/blender/tripo.py) wears a texture of its own,
# with hard pixels, named by its node: "tripo_horse_pale_3" wears tripo_horse_pale.
static func dress(mesh: MeshInstance3D) -> void:
	if not mesh.name.begins_with("tripo_"):
		return
	var coat := String(mesh.name).left(String(mesh.name).rfind("_"))
	if not _coats.has(coat):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(COATS % coat)
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.8
		_coats[coat] = material
	mesh.material_override = _coats[coat]


# The camp's red cloth, older and darker: whole, as large a red as this shone.
static func _curtain() -> StandardMaterial3D:
	var material := RefugeCamp.dyed()
	material.albedo_color = material.albedo_color.darkened(0.55)
	return material


static func _shining(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
