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
## With less than this left there is no warning: it would creak over what it warns of.
const LEAST := 2.0

var _busy := false
var _what := Callable()
var _time := 0.0
var _creaks := 0


func busy() -> bool:
	return _busy


## Warns, and then does it. What comes by itself, as a knock does, needs nothing done.
func of(what := Callable()) -> void:
	if _busy:
		return
	_busy = true
	_what = what
	_time = 0.0
	_creaks = 0


## What it was to do is not to be done: a knock comes all the same.
func forget() -> void:
	if _what.is_valid():
		call_off()


func call_off() -> void:
	_busy = false
	_what = Callable()


func advance(delta: float) -> void:
	if not _busy:
		return
	while _creaks < CREAKS.size() and _time >= CREAKS[_creaks]:
		creaked.emit(_creaks, WALLS[_creaks])
		_creaks += 1
	_time += delta
	if _time >= WARNS:
		var what := _what
		call_off()
		if what.is_valid():
			what.call()
