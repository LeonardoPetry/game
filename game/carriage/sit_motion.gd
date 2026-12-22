# The way of the eyes down to the bench and back up (card #125): the sums on
# their own, from 0 to 1 of the motion, with no node and no clock, so the tests
# check each moment. game/carriage/cabin_walker.gd runs them.
# Sitting down, the body turns its back to the bench, goes back and down onto
# it, and the leather gives a little and comes back. Getting up, it leans
# forward before it rises, as nobody rises straight from a seat.
# Left out on purpose: any part of the body in sight (the game has only the
# gloves so far) and the sway of the carriage.
class_name SitMotion
extends RefCounted

## Seconds down to the seat, turn and all, and back up.
const DOWN_SECONDS := 1.5
const UP_SECONDS := 0.9
## How much of the way down turns the body, when it begins to go back and to go
## down, and when it touches the seat.
const TURN_END := 0.7
const BACK_FROM := 0.25
const DROP_FROM := 0.35
const TOUCH := 0.82
## How far the seat gives under the body, in metres.
const GIVE := 0.02
## Getting up: when the lean forward ends, and when the rise begins.
const LEAN_END := 0.65
const RISE_FROM := 0.2


## The share of the turn made at this point of the way down.
static func turned(at: float) -> float:
	return smoothstep(0.0, TURN_END, at)


## Where the eyes are at this point of the way down to the seat.
static func eyes_down(from: Vector3, seat: Vector3, at: float) -> Vector3:
	var back := smoothstep(BACK_FROM, TOUCH, at)
	var drop := smoothstep(DROP_FROM, TOUCH, at)
	var give := GIVE * sin(PI * clampf((at - TOUCH) / (1.0 - TOUCH), 0.0, 1.0))
	return Vector3(lerpf(from.x, seat.x, back), lerpf(from.y, seat.y, drop) - give, lerpf(from.z, seat.z, back))


## Where the eyes are at this point of the way up from the seat.
static func eyes_up(seat: Vector3, to: Vector3, at: float) -> Vector3:
	var lean := smoothstep(0.0, LEAN_END, at)
	var rise := smoothstep(RISE_FROM, 1.0, at)
	return Vector3(lerpf(seat.x, to.x, lean), lerpf(seat.y, to.y, rise), lerpf(seat.z, to.z, lean))
