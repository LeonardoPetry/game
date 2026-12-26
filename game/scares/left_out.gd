# Whoever the player left at the door calls from outside on the next road (card #204;
# felt in the trial stretch of card #153): their own murmur, which has no words (card
# #149), from another side each time, as if they kept up with the carriage.
# It is the same for a human and an impostor, and for whoever hides on the roof: it
# must not say which of them may come back, nor as what (docs/run.md, section 8).
# When it may happen is game/scares/scares.gd's. Whoever knocks and is not answered in the
# first expedition calls this way too, once, from the door (card #181, carriage.gd nudge).
# Left out on purpose: any answer the player could give.
class_name LeftOut
extends AudioStreamPlayer3D

## They call, for the first time on this road.
signal called

## Seconds between two calls, how many they are on a road, and how long each lasts.
const EVERY := Vector2(8.0, 12.0)
const CALLS := 4
const LASTS := Vector2(1.5, 2.3)
const FADE := 0.3
const DB := 4.0
## Lower than at the door: tired, and farther.
const PITCH := 0.94
## In the cabin's space, outside: behind the door, by each window, past the bench.
const PLACES: Array[Vector3] = [Vector3(0.0, 1.3, -1.4), Vector3(-1.9, 1.2, 0.3), Vector3(1.9, 1.2, 0.3), Vector3(0.0, 1.3, 4.6)]

## How many times they called on this road.
var calls := 0

var _voice: VoiceDef
var _until := 0.0
var _left := 0.0
var _long := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	bus = VisitorVoice.BUS
	unit_size = 1.5
	max_db = 6.0


## Whether anyone calls on this road.
func busy() -> bool:
	return _voice != null


## Whoever has this voice calls from now on.
func send(voice: VoiceDef, seed_: int) -> void:
	quiet()
	_voice = voice
	_rng.seed = seed_


## Seconds go by. While the moment does not allow it nobody calls, nor goes on calling.
func advance(delta: float, allowed: bool) -> void:
	if not busy():
		return
	if playing:
		_left -= delta
		if _left <= 0.0 or not allowed:
			stop()
		else:
			volume_db = DB + _voice.volume_db + linear_to_db(clampf(minf(_long - _left, _left) / FADE, 0.001, 1.0))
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
	stream = _voice.murmur
	pitch_scale = PITCH
	volume_db = -60.0
	play(_rng.randf() * maxf(stream.get_length() - _long, 0.0))
	if calls == 1:
		called.emit()


## Nobody calls any more.
func quiet() -> void:
	stop()
	_voice = null
	calls = 0
	_until = 0.0
