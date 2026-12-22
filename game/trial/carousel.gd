# The carousel's horses, going round its column in the dark (card #153): cut out of
# the stop's painting (game/trial/cut_carousel.py), which stays whole around them.
# They are flat, so each narrows as it turns its side away, and they pass behind
# the column where the painting is open. The mask is tied to the white one's pole,
# at the height of a rider's face; StopView shows it, as any find.
class_name TrialCarousel
extends Node3D

const BARE := preload("res://assets/graphics/trial/carousel_bare.png")
const WHITE := preload("res://assets/graphics/trial/horse_white.png")
const BROWN := preload("res://assets/graphics/trial/horse_brown.png")
const POLE := preload("res://assets/graphics/trial/pole.png")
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

var _metres: float
var _size: Vector2
var _horses: Array[MeshInstance3D] = []
var _poles: Array[MeshInstance3D] = []
var _creak := AudioStreamPlayer3D.new()


## panel makes one from a picture and a size, lit with the painting; metres is a
## pixel of it, and size is the painting's in pixels.
func _init(panel: Callable, metres: float, size: Vector2) -> void:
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
	_creak.stream = CREAK
	_creak.bus = &"Exterior"
	_creak.pitch_scale = 0.62
	_creak.unit_size = 14.0
	add_child(_creak)


## How far round it is, in radians, with the white horse in front at 0, and how
## fast it goes, from 0 to 1 of its full speed.
func turn(angle: float, speed: float) -> void:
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
		var bob := 3.0 * sin(at * 3.0 + index * 2.1)
		picture.position = _point(MIDDLE.x + RADIUS * sin(at), foot - HOOVES - height * 0.5 + bob, z + 0.005)
		picture.scale = Vector3(size * signf(ahead + 0.0001) * maxf(absf(ahead), NARROW), size, 1.0)
	_creak.volume_db = linear_to_db(maxf(speed, 0.001)) - 4.0
	if _creak.is_inside_tree() and _creak.playing != (speed > 0.02):
		_creak.playing = speed > 0.02


## Where a thing tied to the white horse's pole is, this many pixels over the floor.
func tied_at(angle: float, over: float) -> Vector3:
	var z := (APART + 0.02) * (1.0 if cos(angle) > 0.0 else -1.0)
	return _point(MIDDLE.x + RADIUS * sin(angle), foot_of(angle) - over * near_size(angle), z)


static func foot_of(angle: float) -> float:
	return MIDDLE.y + DEPTH * cos(angle)


static func near_size(angle: float) -> float:
	return lerpf(FAR_SIZE, 1.0, (cos(angle) + 1.0) * 0.5)


# A pixel of the painting, from the painting's middle.
func _point(x: float, y: float, z: float) -> Vector3:
	return Vector3((x - _size.x * 0.5) * _metres, (_size.y * 0.5 - y) * _metres, z)
