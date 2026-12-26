# Where the Apresentador is behind the carriage (card #157; docs/run.md, section
# 4; docs/arquitetura.md, section 17). A piece of RunState apart, because it is a
# small machine of its own: it counts the steps and says what fell due, and
# RunRules decides when he comes, draws the seconds, records the facts and settles
# whom he takes.
class_name Pursuit
extends RefCounted

## Nobody behind the carriage.
const AWAY := &"away"
## He will be there once `left` runs out; nothing says so yet.
const AWAITED := &"awaited"
## He walks: `distance` runs out.
const COMING := &"coming"
## Seen, he stopped to bow, for `left`.
const BOWING := &"bowing"
## He reached the carriage and waits, for `left`, to be pointed whom he takes
## (card #160). `distance` is where he comes back from, as in the rest.
const TAKING := &"taking"
## He took someone and lets the carriage breathe, for `left`.
const RESTING := &"resting"
const PHASES: Array[StringName] = [AWAY, AWAITED, COMING, BOWING, TAKING, RESTING]
## The phases that only wait for `left`.
const COUNTED: Array[StringName] = [AWAITED, BOWING, TAKING, RESTING]
## Nothing of the pursuit falls due by the time alone.
const NEVER := -1

var phase: StringName = AWAY
## How far behind he is, in the PassTime steps he takes to reach the carriage.
var distance: int = 0
## The steps left of the phase under way, for the COUNTED ones.
var left: int = 0
## The bows since the carriage last left a point: each is shorter.
var bows: int = 0
## The player looks at the road through the gap (WatchRoad). Kept here because it
## is the looking that starts, and not its length, that makes him bow.
var watched := false


## Whether he is on the road behind the carriage, walking or bowing.
func is_behind() -> bool:
	return phase == COMING or phase == BOWING


func expect(steps: int, steps_away: int) -> void:
	phase = AWAITED
	left = maxi(1, steps)
	distance = maxi(1, steps_away)


func come(steps_away: int) -> void:
	phase = COMING
	left = 0
	distance = maxi(1, steps_away)


func bow(steps: int) -> void:
	phase = BOWING
	left = maxi(1, steps)
	bows += 1


func reach(steps: int, steps_away: int) -> void:
	phase = TAKING
	left = maxi(1, steps)
	distance = maxi(1, steps_away)


func rest(steps: int, steps_away: int) -> void:
	phase = RESTING
	left = maxi(1, steps)
	distance = maxi(1, steps_away)


## The steps until something falls due, or NEVER. `nearest` is how near he may
## get; from 1 on he never reaches the carriage.
func until_due(nearest: int) -> int:
	if COUNTED.has(phase):
		return left
	return distance if phase == COMING and nearest <= 0 else NEVER


func pass_time(steps: int, nearest: int) -> void:
	if COUNTED.has(phase):
		left = maxi(0, left - steps)
	elif phase == COMING:
		# One already nearer than that stays where he is.
		distance = maxi(distance - steps, mini(distance, nearest))


## Something heard on the road brings him this much nearer while he walks. He gets
## to the carriage only by walking: a noise leaves him a step away at least.
func hurry(steps: int, nearest: int) -> void:
	if phase == COMING:
		distance = maxi(distance - steps, mini(distance, maxi(nearest, 1)))


## The carriage rode on: it gains this much on him, never past `most`, and he
## may bow anew.
func fall_behind(steps: int, most: int) -> void:
	bows = 0
	if is_behind():
		come(maxi(distance, mini(distance + steps, most)))


func to_dict() -> Dictionary:
	return {"phase": String(phase), "distance": distance, "left": left, "bows": bows, "watched": watched}


static func from_dict(data: Dictionary) -> Pursuit:
	var pursuit := Pursuit.new()
	pursuit.phase = StringName(data["phase"])
	pursuit.distance = int(data["distance"])
	pursuit.left = int(data["left"])
	pursuit.bows = int(data["bows"])
	pursuit.watched = bool(data["watched"])
	return pursuit
