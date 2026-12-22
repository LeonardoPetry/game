# A stop in 3D (StopModelDef, card #184), in the place of its painting: its pieces
# (tools/blender/stops.py), its small lights and flames. It lives in the
# painting's space (StopView.Painting): x along it, -z away from the carriage. What
# the hook and the periscope aim at stays the painting's plane, so the rules of the
# search do not change: the finds hang on it, where the model has something to
# hold them (StopFindDef.model_at).
class_name StopModel
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
const RoadView := preload("res://game/stage/road_view.gd")
## The paint of a model generated in Tripo, by its name.
const COATS := "res://assets/graphics/stop/models/%s.png"
## How a light carried round its place goes (StopLightDef.Burn.ORBIT).
const ORBIT_REACH := 1.9
const ORBIT_SECONDS := 18.0

# The materials of the generated models, by the name of their texture.
static var _coats: Dictionary[String, StandardMaterial3D] = {}

## How much of it is there, from 0 to 1, as it comes in (StopView.Painting).
var presence := 1.0

var _lights: Array[OmniLight3D] = []
var _energies: Array[float] = []
var _burns: Array[StopLightDef.Burn] = []
var _middles: Array[Vector3] = []
# The glass of the window someone passes behind, or null.
var _window: StandardMaterial3D
var _time := 0.0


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
		WorldView.cover_accent(mesh)
	return model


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
