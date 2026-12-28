# Winding the hook's rope back in (card #214): what replaced the tug of #56, which
# Leonardo found poor (19/12) and, a matter of reflexes, was hard to balance. One button. Held, the crank goes faster and faster; let go, it stops and the ratchet
# keeps what was won. Fast, it is heard on the road and the rope strains; strained to
# the end, it is pulled back. So the player winds in bursts, and how long each is,
# with the Apresentador coming, is theirs to choose (approved by Matheus on 22/12 in
# the trial stretch, #153).
# It is skill, so it is measured on the screen, with no Node and no input, so the
# tests play it. What the noise and the pull cost is the core's
# (RunRules, RattleWinch and YankRope); the numbers are in BalanceDef.
# Left out on purpose: how it looks (game/stop/hook_view.gd).
class_name Winch
extends RefCounted

## Something on the other end pulled the rope back.
signal yanked

## Turns of the crank in all of the rope.
const TURNS := 11.0
## Clicks of the ratchet in all of the hook's rope.
const TEETH := 44
## The core hears of the noise in parcels of this many PassTime steps of its loudest,
## and not at every frame.
const PARCEL := 5
## A frame longer than this (a stall) counts as this much.
const LONGEST_STEP := 0.1

## How many of the hook's ropes long this one is: the theater's curtain takes several
## (card #179).
var length := 1.0
## How much of the rope is in, how fast the crank goes and how strained the rope is,
## each from 0 to 1.
var progress := 0.0
var speed := 0.0
var strain := 0.0


func begin(from := 0.0) -> void:
	progress = from
	stop()


func stop() -> void:
	speed = 0.0
	strain = 0.0


func step(delta: float, held: bool, numbers: BalanceDef) -> void:
	var time := minf(delta, LONGEST_STEP)
	speed = move_toward(speed, 1.0 if held else 0.0, time / (numbers.winch_speed_up_seconds if held else numbers.winch_slow_down_seconds))
	progress = minf(progress + speed * time / (numbers.winch_seconds * length), 1.0)
	var loud := noise(numbers)
	strain = clampf(strain + (loud * time / numbers.winch_strain_seconds if loud > 0.0 else -time / numbers.winch_calm_seconds), 0.0, 1.0)
	if strain >= 1.0 and not over():
		progress = maxf(progress - numbers.winch_yank_loss / length, 0.0)
		stop()
		yanked.emit()


func over() -> bool:
	return progress >= 1.0


## How loud the crank is, from 0, while it goes slowly enough, to 1.
func noise(numbers: BalanceDef) -> float:
	return clampf((speed - numbers.winch_quiet_speed) / (1.0 - numbers.winch_quiet_speed), 0.0, 1.0)


## How far the crank has turned, in radians: it goes back with the rope.
func angle() -> float:
	return progress * length * TURNS * TAU


## The whole teeth in this share of a rope with so many; with all of it in, all of them.
static func teeth_in(share: float, all: int) -> int:
	return all if share >= 1.0 else floori(share * all + 0.0001)
