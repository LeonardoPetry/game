# What the Apresentador is heard by (card #153): bank recordings, since the claps
# made of noise sounded made (Matheus, 22/12). They come from what his body does
# (game/trial/pursuer_figure.gd): one leg stamps, the other drags, something in him
# cracks. His breath is only for who has him near, and under it all a low rumble
# grows with him, which is of no place: it is not a sound of the road.
# Bowing he does not clap: what is left is the breath, the cracks and his feet when
# he runs to make up the road.
# Where each came from is in creditos/sons.csv.
class_name PursuerSounds
extends Node3D

const CLAPS: Array[AudioStream] = [
	preload("res://assets/audio/trial/clap_1.wav"),
	preload("res://assets/audio/trial/clap_2.wav"),
	preload("res://assets/audio/trial/clap_3.wav"),
	preload("res://assets/audio/trial/clap_4.wav"),
	preload("res://assets/audio/trial/clap_5.wav"),
]
const STAMPS: Array[AudioStream] = [
	preload("res://assets/audio/trial/stamp_1.wav"),
	preload("res://assets/audio/trial/stamp_2.wav"),
	preload("res://assets/audio/trial/stamp_3.wav"),
	preload("res://assets/audio/trial/stamp_4.wav"),
	preload("res://assets/audio/trial/stamp_5.wav"),
]
const DRAGS: Array[AudioStream] = [
	preload("res://assets/audio/trial/drag_1.wav"),
	preload("res://assets/audio/trial/drag_2.wav"),
	preload("res://assets/audio/trial/drag_3.wav"),
	preload("res://assets/audio/trial/drag_4.wav"),
	preload("res://assets/audio/trial/drag_5.wav"),
]
const RATCHETS: Array[AudioStream] = [
	preload("res://assets/audio/trial/ratchet_1.wav"),
	preload("res://assets/audio/trial/ratchet_2.wav"),
	preload("res://assets/audio/trial/ratchet_3.wav"),
	preload("res://assets/audio/trial/ratchet_4.wav"),
]
const SLAM := preload("res://assets/audio/door/forced.wav")
const YANK := preload("res://assets/audio/hook/snap.wav")
const CRACK := preload("res://assets/audio/trial/crack.wav")
const BREATH := preload("res://assets/audio/trial/breath.wav")
const DRONE := preload("res://assets/audio/trial/drone.wav")
## Seconds away from which each begins to be heard; the claps are from anywhere.
const STEPS_FROM := 40.0
const CRACKS_FROM := 45.0
const BREATH_FROM := 14.0
const DRONE_FROM := 60.0
## The volume of each with him at the door. The breath was recorded very low.
const STEPS_DB := -4.0
const CRACKS_DB := -3.0
const BREATH_DB := 20.0
const DRONE_DB := -11.0
## How much lower each is where it begins.
const FAINTER := 26.0
const SILENT := -80.0
## The winch: the ratchet when slowest and fastest, and the rope pulled back.
const RATCHET_DB := Vector2(-20.0, -5.0)
const YANK_DB := -2.0
## His drop onto the road is heard from anywhere he can be seen.
const SLAM_FROM := 90.0
const SLAM_DB := 4.0
## Near the camera the engine raises a placed sound by itself, up to this: at its
## own 6 dB his claps clipped with the door open.
const LOUDEST := -3.0
## The hands are heavy and gloved: lower than the ones recorded.
const CLAP_PITCH := Vector2(0.78, 0.88)
## How fast the breath and the rumble follow him, in dB per second.
const FOLLOW := 30.0

## How many seconds away he is, and whether all of him is silent: the moment after
## the mask is taken.
var seconds := 75.0
var hushed := false

var _tuning: PursuitTuning
var _hands := AudioStreamPlayer3D.new()
var _feet := AudioStreamPlayer3D.new()
var _bones := AudioStreamPlayer3D.new()
# Not placed: LOUDEST would hold back a sound recorded this low.
var _breath := AudioStreamPlayer.new()
var _drone := AudioStreamPlayer.new()
# The winch is by the player's hands, not on the road.
var _ratchet := AudioStreamPlayer.new()
var _pulled := AudioStreamPlayer.new()
var _slam := AudioStreamPlayer.new()


func _init(tuning: PursuitTuning) -> void:
	_tuning = tuning


func _ready() -> void:
	_place(_hands, 1.0, 3)
	_place(_feet, 0.0, 3)
	_place(_bones, 1.5, 2)
	for low: AudioStreamPlayer in [_breath, _drone]:
		low.bus = &"Door"
		add_child(low)
	for near: AudioStreamPlayer in [_ratchet, _pulled]:
		near.bus = &"Interior"
		add_child(near)
	_slam.bus = &"Door"
	_slam.stream = SLAM
	add_child(_slam)
	_ratchet.max_polyphony = 4
	_pulled.stream = YANK
	_pulled.volume_db = YANK_DB
	_breath.stream = BREATH
	_bones.stream = CRACK
	_drone.stream = DRONE
	for loop: AudioStreamPlayer in [_breath, _drone]:
		loop.volume_db = SILENT
		loop.play()


func _process(delta: float) -> void:
	_breath.volume_db = move_toward(_breath.volume_db, _level(BREATH_FROM, BREATH_DB), FOLLOW * delta)
	_drone.volume_db = move_toward(_drone.volume_db, _level(DRONE_FROM, DRONE_DB), FOLLOW * delta)


func clap(near: float) -> void:
	_hands.volume_db = lerpf(_tuning.clap_far_db, _tuning.clap_near_db, near)
	_hands.attenuation_filter_cutoff_hz = lerpf(_tuning.clap_far_hz, _tuning.clap_near_hz, near)
	_play(_hands, CLAPS.pick_random(), randf_range(CLAP_PITCH.x, CLAP_PITCH.y))


func stamp() -> void:
	_foot(STAMPS)


func drag() -> void:
	_foot(DRAGS)


func ratchet(speed: float) -> void:
	_ratchet.stream = RATCHETS.pick_random()
	_ratchet.volume_db = lerpf(RATCHET_DB.x, RATCHET_DB.y, speed)
	_ratchet.pitch_scale = randf_range(0.85, 0.95) + 0.15 * speed
	_ratchet.play()


func yank() -> void:
	_pulled.play()


## Bones and weight at once: the crack low and loud, the blow under it.
func slam() -> void:
	_slam.volume_db = _level(SLAM_FROM, SLAM_DB)
	_slam.pitch_scale = 0.62
	_slam.play()
	_bones.volume_db = _level(SLAM_FROM, 6.0)
	_play(_bones, CRACK, 0.6)


func crack() -> void:
	_bones.volume_db = _level(CRACKS_FROM, CRACKS_DB)
	if _bones.volume_db > SILENT:
		_play(_bones, CRACK, randf_range(0.7, 1.05))


## How loud a sound is with him this far, when it begins `from` seconds away and
## reaches `at_door`.
static func level(seconds_away: float, from: float, at_door: float) -> float:
	if seconds_away >= from:
		return SILENT
	return at_door - FAINTER * seconds_away / from


func _level(from: float, at_door: float) -> float:
	return SILENT if hushed else level(seconds, from, at_door)


func _foot(takes: Array[AudioStream]) -> void:
	_feet.volume_db = _level(STEPS_FROM, STEPS_DB)
	if _feet.volume_db > SILENT:
		_play(_feet, takes.pick_random(), randf_range(0.8, 0.95))


func _play(player: AudioStreamPlayer3D, take: AudioStream, pitch: float) -> void:
	player.stream = take
	player.pitch_scale = pitch
	player.play()


func _place(player: AudioStreamPlayer3D, height: float, voices: int) -> void:
	player.position.y = height
	player.bus = &"Door"
	player.unit_size = 12.0
	player.max_db = LOUDEST
	player.max_polyphony = voices
	add_child(player)
