# The tug on the hook's rope (card #56; docs/brainstorm.md, "Paradas"): how well
# the player pulls against whatever holds it, measured from 0 to 1 for
# InsistHook. Pulling tightens the rope and easing slackens it; something alive
# pulls too, in a steady rhythm the player can watch before insisting. The
# quality is the share of the tug with the rope neither slack nor about to snap,
# and zero if it snaps.
#
# It is skill, so it is measured on the screen and only its result goes to the
# core (docs/arquitetura.md, section 2); with no Node and no input, so the tests
# play it.
# Left out on purpose: how the rope looks (game/stop/hook_view.gd).
class_name RopePlay
extends RefCounted

const SECONDS := 4.0
## The tension worth pulling at, from slack (0) to snapping (1).
const LOW := 0.3
const HIGH := 0.8
## Tension per second while pulling, while easing, and what the pull of
## something alive adds to either.
const RISE := 0.9
const EASE := 1.1
const SURGE := 1.0
const SURGE_EVERY := 1.3
const SURGE_LASTS := 0.45
## A frame longer than this (a stall) counts as this much.
const LONGEST_STEP := 0.1

var alive: bool
var tension := LOW
## Seconds since the first pull.
var played := 0.0

var _good := 0.0
var _clock := 0.0
var _started := false


func _init(something_alive: bool) -> void:
	alive = something_alive


## The tug begins with the first pull; until then the rope only shows what holds
## it.
func step(delta: float, pulling: bool) -> void:
	var time := minf(delta, LONGEST_STEP)
	_clock += time
	_started = _started or pulling
	if not _started or over():
		return
	var change := (RISE if pulling else -EASE) + (SURGE if surging() else 0.0)
	tension = clampf(tension + change * time, 0.0, 1.0)
	played += time
	if tension >= LOW and tension <= HIGH:
		_good += time


## Whether what holds the rope is pulling now.
func surging() -> bool:
	return alive and fmod(_clock, SURGE_EVERY) >= SURGE_EVERY - SURGE_LASTS


func broke() -> bool:
	return tension >= 1.0


func over() -> bool:
	return broke() or played >= SECONDS


func quality() -> float:
	return 0.0 if broke() or played <= 0.0 else _good / played
