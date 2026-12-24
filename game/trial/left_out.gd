# Whoever the player left at the door calls from outside on the next road (card #204):
# their own murmur, which has no words (card #149), from another side each time, as if
# they kept up with the carriage. The caption says so, for who plays without sound.
# It is the same for a human and an impostor.
# Throwaway, as the whole of game/trial.
class_name LeftOut
extends AudioStreamPlayer3D

signal called

const FIRST_AFTER := 6.0
const EVERY := Vector2(8.0, 12.0)
const CALLS := 4
const LASTS := Vector2(1.5, 2.3)
const FADE := 0.3
const DB := 4.0
## In the cabin's space, outside: behind the door, by each window, past the bench.
const PLACES: Array[Vector3] = [Vector3(0.0, 1.3, -1.4), Vector3(-1.9, 1.2, 0.3), Vector3(1.9, 1.2, 0.3), Vector3(0.0, 1.3, 4.6)]

var calls := 0

var _until := FIRST_AFTER
var _left := 0.0
var _long := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	bus = &"Voices"
	unit_size = 1.5
	max_db = 6.0
	_rng.randomize()


## Seconds go by on the road with this one left behind.
func advance(delta: float, voice: VoiceDef, allowed: bool) -> void:
	if playing:
		_left -= delta
		if _left <= 0.0 or not allowed:
			stop()
		else:
			volume_db = DB + voice.volume_db + linear_to_db(maxf(minf(_long - _left, _left) / FADE, 0.001)) if minf(_long - _left, _left) < FADE else DB + voice.volume_db
		return
	if not allowed or calls >= CALLS:
		return
	_until -= delta
	if _until > 0.0:
		return
	_until = _rng.randf_range(EVERY.x, EVERY.y)
	position = PLACES[calls % PLACES.size()]
	calls += 1
	_long = _rng.randf_range(LASTS.x, LASTS.y)
	_left = _long
	stream = voice.murmur
	# Lower than at the door: tired, and farther.
	pitch_scale = 0.94
	volume_db = -60.0
	play(_rng.randf() * maxf(stream.get_length() - _long, 0.0))
	called.emit()
