# The carousel's horses, going round its column in the dark (card #153): cut out of
# the stop's painting (game/trial/cut_carousel.py), which stays whole around them.
# They are flat, so each narrows as it turns its side away, and they pass behind
# the column where the painting is open. The mask is a model (tools/blender/mask.py)
# tied to the white one's pole at the height of a rider's face: it goes round facing
# outward and rises with the horse. StopView shows it, as any find; the rope that
# holds it is here, and what is wound on the pole stays when the hook takes it.
# With the road in 3D (card #184) the painted horses go, and the whole model turns:
# floor, poles and horses, with the mask tied to the pole of the horse that rests
# behind. Stopped, it is exactly the model as #184 made it.
class_name TrialCarousel
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
const BARE := preload("res://assets/graphics/trial/carousel_bare.png")
const WHITE := preload("res://assets/graphics/trial/horse_white.png")
const BROWN := preload("res://assets/graphics/trial/horse_brown.png")
const POLE := preload("res://assets/graphics/trial/pole.png")
const MASK := preload("res://assets/graphics/trial/mask.glb")
const MASK_PAINT := preload("res://assets/graphics/trial/mask_albedo.png")
const MaskShader := preload("res://game/trial/carousel_mask.gdshader")
const CREAK := preload("res://assets/audio/ambience/creak.wav")
const HORSES := 7
## In pixels of the painting: its middle, how far to each side a horse goes, where
## the feet are at the sides of the floor, and how much lower in front.
const MIDDLE := Vector2(315.0, 211.0)
const RADIUS := 112.0
const DEPTH := 6.0
const HOOVES := 4.0
const POLE_TOP := 103.0
## A horse seen from its end is not a line.
const NARROW := 0.42
const FAR_SIZE := 0.8
## In front of the painting and behind it, in metres.
const APART := 0.06
## How much of its depth the mask keeps there: whole, it would go through the painting.
const PRESSED := 0.1
## How high over the floor the mask is tied, in pixels.
const TIED_HEIGHT := 74.0
## Where the mask hangs from the hook that took it, in metres.
const FROM_HOOK := Vector3(0.0, -0.27, -0.06)

## In 3D: the horse with the mask and the one fallen on the ground, which stays, how
## high over the horse's hooves the mask is, its size (it hangs farther than the
## painting, and must look as large), and how far a horse rises.
const CARRIER := "tripo_horse_pale_2"
const FALLEN := "tripo_horse_pale_9"
const RIDER_FACE := 2.0
const SOLID_SIZE := 1.25
const RISE := 0.09

var _model: StopModel
var _ring: Node3D
# What turns: [node, where it rests on the ring, how it rises].
var _turning: Array[Array] = []
var _angle := PI
var _metres: float
var _size: Vector2
var _horses: Array[MeshInstance3D] = []
var _poles: Array[MeshInstance3D] = []
var _straps: MeshInstance3D
var _knots: MeshInstance3D
var _creak := AudioStreamPlayer3D.new()


## panel makes one from a picture and a size, lit with the painting; metres is a
## pixel of it, and size is the painting's in pixels. rope is the paint of the mask's
## rope, lit with the painting too.
func _init(panel: Callable, rope: Material, metres: float, size: Vector2) -> void:
	_metres = metres
	_size = size
	for index: int in HORSES:
		var picture: Texture2D = WHITE if index == 0 else BROWN
		var pole: MeshInstance3D = panel.call(POLE, POLE.get_size() * metres)
		var horse: MeshInstance3D = panel.call(picture, picture.get_size() * metres)
		add_child(pole)
		add_child(horse)
		_poles.append(pole)
		_horses.append(horse)
	_straps = piece("Straps", rope)
	_knots = piece("Knots", rope)
	add_child(_straps)
	add_child(_knots)
	_creak.stream = CREAK
	_creak.bus = &"Exterior"
	_creak.pitch_scale = 0.62
	_creak.unit_size = 14.0
	add_child(_creak)


## How far round it is, in radians, with the white horse in front at 0, and how
## fast it goes, from 0 to 1 of its full speed.
func turn(angle: float, speed: float) -> void:
	_angle = angle
	_turn_model()
	for index: int in HORSES:
		var at := angle + TAU * index / HORSES
		var ahead := cos(at)
		var size := near_size(at)
		var foot := foot_of(at)
		var top := POLE_TOP + 16.0 * (sin(at) ** 2 if ahead > 0.0 else 1.0)
		var pole_height := foot - top
		var z := (APART if ahead > 0.0 else -APART) * (0.4 + 0.6 * absf(ahead))
		_poles[index].position = _point(MIDDLE.x + RADIUS * sin(at), (foot + top) * 0.5, z)
		_poles[index].scale = Vector3(size, pole_height / POLE.get_height(), 1.0)
		var picture := _horses[index]
		var height := (picture.mesh as QuadMesh).size.y / _metres * size
		var bob := _bob(at, index)
		picture.position = _point(MIDDLE.x + RADIUS * sin(at), foot - HOOVES - height * 0.5 + bob, z + 0.005)
		picture.scale = Vector3(size * signf(ahead + 0.0001) * maxf(absf(ahead), NARROW), size, 1.0)
	for rope: MeshInstance3D in [_straps, _knots]:
		tie(rope, angle)
	_creak.volume_db = linear_to_db(maxf(speed, 0.001)) - 4.0
	if _creak.is_inside_tree() and _creak.playing != (speed > 0.02):
		_creak.playing = speed > 0.02


## Shows the model's horses or, with null, the painted ones.
func stand(model: StopModel) -> void:
	_model = model
	_turning.clear()
	for picture: MeshInstance3D in _horses + _poles:
		picture.visible = model == null
	if model == null:
		return
	_ring = model.find_child("carousel*", false, false) as Node3D
	for node: Node in _ring.get_children():
		if node.name != FALLEN:
			var horse := String(node.name).begins_with("tripo_horse")
			_turning.append([node, (node as Node3D).transform, float(node.get_index()) * 2.1 if horse else NAN])
	_turn_model()


func _turn_model() -> void:
	if _model == null:
		return
	var spin := Transform3D(Basis(Vector3.UP, _angle - PI))
	for entry: Array in _turning:
		var node: Node3D = entry[0]
		node.transform = spin * (entry[1] as Transform3D)
		var phase: float = entry[2]
		if not is_nan(phase):
			node.position.y += RISE * (sin(_angle * 3.0 + phase) - sin(PI * 3.0 + phase))
	_model.carry_lights(_ring.position, _angle - PI)
	for rope: MeshInstance3D in [_straps, _knots]:
		tie(rope, _angle)


## Where the mask is tied to the white horse's pole.
func tied_at(angle: float) -> Vector3:
	if _model != null:
		return _ring.transform * ((_ring.get_node(CARRIER) as Node3D).transform * Vector3(0.0, RIDER_FACE, 0.0)) - position
	return _point(MIDDLE.x + RADIUS * sin(angle), foot_of(angle) - TIED_HEIGHT * near_size(angle) + _bob(angle, 0), _poles[0].position.z)


## Puts a piece of the mask on the pole, facing out of the carousel.
func tie(mesh: MeshInstance3D, angle: float) -> void:
	if _model != null:
		face(mesh, angle, SOLID_SIZE)
	else:
		face(mesh, angle, near_size(angle), PRESSED)
	mesh.position = tied_at(angle)


## Whether the mask is there, and the straps with it.
func hold(held: bool) -> void:
	_straps.visible = held


## Turns a piece of the mask this far from the carriage.
static func face(mesh: MeshInstance3D, angle: float, size := 1.0, depth := 1.0) -> void:
	mesh.basis = Basis.from_scale(Vector3(size, size, size * depth)) * Basis(Vector3.UP, angle)
	(mesh.material_override as ShaderMaterial).set_shader_parameter(&"turn", angle)


## One piece of the model: "Mask", "Straps" or "Knots".
static func piece(part: String, paint: Material) -> MeshInstance3D:
	var model := MASK.instantiate()
	var mesh := MeshInstance3D.new()
	mesh.name = part
	mesh.mesh = (model.find_child(part, true, false) as MeshInstance3D).mesh
	mesh.material_override = paint
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.free()
	return mesh


static func mask_paint(tint: Color, fog: StageDef) -> ShaderMaterial:
	var material := Stage.panel_material(MASK_PAINT, tint, fog)
	material.shader = MaskShader
	return material


# How much lower than its middle a horse is, in pixels.
static func _bob(angle: float, index: int) -> float:
	return 3.0 * sin(angle * 3.0 + index * 2.1)


static func foot_of(angle: float) -> float:
	return MIDDLE.y + DEPTH * cos(angle)


static func near_size(angle: float) -> float:
	return lerpf(FAR_SIZE, 1.0, (cos(angle) + 1.0) * 0.5)


# A pixel of the painting, from the painting's middle.
func _point(x: float, y: float, z: float) -> Vector3:
	return Vector3((x - _size.x * 0.5) * _metres, (_size.y * 0.5 - y) * _metres, z)
