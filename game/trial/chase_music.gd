# The music of the Apresentador's chase, in the trial stretch only (cards #153 and
# #185): "Tension and Chase!" (JessKawaiiXxX, CC BY 3.0), cut to 4 s of tension
# and then its loud part, over and over. It grows and quickens as he nears, falls
# back while a look holds him, and stops dead before he takes someone. Throwaway,
# to be heard by Matheus and Leonardo.
class_name ChaseMusic
extends AudioStreamPlayer

## Far and at the door: decibels over the file, and speed (the pitch goes with it).
const DB := Vector2(-24.0, -9.0)
const SPEED := Vector2(0.9, 1.12)
const HELD_DB := -10.0
## Where the loud part begins, in seconds: where the music comes back after a silence.
const LOUD_AT := 4.3636
const FOLLOW := 14.0

var _begun := false


func _init() -> void:
	stream = preload("res://assets/audio/music/chase.wav")
	bus = &"Music"
	volume_db = DB.x


func follow(near: float, held: bool, silent: bool, delta: float) -> void:
	if silent:
		stop()
		return
	if not playing:
		play(LOUD_AT if _begun else 0.0)
		_begun = true
	var wanted := lerpf(DB.x, DB.y, near) + (HELD_DB if held else 0.0)
	volume_db = move_toward(volume_db, wanted, FOLLOW * delta)
	pitch_scale = lerpf(SPEED.x, SPEED.y, near)
