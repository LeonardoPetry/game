# The music of the stop that goes round (card #182): the carousel's organ, kept to the
# turn. The tune is one turn long and its second phrase begins halfway, with the mask in
# front (tools/audio_pipeline/organ.py), so whoever listens to it in the dark can time
# the hook. That holds only while the two stay together: the music plays from where the
# ring is, as fast as it goes, and what drifts between the clock of the sound and the
# game's is made up for little by little, too little to be heard.
# It slows down with the ring, falling in pitch, and dies as it comes to rest.
# It tells nothing the screen hides: the ring is seen turning, its lights with it.
# Left out on purpose: how loud it stopping is (GameSounds.CAROUSEL_STOPS, which
# StopView asks for), and any say in the turn, which is the core's (RunRules.turn_share).
class_name CarouselMusic
extends AudioStreamPlayer3D

const ORGAN: AudioStreamWAV = preload("res://assets/audio/carousel/organ.wav")
## Behind the shut door, far over the rain and under the Apresentador's claps, near or
## far: the claps are what tells how long is left. A Proposta until the two listen.
const DB := -13.0
## The whole stop is as near as this: it is heard the same from everywhere in the cabin.
const WHOLE := 14.0
## Under this share of the full speed the ring stands.
const REST := 0.06
## The core goes on in tenths of a second and the ring follows it unevenly: its speed is
## taken over about this many seconds, and from CRUISE of the full one it is the full one,
## or the notes would tremble.
const SMOOTH := 0.18
const CRUISE := 0.85
## The music is louder as it takes breath, up to this share of the speed.
const BREATH := 0.6
## How much of what it is late or early, in seconds, it makes up for in each one, and the
## most its pitch bends for that. From SLIP on it jumps to the place instead.
const CATCH_UP := 0.5
const BEND := 0.03
## The same while it gathers speed or dies: the pitch is sliding anyway, and a last turn
## that ran past its end would begin the tune again under the ring already standing.
const CATCH_UP_SLIDING := 6.0
const BEND_SLIDING := 0.6
const SLIP := 0.3
## Seconds after it starts, or jumps, in which its place is not to be read yet.
const SETTLE := 0.2

# Where the ring was, and how fast it goes, 1 being a turn as long as the tune.
var _share := 0.0
var _pace := 0.0
var _settling := 0.0
# What is mixed now is heard this much later, in seconds.
var _latency := 0.0


func _init() -> void:
	name = "Organ"
	stream = ORGAN
	bus = &"Exterior"
	unit_size = WHOLE
	max_db = DB


## The ring is this share of a turn round, this many seconds after the last time; with no
## time gone, it was put there and does not turn.
func follow(share: float, seconds: float) -> void:
	var gone := maxf(wrapf(share - _share, -0.5, 0.5), 0.0)
	_share = share
	if seconds <= 0.0:
		_pace = 0.0
	else:
		_pace = lerpf(_pace, gone * stream.get_length() / seconds, 1.0 - exp(-seconds / SMOOTH))
	_settling = maxf(_settling - seconds, 0.0)
	if not is_inside_tree():
		return
	if _pace <= REST:
		stop()
		return
	var tempo := tempo_of(_pace)
	volume_db = DB + linear_to_db(clampf(tempo / BREATH, 0.001, 1.0))
	if not playing:
		_play_from_the_ring()
	var late := 0.0
	if _settling <= 0.0:
		late = _behind()
		if absf(late) > SLIP:
			_play_from_the_ring()
			late = 0.0
	pitch_scale = pitch_for(tempo, late)


## The speed of the music for the ring's, both as a share of the full one.
static func tempo_of(pace: float) -> float:
	return clampf(pace / CRUISE, 0.0, 1.0)


## The same with what it is late by, in seconds, being made up for.
static func pitch_for(tempo: float, late: float) -> float:
	var bend := clampf(late * CATCH_UP, -BEND, BEND)
	if tempo < 1.0:
		bend = clampf(late * CATCH_UP_SLIDING, -BEND_SLIDING, BEND_SLIDING)
	return maxf(tempo * (1.0 + bend), 0.01)


func _play_from_the_ring() -> void:
	# Asked for here and not at every frame: the engine warns that it is slow.
	_latency = AudioServer.get_output_latency()
	play(fposmod(_share * stream.get_length() + _latency, stream.get_length()))
	_settling = SETTLE


# How far what is heard now is behind the ring, in seconds of the tune.
func _behind() -> float:
	var length := stream.get_length()
	var heard := get_playback_position() + (AudioServer.get_time_since_last_mix() - _latency) * pitch_scale
	return wrapf(_share * length - heard, -length * 0.5, length * 0.5)
