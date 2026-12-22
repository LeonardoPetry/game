# PROTOTYPE (card #184), not for main: a stop in 3D in the place of its painting
# (tools/blender/stops.py), with its own small lights. It lives in the painting's
# space (StopView.Painting): x along it, -z away from the carriage. What the hook
# and the periscope aim at stays the painting's plane, 8 m off, so the rules of the
# search do not change: the finds hang on that plane, where the model has
# something to hold them (SPOTS).
class_name StopModel
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
const RoadView := preload("res://game/stage/road_view.gd")
const MODELS := "res://assets/graphics/stop/models/%s.glb"
const CAMP := "res://assets/graphics/refuge/%s.glb"
## The finds in 3D (tools/blender/finds.py), by the last word of their id.
const FINDS := "res://assets/graphics/finds/%s.glb"
const CANDLE := Color(1.0, 0.62, 0.34)
const LAMP := Color(1.0, 0.42, 0.28)
## How a light burns, which gives each stop a mood of its own. FLICKER: a flame.
## ORBIT: carried slowly round the middle of the stop, so what stands about it
## sweeps the ground with its shadow. DYING: a lamp at its last oil, which fails
## and comes back. EMBER: breathes. PASSED: someone crosses before it now and then.
enum Burn { FLICKER, ORBIT, DYING, EMBER, PASSED }
const ORBIT_REACH := 1.9
const ORBIT_SECONDS := 18.0
## Of each stop: its pieces [model, x, z, turn, size], its lights [colour, energy,
## range, where, how it burns (Burn)] and flames [where], and the clear ground it needs [x, z, radius].
const STOPS := {
	&"stop.feira.mask_theater": {
		"pieces": [["mask_theater", 0.0, -9.25, 0.0, 1.0]],
		"lights": [
			# Footlights: the masks are lit from under the chin.
			[CANDLE, 3.8, 5.4, Vector3(-0.5, 0.42, -7.0), Burn.FLICKER],
			[CANDLE, 1.6, 4.0, Vector3(0.55, 2.3, -7.9), Burn.FLICKER], [LAMP, 1.4, 3.0, Vector3(0.0, 2.4, -9.0), Burn.EMBER],
		],
		"flames": [Vector3(0.55, 2.03, -8.25)],
		"clear": [[0.0, -8.5, 4.8]],
	},
	&"stop.feira.carousel": {
		"pieces": [["carousel", 0.0, -12.8, 0.0, 1.0]],
		"lights": [
			[CANDLE, 9.0, 10.0, Vector3(0.0, 2.5, -12.8), Burn.ORBIT],
			[LAMP, 2.2, 5.0, Vector3(-2.1, 2.8, -9.8), Burn.FLICKER], [LAMP, 2.2, 5.0, Vector3(2.1, 2.8, -9.8), Burn.FLICKER],
		],
		"flames": [],
		"clear": [[0.0, -12.0, 6.6]],
	},
	&"stop.feira.ferris_wheel": {
		"pieces": [["ferris_wheel", 1.9, -14.0, -0.35, 1.0], ["booth", -2.6, -9.4, 0.3, 1.0]],
		"lights": [
			# From behind the wheel: it and whoever stands before it are shapes.
			[LAMP, 16.0, 15.0, Vector3(2.4, 1.6, -17.2), Burn.EMBER],
			[LAMP, 7.0, 6.0, Vector3(-2.4, 1.5, -8.0), Burn.DYING], [LAMP, 2.0, 2.5, Vector3(-2.6, 1.7, -9.3), Burn.DYING],
		],
		"flames": [],
		"clear": [[1.9, -14.0, 6.4], [-2.6, -9.0, 2.4]],
	},
	&"stop.feira.camp": {
		"pieces": [
			["wagon", 4.4, -10.2, -0.55, 1.0], ["wagon", 6.6, -15.2, -0.9, 0.95], ["wagon_lit", 1.8, -16.6, -0.1, 1.0],
			["wagon", -2.9, -15.0, 0.45, 0.95], ["wagon", -4.2, -12.0, 0.75, 1.0],
			[CAMP % "fire_pit", 0.1, -10.3, 0.3, 1.0], [CAMP % "log_seat_0", 1.5, -11.2, 0.9, 1.0], [CAMP % "log_seat_1", -1.4, -11.3, -0.8, 1.0],
			[CAMP % "crate", 2.3, -8.9, 0.4, 1.0], [CAMP % "sacks", -2.2, -9.3, 1.9, 1.0], [CAMP % "barrel", 5.9, -8.6, 0.0, 1.0],
		],
		"lights": [[LAMP, 5.0, 7.0, Vector3(2.6, 2.4, -14.7), Burn.PASSED], [CANDLE, 2.6, 4.5, Vector3(0.1, 0.4, -10.3), Burn.EMBER]],
		"flames": [],
		"clear": [[1.0, -13.0, 8.0], [4.4, -10.2, 3.2], [-3.6, -12.6, 3.2]],
	},
}
## Where each find hangs on the plane, from the ground up, in metres: x and y.
const SPOTS := {
	&"stop.feira.mask_theater": {&"find.mask": Vector2(-0.28, 1.2), &"find.page": Vector2(0.4, 0.16), &"find.medicine": Vector2(-0.25, 1.86)},
	&"stop.feira.carousel": {&"find.candles": Vector2(-1.9, 0.16), &"find.medicine": Vector2(3.1, 0.18), &"find.page": Vector2(0.2, 1.9)},
	&"stop.feira.ferris_wheel": {&"find.lamp_oil": Vector2(0.4, 0.2), &"find.food": Vector2(-2.3, 1.2), &"find.page": Vector2(4.2, 4.55)},
	&"stop.feira.camp": {&"find.food": Vector2(-0.8, 0.18), &"find.lamp_oil": Vector2(-3.0, 0.2), &"find.candles": Vector2(3.6, 0.55)},
}

# The materials of the generated models, by the name of their texture.
static var _coats: Dictionary[String, StandardMaterial3D] = {}

var _lights: Array[OmniLight3D] = []
var _energies: Array[float] = []
var _burns: Array[Burn] = []
var _middles: Array[Vector3] = []
# The glass of the window someone passes behind, or null.
var _window: StandardMaterial3D
var _time := 0.0


## The model of this stop, or null when it has none.
static func of(id: StringName) -> StopModel:
	if not STOPS.has(id):
		return null
	var model := StopModel.new()
	model.name = "Model"
	model._build(STOPS[id])
	return model


## Where a find hangs, in the painting's space, or INF for where it was painted.
static func spot(stop: StringName, find: StringName, plane: float) -> Vector3:
	var at: Vector2 = (SPOTS.get(stop, {}) as Dictionary).get(find, Vector2.INF)
	return Vector3(at.x, Stage.GROUND_HEIGHT + at.y, plane) if at != Vector2.INF else Vector3.INF


## A find in 3D, its middle where its picture's is, or null when it has none.
static func find_model(find: StringName) -> Node3D:
	var path := FINDS % String(find).get_slice(".", 1)
	if not ResourceLoader.exists(path):
		return null
	var model := (load(path) as PackedScene).instantiate() as Node3D
	model.name = "Solid"
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.append(model)
	for mesh: MeshInstance3D in meshes:
		mesh.layers = RefugeCamp.LAYERS
		dress(mesh)
		WorldView.cover_accent(mesh)
	return model


## The ground this stop keeps clear of the road's things, [x, z, radius] each.
static func clearings(id: StringName) -> Array:
	return (STOPS.get(id, {}) as Dictionary).get("clear", [])


## Stands every piece on the road's relief; `along` is where the carriage will
## stand on the loop, and `view` turns the painting's space into the carriage's.
func settle(view: Transform3D, along: float) -> void:
	for piece: Node in get_children():
		if piece.has_meta(&"piece"):
			var at := view * (piece as Node3D).position
			(piece as Node3D).position.y = Stage.GROUND_HEIGHT + RoadView.height_at(at.x, at.z + along) - 0.03


## Takes the lamps that hang on what turns (card #153) round with it.
func carry_lights(middle: Vector3, angle: float) -> void:
	for index: int in _lights.size():
		if _burns[index] != Burn.ORBIT:
			_lights[index].position = middle + (_middles[index] - middle).rotated(Vector3.UP, angle)


func _process(delta: float) -> void:
	_time += delta
	for index: int in _lights.size():
		var strength := 1.0 + 0.14 * sin(_time * 9.3 + index * 1.7) + 0.09 * sin(_time * 16.1 + index)
		match _burns[index]:
			Burn.ORBIT:
				strength = 1.0 + 0.06 * sin(_time * 7.1)
				var turn := _time / ORBIT_SECONDS * TAU
				_lights[index].position = _middles[index] + Vector3(cos(turn), 0.0, sin(turn)) * ORBIT_REACH
			Burn.DYING:
				strength *= failing(_time)
			Burn.EMBER:
				strength = 1.0 + 0.22 * sin(_time * 0.9 + index) + 0.05 * sin(_time * 6.7)
			Burn.PASSED:
				strength *= 1.0 - 0.8 * passing(_time)
				if _window != null:
					_window.albedo_color = RefugeCamp.RED_LIVE.darkened(0.65 * passing(_time))
		_lights[index].light_energy = _energies[index] * strength


## How much of a dying lamp is left now. Never out: a find may lie by it.
static func failing(time: float) -> float:
	var weak := smoothstep(0.35, 0.9, sin(time * 0.53) * sin(time * 0.29 + 1.0) + 0.35 * sin(time * 1.7))
	var sputter := 0.5 + 0.5 * signf(sin(time * 23.0) + sin(time * 37.0) - 0.3)
	return lerpf(1.0, 0.18 + 0.3 * sputter, weak)


## How much whoever is in the lit wagon stands before its window now.
static func passing(time: float) -> float:
	var at := fposmod(time, 13.0)
	return smoothstep(7.0, 7.5, at) * (1.0 - smoothstep(8.6, 9.3, at))


func _build(def: Dictionary) -> void:
	for entry: Array in def["pieces"]:
		var path: String = entry[0]
		var piece := (load(path if path.begins_with("res://") else MODELS % path) as PackedScene).instantiate() as Node3D
		piece.position = Vector3(entry[1], Stage.GROUND_HEIGHT, entry[2])
		piece.rotation.y = entry[3]
		piece.scale = Vector3.ONE * float(entry[4])
		piece.set_meta(&"piece", true)
		add_child(piece)
		var meshes := piece.find_children("*", "MeshInstance3D", true, false)
		if piece is MeshInstance3D:
			meshes.append(piece)
		for node: Node in meshes:
			var mesh := node as MeshInstance3D
			mesh.layers = RefugeCamp.LAYERS
			if mesh.name.begins_with("red_"):
				# The theatre's red is a curtain; every other stop's is a lamp's glass.
				var glass := _curtain() if path == "mask_theater" else _shining(RefugeCamp.RED_LIVE)
				mesh.material_override = glass
				if path == "wagon_lit":
					_window = glass
				WorldView.mark_accent(mesh)
			else:
				dress(mesh)
				WorldView.cover_accent(mesh)
	for entry: Array in def["lights"]:
		var light := OmniLight3D.new()
		light.light_color = entry[0]
		light.light_energy = entry[1]
		light.omni_range = entry[2]
		light.position = (entry[3] as Vector3) + Vector3(0.0, Stage.GROUND_HEIGHT, 0.0)
		light.omni_attenuation = 1.2
		# The mist by the lights would hide the stop from the window.
		light.light_volumetric_fog_energy = 0.6
		light.light_cull_mask = RefugeCamp.CAMP_LAYER
		light.shadow_enabled = _lights.is_empty()
		add_child(light)
		_lights.append(light)
		_energies.append(light.light_energy)
		_burns.append(entry[4])
		_middles.append(light.position)
	for at: Vector3 in def["flames"]:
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
		material.albedo_texture = load(MODELS.get_basename() % coat + ".png")
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.8
		_coats[coat] = material
	mesh.material_override = _coats[coat]


# The camp's red cloth, older and darker: whole, as large a red as this shone.
static func _curtain() -> StandardMaterial3D:
	var material := RefugeCamp._dyed()
	material.albedo_color = material.albedo_color.darkened(0.55)
	return material


static func _shining(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
