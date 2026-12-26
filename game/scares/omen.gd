# The carriage feels what comes before the player does (card #203; docs/lore.md, the
# living carriage; felt in the trial stretch of card #153): its wood creaks low, from
# one wall and the next, dust falls and the flame shrinks, and seconds after it
# something is there. Whoever learns to listen has that time.
# The same for whoever comes, a human or not: it warns that something comes, never what.
# Left out on purpose: the carriage that is wrong, or that warns of nothing.
class_name Omen
extends RefCounted

## The wood creaks, from this spot of the cabin. The carriage shows it, for who plays
## without sound (game/carriage/carriage.gd).
signal creaked(index: int, at: Vector3)

## Seconds from the first creak to what comes, and when each creak sounds.
const WARNS := 3.4
const CREAKS: Array[float] = [0.0, 0.8, 1.5]
const WALLS: Array[Vector3] = [Vector3(-1.2, 1.0, 2.6), Vector3(1.2, 1.0, 1.4), Vector3(0.0, 1.9, 0.5)]
## With less than this left when a knock is first felt there is no warning: it would
## creak over what it warns of.
const LEAST := 2.0

var _what := Callable()
var _time := 0.0
var _creaks := 0
# The same for the knock on its way, and how long was left of it.
var _knock_creaks := 0
var _knock_left := INF


## Whether something was warned of and is still to come. A knock comes by itself.
func busy() -> bool:
	return _what.is_valid()


## Warns, and then does it.
func of(what: Callable) -> void:
	_what = what
	_time = 0.0
	_creaks = 0


func call_off() -> void:
	_what = Callable()


func advance(delta: float) -> void:
	if not busy():
		return
	while _creaks < CREAKS.size() and _time >= CREAKS[_creaks]:
		creaked.emit(_creaks, WALLS[_creaks])
		_creaks += 1
	_time += delta
	if _time >= WARNS:
		var what := _what
		call_off()
		what.call()


## A knock is so many seconds away, or INF. The creaks follow the time of the run, which
## a scene may stop, and not the frames': with the knock gone, they are too.
func feel_knock(left: float) -> void:
	if left > _knock_left or left > WARNS:
		_knock_creaks = 0
	var first := _knock_left > WARNS or left > _knock_left
	_knock_left = left
	if first and left < LEAST:
		_knock_creaks = CREAKS.size()
	if _knock_creaks < CREAKS.size() and left <= WARNS - CREAKS[_knock_creaks]:
		creaked.emit(_knock_creaks, WALLS[_knock_creaks])
		_knock_creaks += 1
