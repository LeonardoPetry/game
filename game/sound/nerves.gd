# The player's own body (card #187; asked by Matheus): a breath, then a heart, then
# a small tremble of the sight, as the Apresentador nears. Without it whoever plays
# seemed made of stone. Both authors felt it in the trial stretch (card #153) on
# 22/12 and Matheus tuned it there: the numbers of his nearness, of the dark and of
# every sign are the ones approved. The siege's is a Proposta, for the trial had none.
# He frightens whoever looks out for him, through the window or the door, and for some
# seconds after; unseen, only once he is near, and lower: all the way through the
# pursuit it tired (Matheus, 25/12).
# It answers only to what the player already knows: his applause, his bow, the dark
# with him behind, the strained rope, the crowd around. Never to an impostor, the
# stowaway or a knock: a heart that quickened for one would tell on them.
# A fright (card #199, game/scares/scares.gd) puts the heart at a race at once, and
# leaves it there for some seconds: the player saw it, so it tells them nothing.
# It is not the sanity of card #25, which would change what the player perceives and
# last the run: this is the body, now, and it is kept nowhere.
# It sits after the walker in the carriage and at its priority, to turn the eyes once
# they are placed and before the cabin puts the lantern in hand on them.
# Left out on purpose: any effect on the rules, any number or bar on the screen, and
# the chase's music (card #185).
class_name Nerves
extends Node

const Portrait := preload("res://game/door/portrait.gd")
const BREATH_LOW: AudioStreamWAV = preload("res://assets/audio/nerves/breath_low.wav")
const BREATH_HIGH: AudioStreamWAV = preload("res://assets/audio/nerves/breath_high.wav")
const HEART: AudioStreamWAV = preload("res://assets/audio/nerves/heart.wav")
const INTERIOR := &"Interior"
## The level goes from 0, calm, to 1, by this much a second. Fear comes faster than
## it goes.
const RISE := 0.3
const FALL := 0.07
## His applause just heard, and him at the door.
const HEARD := Vector2(0.2, 0.92)
## Unseen: how near he has to be, and how much of the fear is left.
const NEAR := 0.5
const UNSEEN := 0.5
## How long after a look out he is still as seen, in seconds.
const LINGER := 3.0
## With him behind and no light; the hook's rope as strained as it goes.
const DARK := 0.05
const ROPE := 0.25
## Held by a look he comes no nearer.
const HELD := -0.12
## The crowd around the carriage: the breath and the heart.
const SIEGE := 0.5
## A fright: the level, for how long, and the breath held under the gasp, for two at
## once would be two people.
const STARTLED := 0.92
const STARTLED_FOR := 6.0
const GASPS_FOR := 0.8
## Where each sign begins, and where the breath goes from one recording to the other.
const BREATH_FROM := 0.1
const PANIC := Vector2(0.55, 0.8)
const HEART_FROM := 0.35
const TREMBLE_FROM := 0.55
## In decibels, where each begins and at the worst.
const BREATH_DB := Vector2(-14.0, -3.0)
const HEART_DB := Vector2(-16.0, -2.0)
## With someone at the door the breath is held in: whether they breathe is a clue.
const AT_DOOR_DB := -10.0
const HEART_BPM := Vector2(72.0, 145.0)
const SILENT_DB := -60.0
## How fast a breath follows the level, in decibels a second.
const FOLLOW := 20.0
## Radians, at the worst: the tremble, and the kick of each beat.
const TREMBLE := 0.016
const KICK := 0.006

## Whether the sight trembles: the pause turns it off, for who gets sick of it
## (game/ui/pause.gd). The sounds stay.
static var trembles := true

@export var eyes: Camera3D
@export var view: StopView

var level := 0.0

var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _rules: RunRules
# Who was last at the door, and the seconds they are still seen there once the core
# let them go.
var _visitor := &""
var _leaving := 0.0
# The seconds left of the last look out.
var _seen_left := 0.0
# The seconds left of the last fright, and of its gasp.
var _startled := 0.0
var _gasping := 0.0
var _clock := 0.0
var _until_beat := 0.0
var _kick := 0.0

@onready var _low: AudioStreamPlayer = _player("BreathLow", BREATH_LOW)
@onready var _high: AudioStreamPlayer = _player("BreathHigh", BREATH_HIGH)
@onready var _heart: AudioStreamPlayer = _player("Heart", HEART)


func _ready() -> void:
	_rng.randomize()
	_noise.frequency = 1.0
	process_priority = -1


func _process(delta: float) -> void:
	advance(delta)
	if eyes != null:
		shake()


## Moves the nerves on by this many seconds. Public for the tests, which drive time
## by hand.
func advance(seconds: float) -> void:
	if Game.rules != _rules or Game.rules == null or Game.rules.run_ended():
		_rules = Game.rules
		quiet()
		return
	_leaving = maxf(_leaving - seconds, 0.0)
	var visitor := Game.rules.visitor_at_door()
	if visitor != _visitor:
		_leaving = Portrait.departure_seconds(Game.rules, _visitor)
		_visitor = visitor
	_seen_left = LINGER if _looks_out() else maxf(_seen_left - seconds, 0.0)
	_gasping = maxf(_gasping - seconds, 0.0)
	_startled = maxf(_startled - seconds, 0.0)
	follow(maxf(fear(), STARTLED if _startled > 0.0 else 0.0), at_door() or _gasping > 0.0, seconds)


## Whether someone is at the door, or still in sight as they leave it.
func at_door() -> bool:
	return (Game.rules != null and Game.rules.visitor_at_door() != &"") or _leaving > 0.0


## Something frightened the player just now.
func startle() -> void:
	level = maxf(level, STARTLED)
	_startled = STARTLED_FOR
	_gasping = GASPS_FOR


## How frightening it all is now, from 0 to 1.
func fear() -> float:
	var rules := Game.rules
	if rules == null or rules.state.region == &"":
		return 0.0
	if rules.ringmaster_waits():
		return 1.0
	var all := ROPE * _rope_strain()
	var near := rules.ringmaster_nearness()
	if rules.siege_active():
		all += SIEGE
	elif near >= 0.0:
		var of_him := lerpf(HEARD.x, HEARD.y, near)
		of_him += 0.0 if rules.lantern_burns() else DARK
		of_him += HELD if rules.ringmaster_bows() else 0.0
		if not _looks_out() and _seen_left <= 0.0:
			of_him *= UNSEEN if near >= NEAR else 0.0
		all += of_him
	return clampf(all, 0.0, 1.0)


func follow(wanted: float, visited: bool, seconds: float) -> void:
	level = move_toward(level, wanted, (RISE if wanted > level else FALL) * seconds)
	var panic := smoothstep(PANIC.x, PANIC.y, level)
	var breath := lerpf(BREATH_DB.x, BREATH_DB.y, _share(BREATH_FROM)) + (AT_DOOR_DB if visited else 0.0)
	var heard := level > BREATH_FROM
	_breathe(_low, breath + linear_to_db(maxf(sqrt(1.0 - panic), 0.001)), heard and panic < 1.0, seconds)
	_breathe(_high, breath + linear_to_db(maxf(sqrt(panic), 0.001)), heard and panic > 0.0, seconds)
	_beat(seconds)


## Turns the eyes a little, over where the walker has just put them: it places them
## anew each frame, so nothing adds up. Through the periscope or the hook's lens
## nothing trembles, or the aim would be luck; nor in the siege, over the faces the
## player has to pick from.
func shake() -> void:
	if not trembles or not eyes.current or (Game.rules != null and Game.rules.siege_active()):
		return
	var turn := tremble(level)
	turn.x += KICK * _kick * _share(HEART_FROM)
	if turn != Vector3.ZERO:
		eyes.global_basis = eyes.global_basis * Basis.from_euler(turn)


func tremble(at: float) -> Vector3:
	var size := TREMBLE * _share(TREMBLE_FROM, at)
	if size <= 0.0:
		return Vector3.ZERO
	return Vector3(_wave(0.0), _wave(40.0), _wave(80.0) * 0.6) * size


## Calm at once: another run, or this one is over.
func quiet() -> void:
	level = 0.0
	_kick = 0.0
	_until_beat = 0.0
	_visitor = &""
	_leaving = 0.0
	_seen_left = 0.0
	_startled = 0.0
	_gasping = 0.0
	for player: AudioStreamPlayer in [_low, _high, _heart]:
		player.stop()
		player.volume_db = SILENT_DB


# At the window, or at the door with the road behind before the eyes.
func _looks_out() -> bool:
	return Game.rules.state.post == RunState.POST_WINDOW or Game.rules.watches_road()


func _rope_strain() -> float:
	return view.hook().strain() if view != null else 0.0


# How far a sign is on its way, from where it begins to the worst.
func _share(from: float, at := level) -> float:
	return clampf((at - from) / (1.0 - from), 0.0, 1.0)


func _wave(row: float) -> float:
	return clampf(_noise.get_noise_2d(_clock * 5.0, row) * 1.8, -1.0, 1.0)


# Out twice as fast as in.
func _breathe(player: AudioStreamPlayer, db: float, heard: bool, seconds: float) -> void:
	var wanted := maxf(db, SILENT_DB) if heard else SILENT_DB
	player.volume_db = move_toward(player.volume_db, wanted, FOLLOW * (1.0 if heard else 2.0) * seconds)
	if player.volume_db > SILENT_DB and not player.playing:
		player.play()
	elif player.volume_db <= SILENT_DB and player.playing:
		player.stop()


func _beat(seconds: float) -> void:
	_clock += seconds
	_kick = move_toward(_kick, 0.0, seconds * 5.0)
	var strength := _share(HEART_FROM)
	if strength <= 0.0:
		_until_beat = 0.0
		return
	_until_beat -= seconds
	if _until_beat > 0.0:
		return
	_until_beat = 60.0 / lerpf(HEART_BPM.x, HEART_BPM.y, strength)
	_kick = 1.0
	_heart.volume_db = lerpf(HEART_DB.x, HEART_DB.y, strength)
	# Quicker as it races, so the next beat cuts only the last of this one's fade.
	_heart.pitch_scale = lerpf(0.9, 1.25, strength) * _rng.randf_range(0.97, 1.03)
	_heart.play()


func _player(player_name: String, stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.stream = stream
	player.bus = INTERIOR
	player.volume_db = SILENT_DB
	add_child(player)
	return player
