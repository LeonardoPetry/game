# How a run begins (card #181; docs/run.md, section 6): the cabin is dark, with only the
# lantern's flame in sight, then its light finds the playbill, which says what the run is
# for, and only then the cabin. The player walks and looks all the while.
# Only the screen's (docs/arquitetura.md, section 2): the core's lantern burns from the
# start, and the carriage asks here how much of its light shows. Taking the lantern down
# starts the rest at once, or the player would carry a light that lights nothing.
# The numbers are a Proposta until both have seen it.
# Left out on purpose: a scene, words, and holding the player still.
class_name FirstLight
extends SpotLight3D

## Seconds in the dark, for the light to rise on the playbill, for it to stay alone there,
## and for the cabin to come after it.
const FINDS := 1.2
const RISES := 1.4
const STAYS := 1.6
const OPENS := 2.0
const ENERGY := 5.0
## Half the opening of the beam: the playbill and little of the wall.
const NARROW := 19.0

var _time := INF
# How much the beam had risen when the cabin was called for: it only fades from there.
var _beam_top := 1.0
var _lantern: Node3D
var _playbill: Node3D
var _carriage: Node3D


func _init(carriage: Node3D, lantern: Node3D, playbill: Node3D) -> void:
	name = "FirstLight"
	_carriage = carriage
	_lantern = lantern
	_playbill = playbill
	spot_range = 3.0
	spot_angle = NARROW
	spot_angle_attenuation = 1.4
	light_energy = 0.0
	visible = false


## The run begins now.
func begin() -> void:
	_time = 0.0
	_beam_top = 1.0
	visible = true
	look_at_from_position(_lantern.global_position, _playbill.global_position)


func busy() -> bool:
	return _time < FINDS + RISES + STAYS + OPENS


## How much of the cabin's light shows, from 0 to 1.
func cabin() -> float:
	return smoothstep(0.0, 1.0, (_time - FINDS - RISES - STAYS) / OPENS) if busy() else 1.0


## How much of the light is on the playbill alone.
func beam() -> float:
	return _beam_top * smoothstep(0.0, 1.0, (_time - FINDS) / RISES) * (1.0 - cabin()) if busy() else 0.0


## Moves it on by this many seconds. Public for the tests.
func advance(seconds: float) -> void:
	if not busy():
		return
	if _carriage.get(&"lantern_in_hand") and _time < FINDS + RISES + STAYS:
		_beam_top = beam()
		_time = FINDS + RISES + STAYS
	_time += seconds
	light_energy = ENERGY * beam()
	visible = busy()
