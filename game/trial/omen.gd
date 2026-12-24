# The carriage feels what comes before the player does (card #203): its wood creaks low,
# from one wall and the next, dust falls and the flame shrinks, and seconds after it
# something is there. The same for whoever comes, a human or not.
# Throwaway, as the whole of game/trial.
class_name Omen
extends RefCounted

## Seconds from the first creak to what comes, and when each creak sounds.
const WARNS := 3.4
const CREAKS: Array[float] = [0.0, 0.8, 1.5]
const PITCH := 0.55
const DB := 7.0
const WALLS: Array[Vector3] = [Vector3(-1.2, 1.0, 2.6), Vector3(1.2, 1.0, 1.4), Vector3(0.0, 1.9, 0.5)]
const GUST := 0.9

var _what := Callable()
# Asked for while one is on its way: each has its own warning, after it.
var _next: Array[Callable] = []
var _time := 0.0
var _creaked := 0
var _sounds: GameSounds
var _carriage: Node3D


func _init(carriage: Node3D, sounds: GameSounds) -> void:
	_carriage = carriage
	_sounds = sounds


func busy() -> bool:
	return _what.is_valid()


## Warns, then does it. What was already on its way comes first.
func of(what: Callable) -> void:
	if busy():
		_next.append(what)
		return
	_what = what
	_time = 0.0
	_creaked = 0


func call_off() -> void:
	_next.clear()
	_what = Callable()


func advance(delta: float) -> void:
	if not busy():
		return
	_time += delta
	while _creaked < CREAKS.size() and _time >= CREAKS[_creaked]:
		var creak := _sounds.play(GameSounds.ROOF_LEAN, WALLS[_creaked], DB)
		if creak != null:
			creak.set(&"pitch_scale", PITCH + 0.05 * _creaked)
		(_carriage.get(&"_flicker") as FlameFlicker).blow(GUST)
		_carriage.call(&"tremble", 0.5, true)
		_creaked += 1
	if _time >= WARNS:
		var what := _what
		_what = Callable()
		what.call()
		if not _next.is_empty():
			of(_next.pop_front())
