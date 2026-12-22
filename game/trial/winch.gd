# Winding the hook's rope back (card #153): what replaces aiming well as the hook's
# risk, since a matter of reflexes is hard to balance (Matheus, 22/12). One button.
# Held, the crank goes faster and faster; let go, it stops and the ratchet keeps what
# was won. Fast, it is heard on the road, and what holds the other end wakes: the
# rope strains, and strained to the end it is pulled back. So the player winds in
# bursts, and how long each is, with him coming, is theirs to choose.
# Only the rule: HookView shows it and the trial stretch says what the noise does.
class_name Winch
extends RefCounted

## Something on the other end pulled the rope back.
signal yanked

const TURNS := 11.0

## How much of the rope is in, how fast the crank goes and how strained the rope is,
## each from 0 to 1.
var progress := 0.0
var speed := 0.0
var strain := 0.0

var _tuning: PursuitTuning


func _init(tuning: PursuitTuning) -> void:
	_tuning = tuning


func begin() -> void:
	progress = 0.0
	stop()


func stop() -> void:
	speed = 0.0
	strain = 0.0


func step(delta: float, held: bool) -> void:
	speed = move_toward(speed, 1.0 if held else 0.0, delta / (_tuning.wind_up_seconds if held else _tuning.wind_down_seconds))
	progress = minf(progress + speed * delta / _tuning.wind_seconds, 1.0)
	var loud := noise()
	strain = clampf(strain + (loud * delta / _tuning.strain_seconds if loud > 0.0 else -delta / _tuning.calm_seconds), 0.0, 1.0)
	if strain >= 1.0 and not over():
		progress = maxf(progress - _tuning.yank_loss, 0.0)
		stop()
		yanked.emit()


func over() -> bool:
	return progress >= 1.0


## How loud the crank is, from 0, while it goes slowly enough, to 1.
func noise() -> float:
	return clampf((speed - _tuning.quiet_speed) / (1.0 - _tuning.quiet_speed), 0.0, 1.0)


## How far the crank has turned, in radians: it goes back with the rope.
func angle() -> float:
	return progress * TURNS * TAU
