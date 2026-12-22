# The player's own body in the trial stretch (card #187): a breath, then a heart, then
# a small tremble of the sight, as the Apresentador nears. Without it whoever plays
# seemed made of stone. Throwaway, to be felt by Matheus and Leonardo.
# It answers only to what the player already knows (his applause, the dark, the
# strained rope): a heart that quickened for an impostor would tell on them.
# Left out on purpose: any effect on the rules, and any number on the screen.
#   F4 turns it off and on, to compare; -- --sem-tremor keeps only the sounds.
# Sounds, all CC0, from freesound.org/s/<number>: breath_low 166125 (a deleted user),
# breath_high 831389 (Sheyvan), heart 22440 (Lunardrive).
class_name Nerves
extends Node

## From 0, calm, to 1. Fear comes faster than it goes.
const RISE := 0.3
const FALL := 0.07
## His applause just heard, and him at the door.
const HEARD := Vector2(0.15, 0.85)
const DARK := 0.15
const ROPE := 0.25
## Held by a look he comes no nearer.
const HELD := -0.12
## Where each sign begins.
const BREATH_FROM := 0.1
const PANIC := Vector2(0.55, 0.8)
const HEART_FROM := 0.35
const TREMBLE_FROM := 0.55
const BREATH_DB := Vector2(-14.0, -3.0)
## With someone at the door the breath is held in: whether they breathe is a clue.
const AT_DOOR_DB := -10.0
const HEART_DB := Vector2(-16.0, -2.0)
const HEART_BPM := Vector2(72.0, 145.0)
const SILENT := -60.0
const FOLLOW := 20.0
## Radians, at the worst: a tremble, and the kick of each beat.
const TREMBLE := 0.016
const KICK := 0.006

var level := 0.0
var on := true
var trembles := not "--sem-tremor" in OS.get_cmdline_user_args()

var _low := AudioStreamPlayer.new()
var _high := AudioStreamPlayer.new()
var _heart := AudioStreamPlayer.new()
var _until_beat := 0.0
var _kick := 0.0
var _clock := 0.0
var _noise := FastNoiseLite.new()


func _ready() -> void:
	_low.stream = preload("res://assets/audio/nerves/breath_low.wav")
	_high.stream = preload("res://assets/audio/nerves/breath_high.wav")
	_heart.stream = preload("res://assets/audio/nerves/heart.wav")
	for player: AudioStreamPlayer in [_low, _high, _heart]:
		player.bus = &"Interior"
		player.volume_db = SILENT
		add_child(player)
	_noise.frequency = 1.0


## How frightening it all is now, from 0 to 1.
static func wanted(near: float, held: bool, dark: bool, strain: float, taking: bool) -> float:
	if taking:
		return 1.0
	var fear := lerpf(HEARD.x, HEARD.y, near) + strain * ROPE
	return clampf(fear + (DARK if dark else 0.0) + (HELD if held else 0.0), 0.0, 1.0)


## How far a sign is on its way, from where it begins to the worst.
static func share(from: float, at: float) -> float:
	return clampf((at - from) / (1.0 - from), 0.0, 1.0)


func follow(fear: float, at_door: bool, delta: float) -> void:
	level = move_toward(level, fear, (RISE if fear > level else FALL) * delta)
	var held_in := AT_DOOR_DB if at_door else 0.0
	var panic := smoothstep(PANIC.x, PANIC.y, level)
	var breath := lerpf(BREATH_DB.x, BREATH_DB.y, share(BREATH_FROM, level)) + held_in
	var heard := on and level > BREATH_FROM
	_breathe(_low, breath + linear_to_db(maxf(sqrt(1.0 - panic), 0.001)), heard and panic < 1.0, delta)
	_breathe(_high, breath + linear_to_db(maxf(sqrt(panic), 0.001)), heard and panic > 0.0, delta)
	_beat(delta)


## Turns the sight a little, over where the walker has just put it this frame: the
## walker places it anew each frame, so nothing adds up.
func shake(eyes: Camera3D) -> void:
	if not on or not trembles or not eyes.current:
		return
	var turn := tremble(level)
	if turn == Vector3.ZERO and _kick <= 0.0:
		return
	turn.x += KICK * _kick * share(HEART_FROM, level)
	eyes.global_basis = eyes.global_basis * Basis.from_euler(turn)


func tremble(at: float) -> Vector3:
	var size := TREMBLE * share(TREMBLE_FROM, at)
	if size <= 0.0:
		return Vector3.ZERO
	return Vector3(_wave(0.0), _wave(40.0), _wave(80.0) * 0.6) * size


func quiet() -> void:
	level = 0.0
	for player: AudioStreamPlayer in [_low, _high, _heart]:
		player.stop()


func _wave(row: float) -> float:
	return clampf(_noise.get_noise_2d(_clock * 5.0, row) * 1.8, -1.0, 1.0)


func _breathe(player: AudioStreamPlayer, db: float, heard: bool, delta: float) -> void:
	player.volume_db = move_toward(player.volume_db, maxf(db, SILENT) if heard else SILENT, FOLLOW * (1.0 if heard else 2.0) * delta)
	if player.volume_db > SILENT and not player.playing:
		player.play()
	elif player.volume_db <= SILENT and player.playing:
		player.stop()


func _beat(delta: float) -> void:
	_clock += delta
	_kick = move_toward(_kick, 0.0, delta * 5.0)
	var strength := share(HEART_FROM, level)
	if not on or strength <= 0.0:
		_until_beat = 0.0
		return
	_until_beat -= delta
	if _until_beat > 0.0:
		return
	_until_beat += 60.0 / lerpf(HEART_BPM.x, HEART_BPM.y, strength)
	_kick = 1.0
	_heart.volume_db = lerpf(HEART_DB.x, HEART_DB.y, strength)
	# Quicker as it races: a beat longer than the wait for the next would be cut.
	_heart.pitch_scale = lerpf(0.9, 1.25, strength) * randf_range(0.97, 1.03)
	_heart.play()
